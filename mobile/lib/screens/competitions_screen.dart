import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../theme/smart_learn_theme.dart';

class CompetitionsScreen extends StatefulWidget {
  final List<Map<String, dynamic>> competitions;
  final String userLevel;
  final VoidCallback onRefresh;

  const CompetitionsScreen({
    super.key,
    required this.competitions,
    required this.userLevel,
    required this.onRefresh,
  });

  @override
  State<CompetitionsScreen> createState() => _CompetitionsScreenState();
}

class _CompetitionsScreenState extends State<CompetitionsScreen> {
  int _sectionTab = 0; // 0: Info Lomba, 1: Course & Seminar
  String _filter = 'Semua';
  String _search = '';
  final _searchCtrl = TextEditingController();
  final _picker = ImagePicker();
  final Map<String, Uint8List> _customPosters = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPosterFor(String compId) async {
    try {
      final f = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 85);
      if (f == null) return;
      final bytes = await f.readAsBytes();
      if (mounted) {
        setState(() => _customPosters[compId] = bytes);
      }
    } catch (_) {}
  }

  static const _filters = [
    'Semua',
    'Sesuai Jenjangku',
    'Bahasa Inggris',
    'Sains & Logika',
    'Riset & Teknologi',
    'Coding & Digital',
  ];

  static const _cardTints = [
    SLColors.iceBlue,
    SLColors.lavender,
    SLColors.lime,
    SLColors.cream,
    SLColors.blush,
  ];

  Future<void> _toggleBookmark(String id) async {
    await OpenSipilApi.toggleCompetitionBookmark(id);
    widget.onRefresh();
  }

  bool get _canManagePoster {
    final role = OpenSipilApi.currentUser?['role']?.toString().toLowerCase() ?? 'pelajar';
    return role == 'admin' || role == 'bem' || role == 'bem_kampus';
  }

  String _officialLinkFor(Map<String, dynamic> c) {
    final raw = c['registrationUrl']?.toString().trim() ?? c['link']?.toString().trim() ?? '';
    if (raw.isNotEmpty) return raw;
    final org = c['organizer']?.toString().toLowerCase() ?? '';
    if (org.contains('puspresnas') || org.contains('kemendik')) {
      return 'https://pusatprestasinasional.kemdikbud.go.id/';
    }
    return 'https://ranubuddy.id/lomba/${Uri.encodeComponent(c['id']?.toString() ?? 'info')}';
  }

  void _openDetail(Map<String, dynamic> c, {int index = 0}) {
    final isSaved = c['bookmarked'] == true;
    final compId = c['id'].toString();
    final link = _officialLinkFor(c);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 428,
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
          child: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(32),
            ),
            child: ListView(
              shrinkWrap: true,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: SLColors.lime,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${c['level']} · GRATIS',
                        style: const TextStyle(
                          color: SLColors.navy,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Tutup detail lomba',
                      child: InkWell(
                        onTap: () => Navigator.pop(context),
                        borderRadius: BorderRadius.circular(999),
                        child: const SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            CupertinoIcons.xmark_circle_fill,
                            color: SLColors.textMuted,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Poster tampil penuh saat lomba diklik
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: _buildCompetitionPoster(
                    comp: c,
                    index: index,
                    customBytes: _customPosters[compId],
                    onUploadPoster: () => _pickPosterFor(compId),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  c['title'].toString(),
                  style: const TextStyle(
                    color: SLColors.navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Penyelenggara: ${c['organizer']}',
                  style: const TextStyle(
                    color: SLColors.skyBlue,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  c['description'].toString(),
                  style: const TextStyle(color: SLColors.textMuted, fontSize: 13, height: 1.45),
                ),
                const SizedBox(height: 14),
                _detailBox(Icons.calendar_today_rounded, 'Jadwal & Tahapan', c['timelineText']?.toString() ?? c['deadlineLabel']?.toString() ?? 'Mei 2026', SLColors.iceBlue),
                const SizedBox(height: 8),
                _detailBox(Icons.assignment_rounded, 'Syarat Peserta', c['requirementsText']?.toString() ?? '-', SLColors.cream),
                const SizedBox(height: 8),
                _detailBox(Icons.emoji_events_rounded, 'Hadiah & Manfaat', c['prizeSummary'].toString(), SLColors.mintSoft),
                const SizedBox(height: 8),
                _detailBox(Icons.lightbulb_rounded, 'Tips Persiapan', c['prepTipsText']?.toString() ?? '-', SLColors.lavender.withValues(alpha: 0.5)),
                const SizedBox(height: 14),
                // Tombol Link Resmi Pendaftaran
                SpringBounce(
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: link));
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Link resmi disalin: $link')),
                      );
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      color: SLColors.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.open_in_new_rounded, color: Colors.white, size: 17),
                        SizedBox(width: 6),
                        Text(
                          'Buka / Salin Link Pendaftaran Resmi',
                          style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SpringBounce(
                  onTap: () {
                    _toggleBookmark(c['id'].toString());
                    Navigator.pop(context);
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      color: isSaved ? SLColors.mint : SLColors.navy,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isSaved ? Icons.check_circle_rounded : Icons.bookmark_add_rounded,
                          color: Colors.white,
                          size: 17,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isSaved ? 'Tersimpan di Targetku' : 'Simpan & Ikuti Lomba',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailBox(IconData icon, String title, String body, Color bg) => Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: SLColors.navy),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: const TextStyle(
                    color: SLColors.navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              body,
              style: const TextStyle(color: SLColors.navy, fontSize: 12.5, height: 1.38),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final filtered = widget.competitions.where((c) {
      final matchFilter = _filter == 'Semua'
          ? true
          : _filter == 'Sesuai Jenjangku'
              ? c['level'].toString().toLowerCase().contains(widget.userLevel.toLowerCase())
              : c['category'] == _filter;
      if (!matchFilter) return false;
      if (_search.trim().isEmpty) return true;
      final q = _search.toLowerCase();
      return c['title'].toString().toLowerCase().contains(q) ||
          c['organizer'].toString().toLowerCase().contains(q) ||
          c['category'].toString().toLowerCase().contains(q);
    }).toList();

    final savedCount = widget.competitions.where((c) => c['bookmarked'] == true).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        // Trophy Character Banner
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFEDE6FF), Color(0xFFF6F2FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          child: Row(
            children: [
              const CharacterArt(
                assetPath: 'assets/images/naya_trophy.png',
                size: 84,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Info Lomba & Course',
                      style: TextStyle(
                        color: SLColors.navy,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Lomba "${widget.userLevel}", poster resmi & course mahasiswa.',
                      style: const TextStyle(color: SLColors.textMuted, fontSize: 11.5),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded, size: 14, color: Color(0xFFF59E0B)),
                          const SizedBox(width: 4),
                          Text(
                            '$savedCount Target Disimpan',
                            style: const TextStyle(
                              color: SLColors.navy,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Segment Toggle: Info Lomba | Course & Seminar
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: SLColors.lavender,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _sectionTab = 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _sectionTab == 0 ? SLColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Info Lomba (${widget.competitions.length})',
                      style: TextStyle(
                        color: _sectionTab == 0 ? Colors.white : SLColors.navy,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _sectionTab = 1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _sectionTab == 1 ? SLColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Course & Seminar (${OpenSipilApi.campusPrograms.length})',
                      style: TextStyle(
                        color: _sectionTab == 1 ? Colors.white : SLColors.navy,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (_sectionTab == 1) ...[
          if (OpenSipilApi.campusPrograms.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('Belum ada course atau seminar tersedia.')),
            )
          else
            ...OpenSipilApi.campusPrograms.map((p) {
              final isFree = p['isFree'] == true;
              final enrolled = int.tryParse('${p['enrolledCount'] ?? 0}') ?? 0;
              final quota = int.tryParse('${p['quota'] ?? 100}') ?? 100;
              final priceVal = num.tryParse('${p['priceIdr'] ?? 0}') ?? 0;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: SLColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: SLColors.lavender,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            (p['kind'] ?? 'course').toString().toUpperCase(),
                            style: const TextStyle(
                              color: SLColors.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: isFree ? const Color(0xFFDCFCE7) : SLColors.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isFree ? 'GRATIS' : 'Rp ${priceVal.round()}',
                            style: TextStyle(
                              color: isFree ? const Color(0xFF15803D) : Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      p['title']?.toString() ?? '',
                      style: const TextStyle(
                        color: SLColors.navy,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${p['creatorName']} · ${p['university']}',
                      style: const TextStyle(color: SLColors.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${p['scheduleLabel']} · ${p['format']} · $enrolled/$quota peserta',
                      style: const TextStyle(
                        color: SLColors.primary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SLColors.navy,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          try {
                            await OpenSipilApi.enrollCampusProgram(p['id'].toString());
                            widget.onRefresh();
                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(content: Text('Berhasil mendaftar: ${p['title']}')),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(content: Text(e.toString())),
                              );
                            }
                          }
                        },
                        child: Text(isFree ? 'Daftar Gratis' : 'Daftar Course / Seminar'),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ] else ...[
        // Search Lomba
        TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _search = v),
          decoration: SLInput.soft(
            label: 'Cari lomba, bidang, atau penyelenggara...',
          ).copyWith(
            prefixIcon: const Icon(Icons.search_rounded, size: 19, color: SLColors.textMuted),
          ),
        ),
        const SizedBox(height: 12),

        // Category Filter Pills
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final f = _filters[idx];
              final active = f == _filter;
              return SpringBounce(
                onTap: () => setState(() => _filter = f),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: active ? SLColors.navy : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: active ? SLColors.navy : SLColors.border,
                    ),
                  ),
                  child: Text(
                    f,
                    style: TextStyle(
                      color: active ? Colors.white : SLColors.navy,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        ...filtered.asMap().entries.map((entry) {
          final c = entry.value;
          final idx = entry.key;
          final compId = c['id'].toString();
          final tint = _cardTints[idx % _cardTints.length];
          final isSaved = c['bookmarked'] == true;
          final customPoster = _customPosters[compId];

          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: SpringBounce(
              onTap: () => _openDetail(c, index: idx),
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: SLColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: SLColors.navy.withValues(alpha: 0.05),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Poster Header for every Competition Section
                    _buildCompetitionPoster(
                      comp: c,
                      index: idx,
                      customBytes: customPoster,
                      onUploadPoster: () => _pickPosterFor(compId),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: tint,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${c['category']} · ${c['level']}',
                                  style: const TextStyle(
                                    color: SLColors.navy,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: SLColors.mintSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'GRATIS',
                            style: TextStyle(
                              color: SLColors.mint,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      c['title'].toString(),
                      style: const TextStyle(
                        color: SLColors.navy,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      c['organizer'].toString(),
                      style: const TextStyle(
                        color: SLColors.skyBlue,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      c['description'].toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: SLColors.textMuted, fontSize: 12.5, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: SpringBounce(
                            onTap: () => _toggleBookmark(c['id'].toString()),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: isSaved ? SLColors.mint : SLColors.navy,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    isSaved ? Icons.check_circle_rounded : Icons.bookmark_border_rounded,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    isSaved ? 'Tersimpan' : 'Simpan Target',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: SLColors.iceBlue,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Detail & Syarat',
                                style: TextStyle(
                                  color: SLColors.navy,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(Icons.arrow_forward_rounded, size: 14, color: SLColors.navy),
                            ],
                          ),
                        ),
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
      ],
    );
  }

  Widget _buildCompetitionPoster({
    required Map<String, dynamic> comp,
    required int index,
    required Uint8List? customBytes,
    required VoidCallback onUploadPoster,
  }) {
    const posterGradients = [
      [Color(0xFF1E164B), Color(0xFF5B3BFF)],
      [Color(0xFF0F172A), Color(0xFF0284C7)],
      [Color(0xFF14532D), Color(0xFF16A34A)],
      [Color(0xFF701A75), Color(0xFFDB2777)],
    ];
    final grad = posterGradients[index % posterGradients.length];
    final deadline = comp['deadlineLabel']?.toString() ?? comp['deadline']?.toString() ?? 'Mei 2026';
    final serverPoster = comp['posterUrl']?.toString() ?? '';

    Widget? remoteOrDataPoster;
    if (serverPoster.startsWith('data:image/')) {
      try {
        final base64Part = serverPoster.split(',').last;
        remoteOrDataPoster = Image.memory(base64Decode(base64Part), fit: BoxFit.cover);
      } catch (_) {}
    } else if (serverPoster.startsWith('http')) {
      remoteOrDataPoster = Image.network(serverPoster, fit: BoxFit.cover);
    }

    return SizedBox(
      height: 152,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (customBytes != null)
            Image.memory(customBytes, fit: BoxFit.cover)
          else if (remoteOrDataPoster != null)
            remoteOrDataPoster
          else
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: grad,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -24,
                    top: -24,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 6,
                    child: Opacity(
                      opacity: 0.92,
                      child: CharacterArt(
                        assetPath: index.isEven ? 'assets/images/naya.png' : 'assets/images/ranu.png',
                        size: 92,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 108, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: SLColors.lime,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'POSTER RESMI · ${comp['level']}',
                            style: const TextStyle(color: SLColors.navy, fontSize: 9.5, fontWeight: FontWeight.w900),
                          ),
                        ),
                        Text(
                          comp['title'].toString(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                        Row(
                          children: [
                            const Icon(Icons.event_available_rounded, size: 13, color: SLColors.lime),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Batas: $deadline',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (_canManagePoster)
            Positioned(
              right: 10,
              top: 10,
              child: GestureDetector(
                onTap: onUploadPoster,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add_photo_alternate_rounded, size: 13, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        customBytes != null ? 'Ganti Poster' : 'Upload Poster',
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
