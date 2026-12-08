import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/liquid_glass.dart';

class CreateReportSheet extends StatefulWidget {
  final RegionScope currentScope;
  final VoidCallback onCreated;
  final VoidCallback onJumpToVault;

  const CreateReportSheet({
    super.key,
    required this.currentScope,
    required this.onCreated,
    required this.onJumpToVault,
  });

  @override
  State<CreateReportSheet> createState() => _CreateReportSheetState();
}

class _CreateReportSheetState extends State<CreateReportSheet> {
  int _step = 1;
  String _category = 'Infrastruktur';
  String _linked = 'Belanja Modal';
  bool _captured = false;
  bool _anon = true;
  bool _sending = false;
  String? _err;

  final _kec = TextEditingController(text: 'Coblong');
  final _inst = TextEditingController();
  final _title = TextEditingController();
  final _chrono = TextEditingController();

  bool get _fallback => widget.currentScope.provCode == '--';
  String get _regionLabel => _fallback ? 'Kota Bandung' : widget.currentScope.regionName;

  static const _cats = [
    ('Infrastruktur', CupertinoIcons.hammer_fill, Color(0xFFF26B27), 'Belanja Modal'),
    ('Proyek & APBD', CupertinoIcons.chart_bar_alt_fill, Color(0xFF6366F1), 'Belanja Modal'),
    ('Pungli & Layanan', CupertinoIcons.exclamationmark_shield_fill, Color(0xFFE5484D), 'Belanja Pegawai'),
    ('Lingkungan', CupertinoIcons.leaf_arrow_circlepath, Color(0xFF1EA966), 'Belanja Barang dan Jasa'),
  ];

  Future<void> _submit() async {
    if (_title.text.trim().isEmpty || _chrono.text.trim().isEmpty) {
      setState(() => _err = 'Judul dan cerita singkat masih kosong.');
      return;
    }
    setState(() {
      _sending = true;
      _err = null;
    });
    final res = await OpenSipilApi.submitCivicReport(
      provCode: _fallback ? '10' : widget.currentScope.provCode,
      pemdaCode: _fallback ? '17' : widget.currentScope.pemdaCode,
      provinceName: _fallback ? 'Provinsi Jawa Barat' : widget.currentScope.provinceName,
      regionName: _regionLabel,
      kecamatan: _kec.text.trim().isEmpty ? 'Pusat' : _kec.text.trim(),
      category: _category,
      linkedApbdAccount: _linked,
      targetInstitution: _inst.text.trim().isEmpty ? 'Dinas terkait $_regionLabel' : _inst.text.trim(),
      title: _title.text.trim(),
      chronology: _chrono.text.trim(),
      isAnonymous: _anon,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (!res.ok) {
      setState(() => _err = res.error);
      return;
    }
    widget.onCreated();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = PaletteScope.of(context).palette;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 432),
        child: Container(
          margin: EdgeInsets.fromLTRB(10, 30, 10, MediaQuery.of(context).viewInsets.bottom + 10),
          decoration: BoxDecoration(color: p.sheet, borderRadius: BorderRadius.circular(34)),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Warm peach header strip
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: p.isDark
                          ? [AppPalette.tangerine.withValues(alpha: 0.18), p.sheet]
                          : [const Color(0xFFFDE2CC), p.sheet],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (_step > 1)
                            SpringTap(
                              onTap: () => setState(() => _step--),
                              child: _circleIcon(p, CupertinoIcons.chevron_left),
                            ),
                          const Spacer(),
                          ...List.generate(3, (i) {
                            final on = _step >= i + 1;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: _step == i + 1 ? 24 : 8,
                              height: 8,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                color: on ? AppPalette.tangerine : p.textSoft.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            );
                          }),
                          const Spacer(),
                          SpringTap(
                            onTap: () => Navigator.pop(context),
                            child: _circleIcon(p, CupertinoIcons.xmark),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        switch (_step) {
                          1 => 'Mau lapor apa\nhari ini?',
                          2 => 'Foto buktinya\ndan tandai lokasi',
                          _ => 'Ceritakan\nsingkat saja',
                        },
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                          letterSpacing: -0.7,
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: switch (_step) {
                      1 => _step1(p),
                      2 => _step2(p),
                      _ => _step3(p),
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _step1(AppPalette p) => [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.25,
          children: _cats.map((c) {
            return SpringTap(
              onTap: () => setState(() {
                _category = c.$1;
                _linked = c.$4;
                _step = 2;
              }),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.$3.withValues(alpha: p.isDark ? 0.16 : 0.09),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(color: c.$3, shape: BoxShape.circle),
                      child: Icon(c.$2, color: Colors.white, size: 18),
                    ),
                    Text(c.$1,
                        style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        Text('Kasus sensitif? Pakai jalur aman',
            style: TextStyle(color: p.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        _sensitiveRow(p, CupertinoIcons.heart_fill, const Color(0xFFFF6B8B), 'Anak & Perundungan',
            'Tertutup + wajah otomatis di-blur'),
        const SizedBox(height: 8),
        _sensitiveRow(p, CupertinoIcons.lock_fill, AppPalette.mint, 'Whistleblower Korupsi',
            'Tanpa akun, cukup kode rahasia'),
      ];

  List<Widget> _step2(AppPalette p) => [
        // Camera viewfinder (obsidian)
        SpringTap(
          onTap: () => setState(() => _captured = !_captured),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 170,
            decoration: BoxDecoration(
              color: AppPalette.obsidian,
              borderRadius: BorderRadius.circular(26),
              gradient: _captured
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1E3A5F), Color(0xFF0F172A)],
                    )
                  : null,
            ),
            child: Stack(
              children: [
                // Corner brackets
                ...[
                  Alignment.topLeft,
                  Alignment.topRight,
                  Alignment.bottomLeft,
                  Alignment.bottomRight,
                ].map((a) => Align(
                      alignment: a,
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            border: Border(
                              top: a.y < 0 ? const BorderSide(color: Colors.white54, width: 2.5) : BorderSide.none,
                              bottom: a.y > 0 ? const BorderSide(color: Colors.white54, width: 2.5) : BorderSide.none,
                              left: a.x < 0 ? const BorderSide(color: Colors.white54, width: 2.5) : BorderSide.none,
                              right: a.x > 0 ? const BorderSide(color: Colors.white54, width: 2.5) : BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                    )),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _captured ? AppPalette.mint : Colors.white,
                          border: Border.all(color: Colors.white24, width: 5),
                        ),
                        child: Icon(
                          _captured ? CupertinoIcons.checkmark : CupertinoIcons.camera_fill,
                          color: _captured ? Colors.white : AppPalette.obsidian,
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _captured ? 'Foto terkunci • GPS publik dihapus' : 'Ketuk untuk ambil foto',
                        style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: p.subtleSurface, borderRadius: BorderRadius.circular(20)),
          child: Row(
            children: [
              const Icon(CupertinoIcons.location_solid, color: AppPalette.tangerine, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_regionLabel,
                        style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w800)),
                    Text('Kategori: $_category • Pos $_linked',
                        style: TextStyle(color: p.textMuted, fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _input(p, _kec, 'Kecamatan'),
        const SizedBox(height: 10),
        _input(p, _inst, 'Dinas / fasilitas terkait (opsional)'),
        const SizedBox(height: 18),
        StadiumPillButton(
          label: 'Lanjut',
          expand: true,
          onTap: () => setState(() => _step = 3),
        ),
      ];

  List<Widget> _step3(AppPalette p) => [
        _input(p, _title, 'Judul singkat, mis. "Jalan berlubang depan SD"'),
        const SizedBox(height: 10),
        _input(p, _chrono, 'Apa yang terjadi & dampaknya ke warga?', maxLines: 4),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: p.subtleSurface, borderRadius: BorderRadius.circular(20)),
          child: Row(
            children: [
              Icon(CupertinoIcons.eye_slash_fill, size: 17, color: p.textMuted),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Sembunyikan nama saya',
                    style: TextStyle(color: p.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
              ),
              CupertinoSwitch(
                value: _anon,
                activeTrackColor: AppPalette.tangerine,
                onChanged: (v) => setState(() => _anon = v),
              ),
            ],
          ),
        ),
        if (_err != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: p.isDark ? AppPalette.tangerine.withValues(alpha: 0.15) : AppPalette.blushSoft,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(CupertinoIcons.sparkles, color: AppPalette.tangerine, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(_err!, style: TextStyle(color: p.textPrimary, fontSize: 12, height: 1.4)),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        StadiumPillButton(
          label: _sending ? 'AI sedang memeriksa...' : 'Kirim Laporan',
          icon: CupertinoIcons.paperplane_fill,
          tone: PillTone.tangerine,
          expand: true,
          onTap: _sending ? null : _submit,
        ),
        const SizedBox(height: 10),
        Center(
          child: Text('Dicek AI anti-buzzer & anti-doxing sebelum tayang',
              style: TextStyle(color: p.textSoft, fontSize: 11)),
        ),
      ];

  Widget _sensitiveRow(AppPalette p, IconData icon, Color c, String title, String sub) {
    return SpringTap(
      onTap: () {
        Navigator.pop(context);
        widget.onJumpToVault();
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: c.withValues(alpha: 0.14), shape: BoxShape.circle),
              child: Icon(icon, color: c, size: 16),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: p.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                  Text(sub, style: TextStyle(color: p.textMuted, fontSize: 11)),
                ],
              ),
            ),
            Icon(CupertinoIcons.chevron_right, size: 14, color: p.textSoft),
          ],
        ),
      ),
    );
  }

  Widget _circleIcon(AppPalette p, IconData icon) => Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: p.isDark ? Colors.white.withValues(alpha: 0.1) : Colors.white.withValues(alpha: 0.85),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 15, color: p.textPrimary),
      );

  Widget _input(AppPalette p, TextEditingController c, String hint, {int maxLines = 1}) {
    return TextField(
      controller: c,
      maxLines: maxLines,
      style: TextStyle(color: p.textPrimary, fontSize: 13.5),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: p.textSoft, fontSize: 13),
        filled: true,
        fillColor: p.subtleSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      ),
    );
  }
}
