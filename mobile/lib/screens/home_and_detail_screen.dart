import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/liquid_glass.dart';

class HomeFeedScreen extends StatefulWidget {
  final RegionScope scope;
  final ValueChanged<RegionScope> onScopeChanged;
  final List<Map<String, dynamic>> reports;
  final Map<String, dynamic>? liveApbd;
  final Map<String, dynamic>? liveContext;
  final Set<String> confirmedIds;
  final ValueChanged<String> onToggleConfirm;
  final VoidCallback onRefresh;
  final VoidCallback onOpenCreateSheet;
  final VoidCallback onGoToFiscal;
  final VoidCallback onGoToSafeVault;

  const HomeFeedScreen({
    super.key,
    required this.scope,
    required this.onScopeChanged,
    required this.reports,
    required this.liveApbd,
    required this.liveContext,
    required this.confirmedIds,
    required this.onToggleConfirm,
    required this.onRefresh,
    required this.onOpenCreateSheet,
    required this.onGoToFiscal,
    required this.onGoToSafeVault,
  });

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  String _selectedCategory = 'Semua';

  static const _categories = [
    'Semua',
    'Infrastruktur',
    'Proyek & APBD',
    'Pungli & Layanan',
    'Lingkungan',
  ];

  void _openRegionPicker() {
    final pScope = PaletteScope.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PaletteScope(
        palette: pScope.palette,
        onToggleTheme: pScope.onToggleTheme,
        child: _RegionDirectorySheet(
          currentScope: widget.scope,
          onSelected: (next) {
            widget.onScopeChanged(next);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  void _openReportDetail(Map<String, dynamic> report) {
    final pScope = PaletteScope.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PaletteScope(
        palette: pScope.palette,
        onToggleTheme: pScope.onToggleTheme,
        child: _ReportDetailSheet(
          report: report,
          isConfirmed: widget.confirmedIds.contains(report['id']),
          onToggleConfirm: () => widget.onToggleConfirm(report['id'].toString()),
          onCommentAdded: widget.onRefresh,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ps = PaletteScope.of(context);
    final p = ps.palette;

    final summary = widget.liveApbd?['summary'] as Map<String, dynamic>?;
    final belanjaIdr = (summary?['belanjaIdr'] as num?) ?? 0;
    final belanjaPct = ((summary?['belanjaPct'] as num?) ?? 0).toDouble();
    final pajakIdr = (summary?['pajakDaerahIdr'] as num?) ?? 0;
    final pegawaiIdr = (summary?['belanjaPegawaiIdr'] as num?) ?? 0;
    final pegawaiPct = ((summary?['belanjaPegawaiPct'] as num?) ?? 0).toDouble();
    final modalIdr = (summary?['belanjaModalIdr'] as num?) ?? 0;
    final modalPct = ((summary?['belanjaModalPct'] as num?) ?? 0).toDouble();

    final weather = widget.liveContext?['regionalWeather'] as Map<String, dynamic>?;
    final quake = widget.liveContext?['bmkgLatestQuake'] as Map<String, dynamic>?;

    final filtered = widget.reports.where((r) {
      if (_selectedCategory == 'Semua') return true;
      return r['category'] == _selectedCategory;
    }).toList();

    return RefreshIndicator(
      onRefresh: () async => widget.onRefresh(),
      color: AppPalette.tangerine,
      child: ListView(
        padding: const EdgeInsets.only(top: 12, bottom: 120),
        children: [
          // 1. Airy Personalized Header (Budgetly top bar style)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                // Mascot / Brand Warm Gradient Avatar
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFF8C42), Color(0xFFF25C19)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppPalette.tangerine.withValues(alpha: 0.30),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    CupertinoIcons.shield_lefthalf_fill,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Open Sipil',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppPalette.mint,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'App Terverifikasi • Bebas Bot',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.textMuted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                FrostedGlassChip(
                  onTap: _openRegionPicker,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        CupertinoIcons.location_solid,
                        size: 13,
                        color: AppPalette.tangerine,
                      ),
                      const SizedBox(width: 5),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 105),
                        child: Text(
                          widget.scope.provCode == '--'
                              ? '38 Provinsi'
                              : widget.scope.regionName.replaceAll('Provinsi ', ''),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(CupertinoIcons.chevron_down, size: 11, color: p.textMuted),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SpringTap(
                  onTap: ps.onToggleTheme,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: p.isDark
                          ? Colors.white.withValues(alpha: 0.1)
                          : Colors.white.withValues(alpha: 0.8),
                      shape: BoxShape.circle,
                      border: Border.all(color: p.border),
                    ),
                    child: Icon(
                      p.isDark ? CupertinoIcons.sun_max_fill : CupertinoIcons.moon_stars_fill,
                      size: 16,
                      color: p.isDark ? const Color(0xFFFBBF24) : AppPalette.obsidian,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 2. Ember + Budgetly Expressive Mesh Hero Balance Card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: SoftBentoCard(
              onTap: widget.onGoToFiscal,
              gradient: p.isDark
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1D2330), Color(0xFF161A23)],
                    )
                  : const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFFFFFF),
                        Color(0xFFF4F5FF),
                        Color(0xFFFFF4EA),
                      ],
                    ),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'APBD Aktif • ${widget.scope.regionName}',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.textMuted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppPalette.mint.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '+${belanjaPct.toStringAsFixed(1)}% Realisasi',
                          style: const TextStyle(
                            color: AppPalette.mint,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SplitBalanceDisplay(
                    formattedIdr: belanjaIdr > 0
                        ? OpenSipilApi.formatIdr(belanjaIdr)
                        : 'Rp 1288,52 T',
                    fontSize: 33,
                  ),
                  const SizedBox(height: 12),
                  SmoothSparklineChart(
                    points: [
                      24,
                      38,
                      35,
                      51,
                      modalPct > 0 ? modalPct : 48,
                      belanjaPct > 0 ? belanjaPct : 70,
                      pegawaiPct > 0 ? pegawaiPct : 81,
                    ],
                    height: 56,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _miniTag(
                        p,
                        'Pajak Warga: ${pajakIdr > 0 ? OpenSipilApi.formatIdr(pajakIdr) : "..."}',
                      ),
                      const SizedBox(width: 8),
                      const Spacer(),
                      Text(
                        'Lihat Rincian →',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 3. Budgetly Horizontal Peeking Card Carousel (+ Dashed "Pilih Daerah" Slot!)
          SizedBox(
            height: 132,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [
                _peekingPocketCard(
                  p: p,
                  accent: const Color(0xFF2563EB),
                  icon: CupertinoIcons.building_2_fill,
                  label: 'Belanja Modal Fisik',
                  amount: modalIdr > 0 ? OpenSipilApi.formatIdr(modalIdr) : 'Rp 168,04 T',
                  badge: 'Baru ${modalPct.toStringAsFixed(1)}% cair',
                  progress: modalPct / 100,
                  onTap: widget.onGoToFiscal,
                ),
                const SizedBox(width: 12),
                _peekingPocketCard(
                  p: p,
                  accent: AppPalette.tangerine,
                  icon: CupertinoIcons.person_2_fill,
                  label: 'Belanja Pegawai',
                  amount: pegawaiIdr > 0 ? OpenSipilApi.formatIdr(pegawaiIdr) : 'Rp 503,08 T',
                  badge: '${pegawaiPct.toStringAsFixed(1)}% terserap',
                  progress: pegawaiPct / 100,
                  onTap: widget.onGoToFiscal,
                ),
                const SizedBox(width: 12),
                _peekingPocketCard(
                  p: p,
                  accent: AppPalette.mint,
                  icon: CupertinoIcons.cloud_sun_rain_fill,
                  label: 'Radar Cuaca & BMKG',
                  amount: weather != null ? '${weather['temperatureC']}°C Live' : '28°C Live',
                  badge: quake != null
                      ? 'Gempa M${quake['magnitude']}'
                      : 'Hujan ${weather?['precipitationMm'] ?? 0}mm',
                  progress: 0.72,
                  onTap: widget.onRefresh,
                ),
                const SizedBox(width: 12),
                // Budgetly Signature Dashed "+ Ganti Kota/Kab" Card
                SpringTap(
                  onTap: _openRegionPicker,
                  child: Container(
                    width: 128,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.subtleSurface.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: p.textSoft.withValues(alpha: 0.45),
                        width: 1.4,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: p.card,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(CupertinoIcons.add, color: p.textPrimary, size: 18),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Pilih Kota /\nKabupaten',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 4. Budgetly Signature Deep Obsidian Pill Quick-Action Bar (#141519)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: AppPalette.obsidian,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 18,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _obsidianActionItem(
                    icon: CupertinoIcons.camera_fill,
                    label: 'Lapor',
                    accent: AppPalette.tangerine,
                    onTap: widget.onOpenCreateSheet,
                  ),
                  _obsidianDivider(),
                  _obsidianActionItem(
                    icon: CupertinoIcons.heart_fill,
                    label: 'Ruang Anak',
                    accent: const Color(0xFFFF6B8B),
                    onTap: widget.onGoToSafeVault,
                  ),
                  _obsidianDivider(),
                  _obsidianActionItem(
                    icon: CupertinoIcons.lock_fill,
                    label: 'Whistleblower',
                    accent: const Color(0xFF34D399),
                    onTap: widget.onGoToSafeVault,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 5. Ember Dark Glowing AI Insight Banner
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: EmberCoachCard(
              title: 'AI Sipil Insight • SIKD Kemenkeu',
              actionLabel: 'Audit →',
              onTap: widget.onGoToFiscal,
              message:
                  'Serapan Belanja Pegawai sudah ${pegawaiPct.toStringAsFixed(0)}%, sedangkan Belanja Modal jalan & sekolah baru ${modalPct.toStringAsFixed(0)}%. Kawal proyek fisik di sekitarmu!',
            ),
          ),
          const SizedBox(height: 18),

          // 6. Interlocking Rounded Top Sheet ("Suara Warga Terkini")
          Container(
            decoration: BoxDecoration(
              color: p.sheet,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: p.isDark ? 0.35 : 0.04),
                  blurRadius: 24,
                  offset: const Offset(0, -6),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Suara Warga Daerah',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: p.subtleSurface,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${filtered.length} Laporan',
                        style: TextStyle(
                          color: p.textMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Smooth Pill Filter Strip
                SizedBox(
                  height: 35,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 7),
                    itemBuilder: (context, idx) {
                      final cat = _categories[idx];
                      final active = cat == _selectedCategory;
                      return StadiumPillButton(
                        label: cat,
                        compact: true,
                        tone: active ? PillTone.obsidian : PillTone.soft,
                        onTap: () => setState(() => _selectedCategory = cat),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),

                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(CupertinoIcons.tray, size: 36, color: p.textSoft),
                          const SizedBox(height: 10),
                          Text(
                            'Belum ada laporan di kategori/wilayah ini',
                            style: TextStyle(
                              color: p.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          StadiumPillButton(
                            label: 'Kirim Laporan Kamera Pertama',
                            icon: CupertinoIcons.camera_fill,
                            tone: PillTone.tangerine,
                            onTap: widget.onOpenCreateSheet,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...filtered.map((report) {
                    final id = report['id'].toString();
                    final confirmed = widget.confirmedIds.contains(id);
                    final comments = (report['comments'] as List?) ?? [];
                    final hasHakJawab = report['officialResponse'] != null;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: SpringTap(
                        onTap: () => _openReportDetail(report),
                        child: Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: p.isDark
                                ? const Color(0xFF1D2430)
                                : const Color(0xFFFCFBF9),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: p.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Top Row: Budgetly Circular Category Avatar + Location + Status Pill
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  CategoryOrbBadge(
                                    category: report['category'].toString(),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${report['kecamatan']}, ${report['regionName']}',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: p.textPrimary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          '${report['category']} • ${report['timeAgo']}',
                                          style: TextStyle(
                                            color: p.textMuted,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: hasHakJawab
                                          ? (p.isDark
                                              ? AppPalette.sky.withValues(alpha: 0.2)
                                              : AppPalette.skySoft)
                                          : (p.isDark
                                              ? AppPalette.mint.withValues(alpha: 0.2)
                                              : AppPalette.mintSoft),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      hasHakJawab ? 'Dijawab Dinas' : 'Valid AI',
                                      style: TextStyle(
                                        color: hasHakJawab ? AppPalette.sky : AppPalette.mint,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 11),
                              Text(
                                report['title'].toString(),
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  height: 1.32,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                report['chronology'].toString(),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.textMuted,
                                  fontSize: 12.5,
                                  height: 1.42,
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Soft Pastel Budget & Action Row
                              Row(
                                children: [
                                  if (report['linkedApbdAccount'] != null)
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p.isDark
                                              ? AppPalette.tangerine.withValues(alpha: 0.14)
                                              : const Color(0xFFFFF3E9),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          'Pos: ${report['linkedApbdAccount']}',
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppPalette.tangerine,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    )
                                  else
                                    const Spacer(),
                                  const SizedBox(width: 8),
                                  StadiumPillButton(
                                    label: '✋ ${report['confirmCount']}',
                                    compact: true,
                                    tone: confirmed ? PillTone.tangerine : PillTone.soft,
                                    onTap: () => widget.onToggleConfirm(id),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.subtleSurface,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '💬 ${comments.length}',
                                      style: TextStyle(
                                        color: p.textPrimary,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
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
        ],
      ),
    );
  }

  Widget _miniTag(AppPalette p, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: p.isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.border),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: p.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _peekingPocketCard({
    required AppPalette p,
    required Color accent,
    required IconData icon,
    required String label,
    required String amount,
    required String badge,
    required double progress,
    required VoidCallback onTap,
  }) {
    return SpringTap(
      onTap: onTap,
      child: Container(
        width: 162,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: p.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: p.isDark ? 0.25 : 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 15, color: accent),
                ),
                Text(
                  badge,
                  style: TextStyle(
                    color: accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  amount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.05, 1.0),
                    minHeight: 5,
                    backgroundColor: p.subtleSurface,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _obsidianActionItem({
    required IconData icon,
    required String label,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: SpringTap(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: accent),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _obsidianDivider() {
    return Container(
      width: 1,
      height: 18,
      color: Colors.white.withValues(alpha: 0.14),
    );
  }
}

class _RegionDirectorySheet extends StatefulWidget {
  final RegionScope currentScope;
  final ValueChanged<RegionScope> onSelected;

  const _RegionDirectorySheet({
    required this.currentScope,
    required this.onSelected,
  });

  @override
  State<_RegionDirectorySheet> createState() => _RegionDirectorySheetState();
}

class _RegionDirectorySheetState extends State<_RegionDirectorySheet> {
  List<Map<String, dynamic>> _provinces = [];
  List<Map<String, dynamic>> _pemda = [];
  String? _selectedProvCode;
  String _selectedProvName = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProvinces();
  }

  Future<void> _loadProvinces() async {
    try {
      final list = await OpenSipilApi.getProvinces();
      if (mounted) {
        setState(() {
          _provinces = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickProv(Map<String, dynamic> prov) async {
    setState(() {
      _selectedProvCode = prov['code'].toString();
      _selectedProvName = prov['name'].toString();
      _loading = true;
    });
    try {
      final list = await OpenSipilApi.getPemda(_selectedProvCode!);
      if (mounted) {
        setState(() {
          _pemda = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = PaletteScope.of(context).palette;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 432,
          maxHeight: MediaQuery.of(context).size.height * 0.80,
        ),
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: p.sheet,
            borderRadius: BorderRadius.circular(32),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      _selectedProvCode == null
                          ? 'Pilih Wilayah (38 Provinsi)'
                          : _selectedProvName,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (_selectedProvCode != null)
                    GestureDetector(
                      onTap: () => setState(() => _selectedProvCode = null),
                      child: const Text(
                        '← Provinsi',
                        style: TextStyle(
                          color: AppPalette.tangerine,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              StadiumPillButton(
                label: 'Seluruh Indonesia (Agregat Nasional)',
                icon: CupertinoIcons.globe,
                tone: PillTone.soft,
                expand: true,
                compact: true,
                onTap: () => widget.onSelected(RegionScope.national),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _loading
                    ? const Center(child: CupertinoActivityIndicator())
                    : ListView.builder(
                        itemCount: _selectedProvCode == null
                            ? _provinces.length
                            : _pemda.length,
                        itemBuilder: (context, idx) {
                          if (_selectedProvCode == null) {
                            final prov = _provinces[idx];
                            return ListTile(
                              dense: true,
                              title: Text(
                                prov['name'].toString(),
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              trailing: Icon(
                                CupertinoIcons.chevron_right,
                                size: 15,
                                color: p.textMuted,
                              ),
                              onTap: () => _pickProv(prov),
                            );
                          } else {
                            final pm = _pemda[idx];
                            final code = pm['code'].toString();
                            final name = code == '--'
                                ? 'Semua Pemda di $_selectedProvName'
                                : pm['name'].toString();
                            return ListTile(
                              dense: true,
                              title: Text(
                                name,
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              trailing: const Icon(
                                CupertinoIcons.checkmark_circle_fill,
                                size: 17,
                                color: AppPalette.mint,
                              ),
                              onTap: () => widget.onSelected(
                                RegionScope(
                                  provCode: _selectedProvCode!,
                                  pemdaCode: code,
                                  provinceName: _selectedProvName,
                                  regionName: name,
                                ),
                              ),
                            );
                          }
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportDetailSheet extends StatefulWidget {
  final Map<String, dynamic> report;
  final bool isConfirmed;
  final VoidCallback onToggleConfirm;
  final VoidCallback onCommentAdded;

  const _ReportDetailSheet({
    required this.report,
    required this.isConfirmed,
    required this.onToggleConfirm,
    required this.onCommentAdded,
  });

  @override
  State<_ReportDetailSheet> createState() => _ReportDetailSheetState();
}

class _ReportDetailSheetState extends State<_ReportDetailSheet> {
  final _commentCtrl = TextEditingController();
  String _commentType = 'Tambahan Bukti';
  bool _sending = false;

  Future<void> _sendComment() async {
    final txt = _commentCtrl.text.trim();
    if (txt.isEmpty) return;
    setState(() => _sending = true);
    await OpenSipilApi.addComment(
      widget.report['id'].toString(),
      type: _commentType,
      text: txt,
    );
    _commentCtrl.clear();
    widget.onCommentAdded();
    if (mounted) {
      setState(() => _sending = false);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = PaletteScope.of(context).palette;
    final r = widget.report;
    final ev = (r['evidenceVisual'] as Map<String, dynamic>?) ?? {};
    final official = r['officialResponse'] as Map<String, dynamic>?;
    final comments = List<Map<String, dynamic>>.from((r['comments'] as List?) ?? []);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 432,
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Container(
          margin: EdgeInsets.fromLTRB(
            12,
            20,
            12,
            MediaQuery.of(context).viewInsets.bottom + 12,
          ),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: p.sheet,
            borderRadius: BorderRadius.circular(34),
          ),
          child: ListView(
            shrinkWrap: true,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(
                      color: p.subtleSurface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '#${r['id']} • ${r['status']}',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Icon(CupertinoIcons.xmark_circle_fill, color: p.textSoft, size: 26),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                r['title'].toString(),
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 18.5,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '📍 ${r['locationLabel']} • ${r['authorDisplay']}',
                style: TextStyle(color: p.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 14),

              // Obsidian Contrast Camera Evidence Banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppPalette.obsidian,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          CupertinoIcons.checkmark_shield_fill,
                          color: Color(0xFF34D399),
                          size: 15,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            ev['tag']?.toString() ?? 'EXIF GPS Dihapus',
                            style: const TextStyle(
                              color: Color(0xFF6EE7B7),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ev['caption']?.toString() ?? '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: p.subtleSurface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  r['chronology'].toString(),
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 13.5,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              if (official != null) ...[
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: p.isDark
                        ? AppPalette.sky.withValues(alpha: 0.16)
                        : AppPalette.skySoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '✓ Hak Jawab Resmi: ${official['agencyName']} (${official['verifiedDomain']})',
                        style: const TextStyle(
                          color: AppPalette.sky,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        official['statement'].toString(),
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 12.5,
                          height: 1.42,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              StadiumPillButton(
                label:
                    '${widget.isConfirmed ? "Terverifikasi oleh Anda" : "✋ Saya Juga Mengalami"} (${r['confirmCount']})',
                tone: widget.isConfirmed ? PillTone.mint : PillTone.obsidian,
                expand: true,
                onTap: () {
                  widget.onToggleConfirm();
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 18),

              Text(
                'Kontribusi Bukti Warga (${comments.length})',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              ...comments.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.subtleSurface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${c['author']} • ${c['type']} (${c['timeAgo']})',
                          style: const TextStyle(
                            color: AppPalette.tangerine,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          c['text'].toString(),
                          style: TextStyle(color: p.textPrimary, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ObsidianSegmentedTabs<String>(
                selected: _commentType,
                onChanged: (v) => setState(() => _commentType = v),
                items: const [
                  (value: 'Tambahan Bukti', label: 'Bukti'),
                  (value: 'Konteks APBD', label: 'APBD'),
                  (value: 'Kritik Sipil', label: 'Kritik'),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentCtrl,
                      style: TextStyle(color: p.textPrimary, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Tambahkan fakta lapangan...',
                        hintStyle: TextStyle(color: p.textSoft, fontSize: 13),
                        filled: true,
                        fillColor: p.subtleSurface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StadiumPillButton(
                    label: _sending ? '...' : 'Kirim',
                    tone: PillTone.tangerine,
                    compact: true,
                    onTap: _sending ? null : _sendComment,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
