import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/smart_learn_theme.dart';

class SnapFriendsScreen extends StatefulWidget {
  final Map<String, dynamic>? profile;
  final VoidCallback onChallengeArena;
  final void Function(bool isOpen)? onChatRoomChanged;

  const SnapFriendsScreen({
    super.key,
    required this.profile,
    required this.onChallengeArena,
    this.onChatRoomChanged,
  });

  @override
  State<SnapFriendsScreen> createState() => _SnapFriendsScreenState();
}

class _SnapFriendsScreenState extends State<SnapFriendsScreen> {
  int _subTab = 0; // 0: Chat Inbox (WA/IG), 1: Sekitar (Snapchat Radar), 2: Komunitas
  bool _loading = true;

  // Chat Inbox & Room
  List<Map<String, dynamic>> _inbox = [];
  List<Map<String, dynamic>> _friends = [];
  List<Map<String, dynamic>> _discover = [];
  Map<String, dynamic>? _openPeer; // When non-null, shows dedicated Chat Room!
  List<Map<String, dynamic>> _snaps = [];
  bool _sending = false;
  final _msgCtrl = TextEditingController();

  // Nearby Beacon & Radar
  bool _beaconActive = false;
  String _beaconArea = 'Perpustakaan / Kafe Belajar';
  String _beaconStatus = 'Lagi belajar sendirian, yuk belajar bareng!';
  List<Map<String, dynamic>> _nearby = [];
  final Set<String> _sentInvites = {};
  final List<Map<String, dynamic>> _pendingInvites = [];

  // Study Communities
  List<Map<String, dynamic>> _communities = [];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    try {
      final results = await Future.wait([
        OpenSipilApi.getSnapInbox(),
        OpenSipilApi.getFriendsData(),
        OpenSipilApi.getNearbyData(),
        OpenSipilApi.getCommunities(),
      ]);
      if (!mounted) return;
      final inbox = results[0] as List<Map<String, dynamic>>;
      final friendsData = results[1] as Map<String, dynamic>;
      final nearbyData = results[2] as Map<String, dynamic>;
      final comms = results[3] as List<Map<String, dynamic>>;
      final myB = nearbyData['myBeacon'] as Map<String, dynamic>? ?? {};

      setState(() {
        _inbox = inbox;
        _friends = List<Map<String, dynamic>>.from(friendsData['friends'] as List? ?? []);
        _discover = List<Map<String, dynamic>>.from(friendsData['discover'] as List? ?? []);
        _beaconActive = myB['isActive'] == true;
        _beaconArea = myB['areaLabel']?.toString() ?? _beaconArea;
        _beaconStatus = myB['statusText']?.toString() ?? _beaconStatus;
        _nearby = List<Map<String, dynamic>>.from(nearbyData['nearby'] as List? ?? []);
        _communities = comms;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openChatRoom({required String peerId, required String peerName, String level = ''}) async {
    widget.onChatRoomChanged?.call(true);
    setState(() {
      _subTab = 0;
      _openPeer = {'id': peerId, 'name': peerName, 'level': level};
      _snaps = [];
    });
    try {
      final list = await OpenSipilApi.getSnaps(peerId);
      if (mounted) setState(() => _snaps = list);
      _loadAll(); // refresh unread badges
    } catch (_) {}
  }

  Future<void> _sendSnap({
    required String text,
    String snapType = 'chat',
    String badgeLabel = '',
  }) async {
    if (_openPeer == null || text.trim().isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await OpenSipilApi.sendSnap(
        receiverId: _openPeer!['id'].toString(),
        messageText: text.trim(),
        snapType: snapType,
        badgeLabel: badgeLabel,
      );
      _msgCtrl.clear();
      final list = await OpenSipilApi.getSnaps(_openPeer!['id'].toString());
      if (mounted) setState(() => _snaps = list);
      _loadAll();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _toggleBeacon(bool val) async {
    setState(() => _beaconActive = val);
    try {
      await OpenSipilApi.updateNearbyBeacon(
        isActive: val,
        areaLabel: _beaconArea,
        statusText: _beaconStatus,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              val
                  ? 'Mode Cari Teman Belajar AKTIF! Pelajar di sekitar bisa melihat ajakanmu.'
                  : 'Mode Cari Teman Belajar dimatikan.',
            ),
          ),
        );
      }
    } catch (_) {}
  }

  void _editBeaconDialog() {
    final areaCtrl = TextEditingController(text: _beaconArea);
    final statusCtrl = TextEditingController(text: _beaconStatus);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Atur Ajakan Belajar Sekitar',
          style: TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: areaCtrl,
              decoration: InputDecoration(
                labelText: 'Lokasi / Titik Belajar',
                hintText: 'Mis. Perpustakaan Daerah / Kafe',
                filled: true,
                fillColor: SLColors.canvas,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: statusCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Pesan Ajakan ke Teman Sekitar',
                filled: true,
                fillColor: SLColors.canvas,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                _beaconArea = areaCtrl.text.trim();
                _beaconStatus = statusCtrl.text.trim();
                _beaconActive = true;
              });
              await OpenSipilApi.updateNearbyBeacon(
                isActive: true,
                areaLabel: _beaconArea,
                statusText: _beaconStatus,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: SLColors.navy, foregroundColor: Colors.white),
            child: const Text('Aktifkan & Simpan'),
          ),
        ],
      ),
    );
  }

  void _openNewChatOrFriendSheet() {
    final userCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(color: SLColors.border, borderRadius: BorderRadius.circular(99)),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Mulai Chat / Tambah Teman',
                style: TextStyle(color: SLColors.navy, fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: userCtrl,
                      decoration: InputDecoration(
                        hintText: 'Cari username (mis. farah.ui)',
                        filled: true,
                        fillColor: SLColors.canvas,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      try {
                        await OpenSipilApi.addFriend(username: userCtrl.text.trim());
                        if (ctx.mounted) Navigator.pop(ctx);
                        await _loadAll();
                      } catch (e) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SLColors.navy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Daftar Teman',
                style: TextStyle(color: SLColors.textMuted, fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ..._friends.map(
                (f) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: SLColors.iceBlue,
                    child: Text(f['name'].toString().substring(0, 1),
                        style: const TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800)),
                  ),
                  title: Text(f['name'].toString(),
                      style: const TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800, fontSize: 13.5)),
                  subtitle: Text('${f['level']} · ${f['city']}',
                      style: const TextStyle(color: SLColors.textMuted, fontSize: 11.5)),
                  trailing: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openChatRoom(
                        peerId: f['id'].toString(),
                        peerName: f['name'].toString(),
                        level: f['level'].toString(),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SLColors.lime,
                      foregroundColor: SLColors.navy,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                    child: const Text('Chat', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
                ),
              ),
              if (_discover.isNotEmpty) ...[
                const Divider(),
                const Text(
                  'Pelajar Baru di Jaringan',
                  style: TextStyle(color: SLColors.textMuted, fontSize: 12, fontWeight: FontWeight.w700),
                ),
                ..._discover.map(
                  (p) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: SLColors.lavender,
                      child: Text(p['name'].toString().substring(0, 1),
                          style: const TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800)),
                    ),
                    title: Text(p['name'].toString(),
                        style: const TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800, fontSize: 13.5)),
                    subtitle: Text(
                        '@${(p['username'] ?? p['name'] ?? 'pelajar').toString().replaceFirst(RegExp(r'^@+'), '').split('@').first} · ${p['level']}',
                        style: const TextStyle(color: SLColors.textMuted, fontSize: 11.5)),
                    trailing: TextButton(
                      onPressed: () async {
                        await OpenSipilApi.addFriend(peerId: p['id'].toString());
                        if (ctx.mounted) Navigator.pop(ctx);
                        await _loadAll();
                      },
                      child: const Text('Tambah'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _openCreateCommunityDialog() {
    final nameCtrl = TextEditingController();
    final topicCtrl = TextEditingController(text: 'Belajar Bersama');
    final schedCtrl = TextEditingController(text: 'Sabtu 15:00');
    final descCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Buat Komunitas Belajar',
          style: TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Nama Komunitas',
                  filled: true,
                  fillColor: SLColors.canvas,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: topicCtrl,
                decoration: InputDecoration(
                  labelText: 'Topik / Mata Pelajaran',
                  filled: true,
                  fillColor: SLColors.canvas,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: schedCtrl,
                decoration: InputDecoration(
                  labelText: 'Jadwal Rutin',
                  filled: true,
                  fillColor: SLColors.canvas,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Deskripsi Singkat',
                  filled: true,
                  fillColor: SLColors.canvas,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await OpenSipilApi.createCommunity(
                name: nameCtrl.text.trim(),
                topic: topicCtrl.text.trim(),
                levelTag: widget.profile?['educationLevel']?.toString() ?? 'Semua Jenjang',
                city: widget.profile?['city']?.toString() ?? 'Nasional',
                scheduleLabel: schedCtrl.text.trim(),
                description: descCtrl.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
              await _loadAll();
            },
            style: ElevatedButton.styleFrom(backgroundColor: SLColors.navy, foregroundColor: Colors.white),
            child: const Text('Buat'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Dedicated WA/IG-style Chat Room when a conversation is opened
    if (_subTab == 0 && _openPeer != null) {
      return _buildChatRoom();
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Teman & Komunitas',
                      style: TextStyle(
                        color: SLColors.navy,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      'Chat inbox, radar teman sekitar & belajar bareng',
                      style: TextStyle(color: SLColors.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              SpringBounce(
                onTap: _subTab == 2 ? _openCreateCommunityDialog : _openNewChatOrFriendSheet,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: SLColors.navy,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _subTab == 2 ? Icons.group_add_rounded : Icons.person_add_alt_1_rounded,
                        color: SLColors.lime,
                        size: 15,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _subTab == 2 ? 'Buat' : 'Chat Baru',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // 3 Sub-Tabs: Chat (WA/IG) | Sekitar (Snapchat Radar) | Komunitas
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: SLColors.border),
            ),
            child: Row(
              children: [
                (0, Icons.chat_bubble_rounded, 'Chat'),
                (1, Icons.radar_rounded, 'Sekitar'),
                (2, Icons.groups_rounded, 'Komunitas'),
              ].map((t) {
                final active = _subTab == t.$1;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _subTab = t.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: active ? SLColors.navy : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(t.$2, size: 15, color: active ? SLColors.lime : SLColors.textMuted),
                          const SizedBox(width: 5),
                          Text(
                            t.$3,
                            style: TextStyle(
                              color: active ? Colors.white : SLColors.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 12),

        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : switch (_subTab) {
                  1 => _buildNearbyRadarTab(),
                  2 => _buildCommunitiesTab(),
                  _ => _buildWaIgInboxTab(),
                },
        ),
      ],
    );
  }

  /// 1. WA / IG style Chat Inbox List (HANYA teman yang sudah diterima!)
  Widget _buildWaIgInboxTab() {
    final quickPeers = _friends.take(8).toList();
    if (_inbox.isEmpty && quickPeers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CharacterArt(assetPath: 'assets/images/naya.png', size: 84),
              const SizedBox(height: 10),
              const Text(
                'Belum ada riwayat chat',
                style: TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800, fontSize: 15),
              ),
              const SizedBox(height: 4),
              const Text(
                'Ketuk "Chat Baru" atau cari teman belajar di tab Sekitar.',
                textAlign: TextAlign.center,
                style: TextStyle(color: SLColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _openNewChatOrFriendSheet,
                style: ElevatedButton.styleFrom(backgroundColor: SLColors.navy, foregroundColor: Colors.white),
                child: const Text('Mulai Chat Baru'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      children: [
        if (quickPeers.isNotEmpty) ...[
          const Text(
            'Teman Belajar Aktif',
            style: TextStyle(color: SLColors.navy, fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 78,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: quickPeers.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, idx) {
                final p = quickPeers[idx];
                final pname = (p['name'] ?? p['displayName'] ?? 'Teman').toString().trim();
                final safeName = pname.isEmpty ? 'Teman' : pname;
                final pid = p['userId']?.toString() ?? p['id']?.toString() ?? '';
                return GestureDetector(
                  onTap: () => _openChatRoom(
                    peerId: pid,
                    peerName: safeName,
                    level: p['educationLevel']?.toString() ?? p['level']?.toString() ?? '',
                  ),
                  child: SizedBox(
                    width: 58,
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              padding: const EdgeInsets.all(2.5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: SLColors.primary, width: 2),
                              ),
                              child: CircleAvatar(
                                backgroundColor: SLColors.lavender,
                                child: Text(
                                  safeName.substring(0, 1).toUpperCase(),
                                  style: const TextStyle(color: SLColors.navy, fontWeight: FontWeight.w900, fontSize: 16),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 2,
                              bottom: 2,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF22C55E),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          safeName.split(' ').first,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: SLColors.navy, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (_inbox.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: SLColors.border),
            ),
            child: Column(
              children: [
                const Text(
                  'Mulai percakapan pertamamu',
                  style: TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Ketuk avatar teman di atas atau cari teman belajar di tab Sekitar.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: SLColors.textMuted, fontSize: 12),
                ),
              ],
            ),
          )
        else
          ...List.generate(_inbox.length, (i) {
            final c = _inbox[i];
            final unread = int.tryParse('${c['unreadCount'] ?? 0}') ?? 0;
            final streak = int.tryParse('${c['streakDays'] ?? 1}') ?? 1;

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SpringBounce(
                onTap: () => _openChatRoom(
                  peerId: c['peerId'].toString(),
                  peerName: c['peerName'].toString(),
                  level: c['level']?.toString() ?? '',
                ),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: unread > 0 ? SLColors.primary.withValues(alpha: 0.45) : SLColors.border),
                  ),
                  child: Row(
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: SLColors.lavender,
                            child: Text(
                              c['peerName'].toString().substring(0, 1).toUpperCase(),
                              style: const TextStyle(color: SLColors.navy, fontWeight: FontWeight.w900, fontSize: 17),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: SLColors.lime,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: Colors.white, width: 1.5),
                              ),
                              child: Text(
                                '${streak}hr',
                                style: const TextStyle(color: SLColors.navy, fontSize: 9, fontWeight: FontWeight.w900),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    c['peerName'].toString(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: SLColors.navy, fontSize: 14.5, fontWeight: FontWeight.w800),
                                  ),
                                ),
                                Text(
                                  c['timeAgo'].toString(),
                                  style: TextStyle(
                                    color: unread > 0 ? SLColors.primary : SLColors.textMuted,
                                    fontSize: 11,
                                    fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    c['lastMessage'].toString(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: unread > 0 ? SLColors.navy : SLColors.textMuted,
                                      fontSize: 12.5,
                                      fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.w500,
                                    ),
                                  ),
                                ),
                                if (unread > 0) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: SLColors.primary,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '$unread',
                                      style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  /// Dedicated Chat Room with Back Button
  Widget _buildChatRoom() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: SLColors.border)),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  widget.onChatRoomChanged?.call(false);
                  setState(() => _openPeer = null);
                },
                tooltip: 'Kembali ke Daftar Chat',
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: SLColors.navy, size: 19),
              ),
              CircleAvatar(
                radius: 18,
                backgroundColor: SLColors.iceBlue,
                child: Text(
                  _openPeer!['name'].toString().substring(0, 1),
                  style: const TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _openPeer!['name'].toString(),
                      style: const TextStyle(color: SLColors.navy, fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    if ((_openPeer!['level']?.toString() ?? '').isNotEmpty)
                      Text(
                        _openPeer!['level'].toString(),
                        style: const TextStyle(color: SLColors.textMuted, fontSize: 11),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            itemCount: _snaps.length,
            itemBuilder: (_, i) {
              final s = _snaps[i];
              final isMine = s['isMine'] == true;
              final type = s['snapType']?.toString() ?? 'chat';
              final badge = s['badgeLabel']?.toString() ?? '';
              return Align(
                alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 280),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: type == 'duel_invite'
                        ? SLColors.lavender
                        : type == 'study_snap'
                            ? SLColors.lime.withValues(alpha: 0.78)
                            : (isMine ? SLColors.navy : Colors.white),
                    borderRadius: BorderRadius.circular(20),
                    border: (isMine || type != 'chat') ? null : Border.all(color: SLColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (badge.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          margin: const EdgeInsets.only(bottom: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            badge,
                            style: const TextStyle(color: SLColors.navy, fontSize: 10, fontWeight: FontWeight.w800),
                          ),
                        ),
                      Text(
                        s['messageText'].toString(),
                        style: TextStyle(
                          color: (isMine && type == 'chat') ? Colors.white : SLColors.navy,
                          fontSize: 12.8,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            s['timeAgo'].toString(),
                            style: TextStyle(
                              color: (isMine && type == 'chat')
                                  ? Colors.white.withValues(alpha: 0.7)
                                  : SLColors.textMuted,
                              fontSize: 10,
                            ),
                          ),
                          if (type == 'duel_invite' && !isMine) ...[
                            const SizedBox(width: 10),
                            GestureDetector(
                              onTap: widget.onChallengeArena,
                              child: const Text(
                                'Terima Duel',
                                style: TextStyle(
                                  color: SLColors.navy,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SLColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _quickSnapChip(
                      Icons.bolt_rounded,
                      'Study Snap',
                      () => _sendSnap(
                        text: 'Baru saja menyelesaikan sesi latihan hari ini!',
                        snapType: 'study_snap',
                        badgeLabel: 'Study Snap · ${widget.profile?['xp'] ?? 240} XP',
                      ),
                    ),
                    const SizedBox(width: 6),
                    _quickSnapChip(
                      Icons.sports_esports_rounded,
                      'Ajak Battle Royale',
                      () => _sendSnap(
                        text: 'Ayo duel Battle Royale 3 ronde sekarang!',
                        snapType: 'duel_invite',
                        badgeLabel: 'Tantangan Arena',
                      ),
                    ),
                    const SizedBox(width: 6),
                    _quickSnapChip(
                      Icons.local_fire_department_rounded,
                      'Ping Streak',
                      () => _sendSnap(
                        text: 'Ayo jaga streak belajar hari ini!',
                        snapType: 'study_snap',
                        badgeLabel: 'Streak Ping',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      onSubmitted: (v) => _sendSnap(text: v),
                      style: const TextStyle(color: SLColors.navy, fontSize: 13),
                      decoration: const InputDecoration(
                        hintText: 'Tulis pesan snap...',
                        hintStyle: TextStyle(color: SLColors.textMuted, fontSize: 12.5),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      ),
                    ),
                  ),
                  SpringBounce(
                    onTap: _sending ? () {} : () => _sendSnap(text: _msgCtrl.text),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(color: SLColors.navy, shape: BoxShape.circle),
                      child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 2. Snapchat-style Location Radar & "Cari Teman Belajar" (Khusus 1 Jenjang & Sistem Invite)
  Widget _buildNearbyRadarTab() {
    final userEdu = (widget.profile?['educationLevel']?.toString() ?? 'SMP').trim();
    final filteredNearby = _nearby.where((n) {
      final peerEdu = (n['educationLevel']?.toString() ?? '').toUpperCase();
      return peerEdu.contains(userEdu.toUpperCase());
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      children: [
        // Beacon Toggle Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _beaconActive
                  ? [SLColors.lime, const Color(0xFFECFCCB)]
                  : [SLColors.lavender, const Color(0xFFF6F2FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _beaconActive ? SLColors.navy : Colors.white, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: Icon(
                      Icons.wifi_tethering_rounded,
                      color: _beaconActive ? SLColors.navy : SLColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Sedang Cari Teman Belajar',
                      style: TextStyle(color: SLColors.navy, fontSize: 14.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                  CupertinoSwitch(
                    value: _beaconActive,
                    activeTrackColor: SLColors.navy,
                    onChanged: _toggleBeacon,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _beaconActive ? 'Lokasi aktif: $_beaconArea' : 'Mode radar sedang nonaktif',
                style: const TextStyle(color: SLColors.navy, fontSize: 12, fontWeight: FontWeight.w700),
              ),
              Text(
                _beaconActive
                    ? _beaconStatus
                    : 'Aktifkan agar pelajar di sekitar bisa melihat dan mengajakmu belajar bareng.',
                style: const TextStyle(color: SLColors.textMuted, fontSize: 11.5),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _editBeaconDialog,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.edit_location_alt_rounded, size: 13, color: SLColors.primary),
                      SizedBox(width: 5),
                      Text(
                        'Ubah Lokasi & Pesan Ajakan',
                        style: TextStyle(color: SLColors.navy, fontSize: 11.5, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Interactive Radar Map Visual
        Container(
          height: 210,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: const RadialGradient(
              colors: [Color(0xFF2E2178), SLColors.navy],
              radius: 0.85,
            ),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: SLColors.navy.withValues(alpha: 0.18),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _RadarMapPainter(active: _beaconActive)),
              ),
              // Center Me Pin
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: SLColors.lime,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: SLColors.lime.withValues(alpha: 0.4),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.my_location_rounded, size: 14, color: SLColors.navy),
                    SizedBox(width: 4),
                    Text('Kamu', style: TextStyle(color: SLColors.navy, fontSize: 11, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
              // Nearby Student Pins positioned around the radar
              ...List.generate(math.min(4, filteredNearby.length), (idx) {
                final n = filteredNearby[idx];
                final angles = [0.55, 2.35, 3.75, 5.25];
                final radii = [0.62, 0.74, 0.68, 0.78];
                final dx = math.cos(angles[idx]) * radii[idx];
                final dy = math.sin(angles[idx]) * radii[idx];
                return Align(
                  alignment: Alignment(dx, dy),
                  child: GestureDetector(
                    onTap: () {
                      final pid = n['userId'].toString();
                      final isFriend = _friends.any((f) => f['userId']?.toString() == pid || f['id']?.toString() == pid);
                      if (isFriend) {
                        _openChatRoom(
                          peerId: pid,
                          peerName: n['displayName'].toString(),
                          level: n['educationLevel'].toString(),
                        );
                      } else {
                        setState(() => _sentInvites.add(pid));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Undangan pertemanan dikirim ke ${n['displayName']}.')),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 6),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(color: Color(0xFF22C55E), shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${n['displayName'].toString().split(' ').first} · ${n['distanceKm']}km',
                            style: const TextStyle(color: SLColors.navy, fontSize: 10, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Safety Jenjang Badge (Hanya 1 jenjang yang sama)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: SLColors.mintSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: SLColors.mint.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              const Icon(Icons.verified_user_rounded, size: 16, color: SLColors.mint),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Filter Aman Aktif: Hanya menampilkan pelajar jenjang $userEdu & perlu persetujuan undangan.',
                  style: const TextStyle(color: SLColors.navy, fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (_pendingInvites.isNotEmpty) ...[
          const Text(
            'Undangan Pertemanan Masuk',
            style: TextStyle(color: SLColors.navy, fontSize: 14.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ..._pendingInvites.map((inv) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SLColors.cream,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: SLColors.border),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.white,
                      child: Text(inv['displayName'].toString().substring(0, 1).toUpperCase()),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(inv['displayName'].toString(), style: const TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800, fontSize: 13)),
                          Text('${inv['educationLevel']} · Ingin berteman', style: const TextStyle(color: SLColors.textMuted, fontSize: 11)),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _pendingInvites.remove(inv)),
                      child: const Text('Tolak', style: TextStyle(color: SLColors.danger, fontWeight: FontWeight.w800, fontSize: 12)),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        try {
                          await OpenSipilApi.addFriend(peerId: inv['userId'].toString());
                        } catch (_) {}
                        setState(() {
                          _pendingInvites.remove(inv);
                          _friends.add(inv);
                        });
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: SLColors.navy, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12)),
                      child: const Text('Terima', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 8),
        ],

        Text(
          'Pelajar $userEdu di Sekitar (${filteredNearby.length})',
          style: const TextStyle(color: SLColors.navy, fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),

        if (filteredNearby.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: SLColors.border),
            ),
            child: Text(
              'Belum ada pelajar jenjang $userEdu di radius sekitarmu saat ini.',
              style: const TextStyle(color: SLColors.textMuted, fontSize: 12),
            ),
          )
        else
          ...filteredNearby.map((n) {
            final pid = n['userId'].toString();
            final isFriend = _friends.any((f) => f['userId']?.toString() == pid || f['id']?.toString() == pid);
            final isInvited = _sentInvites.contains(pid);
            return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: SLColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: SLColors.iceBlue,
                      child: Text(
                        n['displayName'].toString().substring(0, 1),
                        style: const TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            n['displayName'].toString(),
                            style: const TextStyle(color: SLColors.navy, fontSize: 14, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${n['educationLevel']} · ${n['areaLabel']} (${n['distanceKm']} km)',
                            style: const TextStyle(color: SLColors.textMuted, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: SLColors.canvas,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    n['statusText'].toString(),
                    style: const TextStyle(color: SLColors.navy, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: isFriend
                        ? () => _openChatRoom(
                              peerId: pid,
                              peerName: n['displayName'].toString(),
                              level: n['educationLevel'].toString(),
                            )
                        : isInvited
                            ? null
                            : () {
                                setState(() => _sentInvites.add(pid));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Undangan pertemanan dikirim ke ${n['displayName']}.')),
                                );
                              },
                    icon: Icon(
                      isFriend
                          ? Icons.chat_bubble_rounded
                          : (isInvited ? Icons.hourglass_top_rounded : Icons.person_add_alt_1_rounded),
                      size: 15,
                    ),
                    label: Text(
                      isFriend
                          ? 'Buka Chat'
                          : (isInvited ? 'Undangan Terkirim (Menunggu)' : 'Kirim Undangan Teman'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isFriend ? SLColors.primary : (isInvited ? SLColors.border : SLColors.navy),
                      foregroundColor: isInvited ? SLColors.textMuted : Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  /// 3. Komunitas Belajar Bersama
  Widget _buildCommunitiesTab() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      itemCount: _communities.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final c = _communities[i];
        final joined = c['isJoined'] == true;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: joined ? SLColors.mint : SLColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(color: SLColors.iceBlue, borderRadius: BorderRadius.circular(999)),
                    child: Text(
                      c['topic'].toString(),
                      style: const TextStyle(color: SLColors.navy, fontSize: 10.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${c['levelTag']} · ${c['city']}',
                    style: const TextStyle(color: SLColors.textMuted, fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                c['name'].toString(),
                style: const TextStyle(color: SLColors.navy, fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                c['description'].toString(),
                style: const TextStyle(color: SLColors.textMuted, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.schedule_rounded, size: 14, color: SLColors.skyBlueDeep),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${c['scheduleLabel']} · ${c['memberCount']} anggota',
                      style: const TextStyle(color: SLColors.navy, fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      await OpenSipilApi.toggleJoinCommunity(c['id'].toString());
                      await _loadAll();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: joined ? SLColors.mintSoft : SLColors.navy,
                      foregroundColor: joined ? SLColors.mint : Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                    child: Text(joined ? 'Tergabung' : 'Gabung',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _quickSnapChip(IconData icon, String label, VoidCallback onTap) {
    return SpringBounce(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: SLColors.iceBlue, borderRadius: BorderRadius.circular(999)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: SLColors.navy),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: SLColors.navy, fontSize: 11, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

class _RadarMapPainter extends CustomPainter {
  final bool active;
  _RadarMapPainter({required this.active});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ringPaint = Paint()
      ..color = (active ? SLColors.lime : SLColors.skyBlue).withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    for (final r in [36.0, 68.0, 102.0, 136.0]) {
      canvas.drawCircle(center, r, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarMapPainter old) => old.active != active;
}
