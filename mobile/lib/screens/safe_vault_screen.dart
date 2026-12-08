import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../theme/liquid_glass.dart';

class SafeVaultScreen extends StatefulWidget {
  final RegionScope scope;

  const SafeVaultScreen({super.key, required this.scope});

  @override
  State<SafeVaultScreen> createState() => _SafeVaultScreenState();
}

class _SafeVaultScreenState extends State<SafeVaultScreen> {
  String _tab = 'anak';
  String _childSubType = 'BULLYING';
  bool _blur = true;
  final _locCtrl = TextEditingController();
  final _chronoCtrl = TextEditingController();
  String? _childRef;
  Map<String, dynamic>? _stats;
  Map<String, dynamic>? _tkdd;

  final _wbTitle = TextEditingController();
  final _wbDetail = TextEditingController();
  final _wbLookup = TextEditingController(text: 'OS-WB-7K9P-44MX');
  final _wbReply = TextEditingController();
  String? _newCode;
  Map<String, dynamic>? _wbCase;

  List<Map<String, dynamic>> _logs = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait([
        OpenSipilApi.getChildStats(widget.scope.provCode),
        OpenSipilApi.getLiveTkdd(widget.scope),
        OpenSipilApi.lookupWhistleblower(_wbLookup.text),
        OpenSipilApi.getAiLogs(),
      ]);
      if (mounted) {
        setState(() {
          _stats = r[0] as Map<String, dynamic>?;
          _tkdd = r[1] as Map<String, dynamic>?;
          _wbCase = r[2] as Map<String, dynamic>?;
          _logs = r[3] as List<Map<String, dynamic>>;
        });
      }
    } catch (_) {}
  }

  Future<void> _submitChild() async {
    if (_locCtrl.text.trim().isEmpty || _chronoCtrl.text.trim().isEmpty) return;
    final code = await OpenSipilApi.submitChildReport(
      provCode: widget.scope.provCode,
      regionName: widget.scope.regionName,
      subType: _childSubType,
      reporterRole: 'saksi',
      locationArea: _locCtrl.text.trim(),
      chronology: _chronoCtrl.text.trim(),
    );
    _locCtrl.clear();
    _chronoCtrl.clear();
    setState(() => _childRef = code);
    _load();
  }

  Future<void> _submitWb() async {
    if (_wbTitle.text.trim().isEmpty || _wbDetail.text.trim().isEmpty) return;
    final code = await OpenSipilApi.submitWhistleblower(
      regionName: widget.scope.regionName,
      title: _wbTitle.text.trim(),
      secretDetail: _wbDetail.text.trim(),
    );
    _wbTitle.clear();
    _wbDetail.clear();
    _wbLookup.text = code;
    final found = await OpenSipilApi.lookupWhistleblower(code);
    if (mounted) {
      setState(() {
        _newCode = code;
        _wbCase = found;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = PaletteScope.of(context).palette;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 120),
      children: [
        Text('Ruang Aman',
            style: TextStyle(color: p.textPrimary, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
        const SizedBox(height: 2),
        Text('Laporan sensitif tidak pernah tampil di publik',
            style: TextStyle(color: p.textMuted, fontSize: 12.5)),
        const SizedBox(height: 16),
        ObsidianSegmentedTabs<String>(
          selected: _tab,
          onChanged: (v) => setState(() => _tab = v),
          items: const [
            (value: 'anak', label: 'Anak'),
            (value: 'wb', label: 'Whistleblower'),
            (value: 'ai', label: 'Log AI'),
          ],
        ),
        const SizedBox(height: 18),
        if (_tab == 'anak') ..._buildChild(p),
        if (_tab == 'wb') ..._buildWb(p),
        if (_tab == 'ai') ..._buildLogs(p),
      ],
    );
  }

  List<Widget> _buildChild(AppPalette p) {
    final ppa = (_tkdd?['highlights'] as Map<String, dynamic>?)?['perlindunganAnak'] as Map<String, dynamic>?;
    return [
      // Soft blush hero
      SoftBentoCard(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: p.isDark
              ? [const Color(0xFF2A1A22), const Color(0xFF1A1D25)]
              : [const Color(0xFFFFEEF1), const Color(0xFFFFF7F0)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(color: Color(0xFFFF6B8B), shape: BoxShape.circle),
                  child: const Icon(CupertinoIcons.heart_fill, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Lapor untuk dibina,\nbukan untuk diviralkan',
                      style: TextStyle(color: p.textPrimary, fontSize: 15.5, fontWeight: FontWeight.w800, height: 1.25)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _miniStat(p, '${_stats?['bullyingCount'] ?? 0}', 'Aduan bullying')),
                const SizedBox(width: 8),
                Expanded(child: _miniStat(p, '${_stats?['youthOrderCount'] ?? 0}', 'Ketertiban remaja')),
                const SizedBox(width: 8),
                Expanded(
                  child: _miniStat(p, ppa == null ? '-' : '${ppa['percentage']}%', 'Dana PPA cair'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            StadiumPillButton(
              label: 'Darurat? Hubungi SAPA 129',
              icon: CupertinoIcons.phone_fill,
              tone: PillTone.crimson,
              expand: true,
              onTap: () {},
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),

      // Auto-blur preview
      SoftBentoCard(
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: _blur ? 7 : 0, sigmaY: _blur ? 7 : 0),
                child: Container(
                  width: 66,
                  height: 66,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xFFFBBF24), Color(0xFFF43F5E)]),
                  ),
                  alignment: Alignment.center,
                  child: const Text('🙂\nSMPN',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.black87)),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('AI Auto-Blur di HP',
                      style: TextStyle(color: p.textPrimary, fontSize: 14, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text('Wajah & badge sekolah disensor sebelum foto terkirim.',
                      style: TextStyle(color: p.textMuted, fontSize: 11.5, height: 1.35)),
                ],
              ),
            ),
            CupertinoSwitch(
              value: _blur,
              activeTrackColor: AppPalette.tangerine,
              onChanged: (v) => setState(() => _blur = v),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),

      // Form
      SoftBentoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ObsidianSegmentedTabs<String>(
              selected: _childSubType,
              onChanged: (v) => setState(() => _childSubType = v),
              items: const [
                (value: 'BULLYING', label: 'Perundungan'),
                (value: 'YOUTH_PUBLIC_ORDER', label: 'Ketertiban Remaja'),
              ],
            ),
            const SizedBox(height: 14),
            if (_childRef != null) _successBanner('Tersimpan privat • Kode $_childRef'),
            _input(p, _locCtrl, 'Di mana kejadiannya? (sekolah/taman)'),
            const SizedBox(height: 10),
            _input(p, _chronoCtrl, 'Ceritakan singkat apa yang terjadi...', maxLines: 3),
            const SizedBox(height: 14),
            StadiumPillButton(
              label: 'Kirim Tertutup',
              icon: CupertinoIcons.lock_fill,
              expand: true,
              onTap: _submitChild,
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildWb(AppPalette p) {
    final msgs = List<Map<String, dynamic>>.from((_wbCase?['verifierMessages'] as List?) ?? []);
    return [
      // Dark obsidian vault hero
      Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: const Color(0xFF111418), borderRadius: BorderRadius.circular(28)),
        child: Stack(
          children: [
            Positioned(
              right: -50,
              top: -50,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    const Color(0xFF34D399).withValues(alpha: 0.35),
                    Colors.transparent,
                  ]),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(CupertinoIcons.lock_shield_fill, color: Color(0xFF34D399), size: 30),
                  const SizedBox(height: 12),
                  const Text('Tanpa akun. Tanpa jejak.',
                      style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('Kamu cuma pegang satu kode rahasia. Server hanya menyimpan hash-nya.',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12, height: 1.4)),
                  if (_newCode != null) ...[
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: () => Clipboard.setData(ClipboardData(text: _newCode!)),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFF34D399).withValues(alpha: 0.4)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('KODE RAHASIA • ketuk untuk salin',
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 10)),
                            const SizedBox(height: 4),
                            Text(_newCode!,
                                style: const TextStyle(
                                    color: Color(0xFF34D399),
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      SoftBentoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Laporkan penyimpangan',
                style: TextStyle(color: p.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            _input(p, _wbTitle, 'Subjek (mis. pemotongan dana proyek)'),
            const SizedBox(height: 10),
            _input(p, _wbDetail, 'Rincian & bukti...', maxLines: 3),
            const SizedBox(height: 14),
            StadiumPillButton(
              label: 'Enkripsi & Buat Kode',
              icon: CupertinoIcons.shield_lefthalf_fill,
              tone: PillTone.mint,
              expand: true,
              onTap: _submitWb,
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      SoftBentoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cek balasan verifikator',
                style: TextStyle(color: p.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _input(p, _wbLookup, 'OS-WB-XXXX-XXXX')),
                const SizedBox(width: 8),
                StadiumPillButton(
                  label: 'Buka',
                  compact: true,
                  onTap: () async {
                    final r = await OpenSipilApi.lookupWhistleblower(_wbLookup.text);
                    setState(() => _wbCase = r);
                  },
                ),
              ],
            ),
            if (_wbCase != null) ...[
              const SizedBox(height: 14),
              Text(_wbCase!['title'].toString(),
                  style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(_wbCase!['status'].toString(),
                  style: const TextStyle(color: AppPalette.mint, fontSize: 11.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              ...msgs.map((m) {
                final mine = m['sender'] == 'Pelapor';
                return Align(
                  alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 290),
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: mine ? AppPalette.obsidian : p.subtleSurface,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: Radius.circular(mine ? 18 : 4),
                        bottomRight: Radius.circular(mine ? 4 : 18),
                      ),
                    ),
                    child: Text(m['text'].toString(),
                        style: TextStyle(color: mine ? Colors.white : p.textPrimary, fontSize: 12.5, height: 1.4)),
                  ),
                );
              }),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(child: _input(p, _wbReply, 'Balas anonim...')),
                  const SizedBox(width: 8),
                  StadiumPillButton(
                    label: 'Kirim',
                    compact: true,
                    tone: PillTone.tangerine,
                    onTap: () async {
                      if (_wbReply.text.trim().isEmpty) return;
                      await OpenSipilApi.replyWhistleblower(_wbLookup.text, _wbReply.text.trim());
                      _wbReply.clear();
                      final u = await OpenSipilApi.lookupWhistleblower(_wbLookup.text);
                      setState(() => _wbCase = u);
                    },
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildLogs(AppPalette p) {
    Color c(String a) => switch (a) {
          'DIBLOKIR_BUZZER' => const Color(0xFFE5484D),
          'DIALIHKAN_PRIVAT_ANAK' => const Color(0xFFFF6B8B),
          'DITAHAN_DOXING' => AppPalette.tangerine,
          _ => AppPalette.mint,
        };
    IconData ic(String a) => switch (a) {
          'DIBLOKIR_BUZZER' => CupertinoIcons.xmark_shield_fill,
          'DIALIHKAN_PRIVAT_ANAK' => CupertinoIcons.eye_slash_fill,
          'DITAHAN_DOXING' => CupertinoIcons.hand_raised_fill,
          _ => CupertinoIcons.checkmark_shield_fill,
        };
    return _logs.map((l) {
      final a = l['action'].toString();
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: SoftBentoCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: c(a).withValues(alpha: 0.14), shape: BoxShape.circle),
                child: Icon(ic(a), size: 17, color: c(a)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l['summary'].toString(),
                        style: TextStyle(color: p.textPrimary, fontSize: 13, fontWeight: FontWeight.w700, height: 1.3)),
                    const SizedBox(height: 4),
                    Text('${l['regionName']} • ${l['timestamp']}',
                        style: TextStyle(color: p.textMuted, fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  Widget _miniStat(AppPalette p, String value, String label) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: p.isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: TextStyle(color: p.textPrimary, fontSize: 18, fontWeight: FontWeight.w800)),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textMuted, fontSize: 10.5)),
        ],
      ),
    );
  }

  Widget _successBanner(String text) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppPalette.mint.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(16)),
      child: Text('✓ $text', style: const TextStyle(color: AppPalette.mint, fontSize: 12.5, fontWeight: FontWeight.w700)),
    );
  }

  Widget _input(AppPalette p, TextEditingController ctrl, String hint, {int maxLines = 1}) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      style: TextStyle(color: p.textPrimary, fontSize: 13),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: p.textSoft, fontSize: 12.5),
        filled: true,
        fillColor: p.subtleSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      ),
    );
  }
}
