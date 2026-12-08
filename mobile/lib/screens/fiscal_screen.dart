import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/liquid_glass.dart';

class FiscalExplorerScreen extends StatefulWidget {
  final RegionScope scope;

  const FiscalExplorerScreen({super.key, required this.scope});

  @override
  State<FiscalExplorerScreen> createState() => _FiscalExplorerScreenState();
}

class _FiscalExplorerScreenState extends State<FiscalExplorerScreen> {
  String _mode = 'apbd';
  Map<String, dynamic>? _apbd;
  Map<String, dynamic>? _tkdd;
  Map<String, dynamic>? _macro;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant FiscalExplorerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scope.provCode != widget.scope.provCode ||
        oldWidget.scope.pemdaCode != widget.scope.pemdaCode) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await Future.wait([
        OpenSipilApi.getLiveApbd(widget.scope),
        OpenSipilApi.getLiveTkdd(widget.scope),
        OpenSipilApi.getApbnMacro(),
      ]);
      if (mounted) {
        setState(() {
          _apbd = r[0];
          _tkdd = r[1];
          _macro = r[2];
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  double _n(dynamic v) => (v as num?)?.toDouble() ?? 0;

  @override
  Widget build(BuildContext context) {
    final p = PaletteScope.of(context).palette;
    final s = _apbd?['summary'] as Map<String, dynamic>?;
    final rows = List<Map<String, dynamic>>.from((_apbd?['rows'] as List?) ?? []);
    final tkddRows = List<Map<String, dynamic>>.from((_tkdd?['rows'] as List?) ?? []);
    final hl = _tkdd?['highlights'] as Map<String, dynamic>?;
    final uu = _macro?['uuApbn2026'] as Map<String, dynamic>?;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 120),
      children: [
        // Header
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Uang Pajak Kita',
                      style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6)),
                  const SizedBox(height: 2),
                  Text(widget.scope.regionName,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.textMuted, fontSize: 12.5)),
                ],
              ),
            ),
            SpringTap(
              onTap: _load,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: p.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: p.border),
                ),
                child: Icon(CupertinoIcons.arrow_clockwise, size: 17, color: p.textPrimary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ObsidianSegmentedTabs<String>(
          selected: _mode,
          onChanged: (v) => setState(() => _mode = v),
          items: const [
            (value: 'apbd', label: 'APBD Daerah'),
            (value: 'apbn', label: 'APBN & Dana Desa'),
          ],
        ),
        const SizedBox(height: 18),

        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Center(child: CupertinoActivityIndicator()),
          )
        else if (_mode == 'apbd') ...[
          // Hero balance with sparkline
          SoftBentoCard(
            gradient: p.isDark
                ? null
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Colors.white, Color(0xFFF3F4FF)],
                  ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total Belanja APBD 2026',
                    style: TextStyle(color: p.textMuted, fontSize: 12.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                SplitBalanceDisplay(formattedIdr: OpenSipilApi.formatIdr(_n(s?['belanjaIdr']))),
                const SizedBox(height: 4),
                Text(
                  'Terserap ${OpenSipilApi.formatIdr(_n(s?['belanjaRealizedIdr']))} • ${_n(s?['belanjaPct']).toStringAsFixed(1)}%',
                  style: const TextStyle(color: AppPalette.mint, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                SmoothSparklineChart(
                  lineColor: AppPalette.sky,
                  points: [12, 26, 31, 44, 52, 63, _n(s?['belanjaPct'])],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Liquid vessel trio (Nixtio-style)
          SoftBentoCard(
            backgroundColor: const Color(0xFF12161D),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Seberapa Cepat Uangnya Dipakai?',
                    style: TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('Isi tabung = persentase realisasi live SIKD Kemenkeu',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 11.5)),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    LiquidVesselGauge(
                      label: 'Pegawai',
                      sublabel: OpenSipilApi.formatIdr(_n(s?['belanjaPegawaiIdr'])),
                      percentage: _n(s?['belanjaPegawaiPct']),
                      liquidColor: AppPalette.tangerine,
                    ),
                    LiquidVesselGauge(
                      label: 'Barang/Jasa',
                      sublabel: OpenSipilApi.formatIdr(_n(s?['belanjaBarangJasaIdr'])),
                      percentage: _n(s?['belanjaBarangJasaPct']),
                      liquidColor: const Color(0xFF8B5CF6),
                    ),
                    LiquidVesselGauge(
                      label: 'Modal Fisik',
                      sublabel: OpenSipilApi.formatIdr(_n(s?['belanjaModalIdr'])),
                      percentage: _n(s?['belanjaModalPct']),
                      liquidColor: const Color(0xFF22C55E),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          EmberCoachCard(
            title: 'Catatan AI Sipil',
            message:
                'Belanja Pegawai sudah ${_n(s?['belanjaPegawaiPct']).toStringAsFixed(0)}% terpakai, tapi Belanja Modal (jalan, sekolah, puskesmas) baru ${_n(s?['belanjaModalPct']).toStringAsFixed(0)}%. Ini yang perlu warga kawal.',
          ),
          const SizedBox(height: 18),

          Text('Rincian Akun',
              style: TextStyle(color: p.textPrimary, fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          ...rows.take(16).map((r) => _accountRow(p, r)),
        ] else ...[
          // APBN mode
          Row(
            children: [
              Expanded(
                child: SoftBentoCard(
                  padding: const EdgeInsets.all(16),
                  child: _stat(p, 'Pendapatan Negara', 'Rp ${uu?['pendapatanNegaraTrillion'] ?? 3153.6} T',
                      CupertinoIcons.arrow_down_left_circle_fill, AppPalette.mint),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SoftBentoCard(
                  padding: const EdgeInsets.all(16),
                  child: _stat(p, 'Belanja Negara', 'Rp ${uu?['belanjaNegaraTrillion'] ?? 3842.7} T',
                      CupertinoIcons.arrow_up_right_circle_fill, AppPalette.tangerine),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SoftBentoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Transfer ke Daerah (TKDD) • ${widget.scope.regionName}',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.textMuted, fontSize: 12.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                SplitBalanceDisplay(
                  formattedIdr: OpenSipilApi.formatIdr(
                      _n((hl?['totalTkdd'] as Map?)?['budgetIdr'] ?? uu?['tkddLivePaguIdr'])),
                ),
                const SizedBox(height: 14),
                _progressGoal(p, 'Dana Desa', hl?['danaDesa'], AppPalette.mint),
                _progressGoal(p, 'Dana BOS Sekolah', hl?['bosSekolah'], AppPalette.sky),
                _progressGoal(p, 'Dana BOK Puskesmas', hl?['bokKesehatan'], const Color(0xFF8B5CF6)),
                _progressGoal(p, 'Perlindungan Perempuan & Anak', hl?['perlindunganAnak'], const Color(0xFFFF6B8B)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('Semua Komponen Transfer',
              style: TextStyle(color: p.textPrimary, fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          ...tkddRows.where((r) => r['level'] != 'detail').take(14).map((r) => _accountRow(p, r)),
        ],
      ],
    );
  }

  Widget _stat(AppPalette p, String label, String value, IconData icon, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: accent, size: 26),
        const SizedBox(height: 10),
        Text(label, style: TextStyle(color: p.textMuted, fontSize: 11.5)),
        const SizedBox(height: 2),
        Text(value,
            style: TextStyle(color: p.textPrimary, fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
      ],
    );
  }

  Widget _progressGoal(AppPalette p, String label, dynamic item, Color accent) {
    final m = item as Map<String, dynamic>?;
    final pct = _n(m?['percentage']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
              Text(m == null ? '-' : OpenSipilApi.formatIdr(_n(m['budgetIdr'])),
                  style: TextStyle(color: p.textMuted, fontSize: 11.5, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: (pct / 100).clamp(0.02, 1.0),
              minHeight: 7,
              backgroundColor: p.subtleSurface,
              valueColor: AlwaysStoppedAnimation(accent),
            ),
          ),
          const SizedBox(height: 3),
          Text('${pct.toStringAsFixed(1)}% sudah cair',
              style: TextStyle(color: accent, fontSize: 10.5, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _accountRow(AppPalette p, Map<String, dynamic> r) {
    final pct = _n(r['percentage']);
    final isHeader = r['level'] == 'header';
    final color = pct >= 75 ? AppPalette.mint : (pct >= 50 ? AppPalette.tangerine : const Color(0xFFE5484D));
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isHeader ? (p.isDark ? const Color(0xFF232A35) : const Color(0xFFF3EEE7)) : p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(r['account'].toString(),
                style: TextStyle(
                    color: p.textPrimary,
                    fontSize: isHeader ? 13.2 : 12.5,
                    fontWeight: isHeader ? FontWeight.w800 : FontWeight.w600)),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(OpenSipilApi.formatIdr(_n(r['budgetIdr'])),
                  style: TextStyle(color: p.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text('${pct.toStringAsFixed(1)}%',
                    style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
