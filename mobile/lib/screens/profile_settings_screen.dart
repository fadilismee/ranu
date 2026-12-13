import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/smart_learn_theme.dart';

class ProfileSettingsScreen extends StatefulWidget {
  final Map<String, dynamic>? profile;
  final VoidCallback onOpenPersonalize;
  final VoidCallback onRefresh;
  final VoidCallback onGoToProgress;
  final VoidCallback onGoToFriends;
  final VoidCallback onGoToSafeSpace;
  final VoidCallback? onLogout;

  const ProfileSettingsScreen({
    super.key,
    required this.profile,
    required this.onOpenPersonalize,
    required this.onRefresh,
    required this.onGoToProgress,
    required this.onGoToFriends,
    required this.onGoToSafeSpace,
    this.onLogout,
  });

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  late bool _notifStudy;
  late bool _notifLomba;
  late bool _lowDataMode;
  late bool _safeQuickHide;

  @override
  void initState() {
    super.initState();
    _syncFromProfile();
  }

  @override
  void didUpdateWidget(covariant ProfileSettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile != widget.profile) {
      _syncFromProfile();
    }
  }

  void _syncFromProfile() {
    _notifStudy = widget.profile?['notifStudy'] != false;
    _notifLomba = widget.profile?['notifLomba'] != false;
    _lowDataMode = widget.profile?['lowDataMode'] == true;
    _safeQuickHide = widget.profile?['safeQuickHide'] != false;
  }

  Future<void> _saveToggle({
    bool? notifStudy,
    bool? notifLomba,
    bool? lowDataMode,
    bool? safeQuickHide,
  }) async {
    setState(() {
      if (notifStudy != null) _notifStudy = notifStudy;
      if (notifLomba != null) _notifLomba = notifLomba;
      if (lowDataMode != null) _lowDataMode = lowDataMode;
      if (safeQuickHide != null) _safeQuickHide = safeQuickHide;
    });
    try {
      await OpenSipilApi.updateSettings(
        notifStudy: notifStudy,
        notifLomba: notifLomba,
        lowDataMode: lowDataMode,
        safeQuickHide: safeQuickHide,
      );
      widget.onRefresh();
    } catch (_) {}
  }

  void _editBioDialog() {
    final ctrl = TextEditingController(
      text: widget.profile?['bioText']?.toString() ?? '',
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Ubah Bio Belajar',
          style: TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Tulis target belajarmu...',
            filled: true,
            fillColor: SLColors.canvas,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              await OpenSipilApi.updateSettings(bioText: ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              widget.onRefresh();
            },
            style: ElevatedButton.styleFrom(backgroundColor: SLColors.navy, foregroundColor: Colors.white),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _openServerConfigDialog() {
    final urlCtrl = TextEditingController(text: OpenSipilApi.baseUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Pengaturan Server API',
          style: TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: TextField(
          controller: urlCtrl,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: 'Server URL',
            filled: true,
            fillColor: SLColors.canvas,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              OpenSipilApi.setCustomBaseUrl(null);
              Navigator.pop(ctx);
              setState(() {});
            },
            child: const Text('Reset'),
          ),
          ElevatedButton(
            onPressed: () {
              OpenSipilApi.setCustomBaseUrl(urlCtrl.text);
              Navigator.pop(ctx);
              setState(() {});
            },
            style: ElevatedButton.styleFrom(backgroundColor: SLColors.navy, foregroundColor: Colors.white),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.profile?['displayName']?.toString() ?? 'Nadia';
    final edu = widget.profile?['educationLevel']?.toString() ?? 'SMP';
    final major = widget.profile?['majorTrack']?.toString() ?? 'Umum';
    final city = widget.profile?['city']?.toString() ?? 'Kota Bandung';
    final bio = widget.profile?['bioText']?.toString() ?? 'Semangat belajar dan kumpulkan XP setiap hari.';
    final avatarKey = widget.profile?['avatarKey']?.toString() ?? 'ranu';
    final xp = widget.profile?['xp'] ?? 240;
    final coins = widget.profile?['coins'] ?? 120;
    final streak = widget.profile?['streakDays'] ?? 5;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 72),
      children: [
        // Profile Hero Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: SLColors.iceBlue,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  RanuUserAvatar(
                    customBytes: OpenSipilApi.customAvatarBytes,
                    avatarKey: avatarKey,
                    size: 74,
                    showEditBadge: true,
                    onTap: () => showRanuAvatarPickerSheet(
                      context: context,
                      currentAvatarKey: avatarKey,
                      onUpdated: () {
                        setState(() {});
                        widget.onRefresh();
                      },
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            color: SLColors.navy,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$edu · $major · $city',
                          style: const TextStyle(
                            color: SLColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _miniStat(Icons.bolt_rounded, '$xp XP', SLColors.lime),
                            _miniStat(Icons.monetization_on_rounded, '$coins Koin', SLColors.cream),
                            _miniStat(Icons.local_fire_department_rounded, '$streak Hari', Colors.white),
                          ],
                        ),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: () => showRanuAvatarPickerSheet(
                            context: context,
                            currentAvatarKey: avatarKey,
                            onUpdated: () {
                              setState(() {});
                              widget.onRefresh();
                            },
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(
                              color: SLColors.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.camera_alt_rounded, size: 13, color: Colors.white),
                                SizedBox(width: 5),
                                Text(
                                  'Ganti Foto Profil (PP)',
                                  style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _editBioDialog,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          bio,
                          style: const TextStyle(color: SLColors.navy, fontSize: 12, height: 1.35),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.edit_rounded, size: 15, color: SLColors.skyBlueDeep),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: widget.onOpenPersonalize,
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: Text('Atur Jenjang ($edu) & Mitra BEM', overflow: TextOverflow.ellipsis),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SLColors.navy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Quick Shortcut Tiles
        Row(
          children: [
            Expanded(
              child: _shortcutCard(
                icon: Icons.bar_chart_rounded,
                title: 'Progres',
                sub: 'Analitik Skill',
                bg: SLColors.lavender,
                onTap: widget.onGoToProgress,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _shortcutCard(
                icon: Icons.forum_rounded,
                title: 'Snap Chat',
                sub: 'Teman Belajar',
                bg: SLColors.lime,
                onTap: widget.onGoToFriends,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _shortcutCard(
                icon: Icons.verified_user_rounded,
                title: 'Aman',
                sub: 'BEM & PPA',
                bg: SLColors.blush,
                onTap: widget.onGoToSafeSpace,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        const Text(
          'Pengaturan Aplikasi',
          style: TextStyle(color: SLColors.navy, fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),

        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SLColors.border),
          ),
          child: Column(
            children: [
              _switchRow(
                icon: Icons.notifications_active_rounded,
                title: 'Pengingat Belajar Harian',
                sub: 'Jaga streak harian tetap aktif',
                value: _notifStudy,
                onChanged: (v) => _saveToggle(notifStudy: v),
              ),
              const Divider(height: 1, color: SLColors.border),
              _switchRow(
                icon: Icons.emoji_events_rounded,
                title: 'Notifikasi Lomba & Beasiswa',
                sub: 'Info lomba baru sesuai jenjang $edu',
                value: _notifLomba,
                onChanged: (v) => _saveToggle(notifLomba: v),
              ),
              const Divider(height: 1, color: SLColors.border),
              _switchRow(
                icon: Icons.data_saver_on_rounded,
                title: 'Mode Hemat Kuota',
                sub: 'Kompres gambar untuk Buddy AI Vision',
                value: _lowDataMode,
                onChanged: (v) => _saveToggle(lowDataMode: v),
              ),
              const Divider(height: 1, color: SLColors.border),
              _switchRow(
                icon: Icons.shield_rounded,
                title: 'Tombol Keluar Cepat Ruang Aman',
                sub: 'Tampilkan tombol alih instan ke halaman belajar',
                value: _safeQuickHide,
                onChanged: (v) => _saveToggle(safeQuickHide: v),
              ),
              const Divider(height: 1, color: SLColors.border),
              ListTile(
                onTap: _openServerConfigDialog,
                leading: const Icon(Icons.dns_rounded, color: SLColors.skyBlueDeep),
                title: const Text(
                  'Server API Backend',
                  style: TextStyle(color: SLColors.navy, fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  OpenSipilApi.baseUrl,
                  style: const TextStyle(color: SLColors.textMuted, fontSize: 11.5),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, color: SLColors.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (widget.onLogout != null)
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: widget.onLogout,
              icon: const Icon(Icons.logout_rounded, size: 18, color: SLColors.danger),
              label: const Text(
                'Keluar Akun / Ganti Pengguna',
                style: TextStyle(color: SLColors.danger, fontWeight: FontWeight.w800),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: BorderSide(color: SLColors.danger.withValues(alpha: 0.3)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
            ),
          ),
      ],
    );
  }

  Widget _miniStat(IconData icon, String label, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: SLColors.navy),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: SLColors.navy, fontSize: 11, fontWeight: FontWeight.w800)),
          ],
        ),
      );

  Widget _shortcutCard({
    required IconData icon,
    required String title,
    required String sub,
    required Color bg,
    required VoidCallback onTap,
  }) =>
      SpringBounce(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: SLColors.navy),
              const SizedBox(height: 8),
              Text(title, style: const TextStyle(color: SLColors.navy, fontSize: 13, fontWeight: FontWeight.w800)),
              Text(sub, style: const TextStyle(color: SLColors.textMuted, fontSize: 10.5)),
            ],
          ),
        ),
      );

  Widget _switchRow({
    required IconData icon,
    required String title,
    required String sub,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Icon(icon, color: SLColors.navy, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: SLColors.navy, fontSize: 13, fontWeight: FontWeight.w700)),
                  Text(sub, style: const TextStyle(color: SLColors.textMuted, fontSize: 11)),
                ],
              ),
            ),
            CupertinoSwitch(
              value: value,
              activeTrackColor: SLColors.navy,
              onChanged: onChanged,
            ),
          ],
        ),
      );
}
