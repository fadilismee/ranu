import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'screens/create_report_sheet.dart';
import 'screens/fiscal_screen.dart';
import 'screens/home_and_detail_screen.dart';
import 'screens/safe_vault_screen.dart';
import 'services/api_service.dart';
import 'theme/liquid_glass.dart';

void main() => runApp(const OpenSipilMobileApp());

class OpenSipilMobileApp extends StatefulWidget {
  const OpenSipilMobileApp({super.key});

  @override
  State<OpenSipilMobileApp> createState() => _OpenSipilMobileAppState();
}

class _OpenSipilMobileAppState extends State<OpenSipilMobileApp> {
  bool _dark = false;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette(isDark: _dark);
    return MaterialApp(
      title: 'Open Sipil Mobile',
      debugShowCheckedModeBanner: false,
      theme: (_dark ? ThemeData.dark() : ThemeData.light()).copyWith(
        scaffoldBackgroundColor: palette.canvas,
        colorScheme: (_dark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
          primary: AppPalette.tangerine,
        ),
      ),
      builder: (context, child) => PaletteScope(
        palette: palette,
        onToggleTheme: () => setState(() => _dark = !_dark),
        child: child!,
      ),
      home: const OpenSipilShell(),
    );
  }
}

class OpenSipilShell extends StatefulWidget {
  const OpenSipilShell({super.key});

  @override
  State<OpenSipilShell> createState() => _OpenSipilShellState();
}

class _OpenSipilShellState extends State<OpenSipilShell> {
  int _tab = 0;
  RegionScope _scope = RegionScope.national;
  List<Map<String, dynamic>> _reports = [];
  Map<String, dynamic>? _apbd;
  Map<String, dynamic>? _ctx;
  final Set<String> _confirmed = {};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final r = await Future.wait([
        OpenSipilApi.getReports(_scope),
        OpenSipilApi.getLiveApbd(_scope),
        OpenSipilApi.getLiveContext(_scope),
      ]);
      if (mounted) {
        setState(() {
          _reports = r[0] as List<Map<String, dynamic>>;
          _apbd = r[1] as Map<String, dynamic>;
          _ctx = r[2] as Map<String, dynamic>;
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleConfirm(String id) async {
    final had = _confirmed.contains(id);
    setState(() => had ? _confirmed.remove(id) : _confirmed.add(id));
    await OpenSipilApi.confirmReport(id, had ? -1 : 1);
    _refresh();
  }

  void _openCreate() {
    final ps = PaletteScope.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PaletteScope(
        palette: ps.palette,
        onToggleTheme: ps.onToggleTheme,
        child: CreateReportSheet(
          currentScope: _scope,
          onCreated: () {
            setState(() => _tab = 0);
            _refresh();
          },
          onJumpToVault: () => setState(() => _tab = 2),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget page = switch (_tab) {
      1 => FiscalExplorerScreen(scope: _scope),
      2 => SafeVaultScreen(key: ValueKey(_scope.provCode), scope: _scope),
      _ => HomeFeedScreen(
          scope: _scope,
          onScopeChanged: (s) {
            setState(() => _scope = s);
            _refresh();
          },
          reports: _reports,
          liveApbd: _apbd,
          liveContext: _ctx,
          confirmedIds: _confirmed,
          onToggleConfirm: _toggleConfirm,
          onRefresh: _refresh,
          onOpenCreateSheet: _openCreate,
          onGoToFiscal: () => setState(() => _tab = 1),
          onGoToSafeVault: () => setState(() => _tab = 2),
        ),
    };

    return FluidMobileStage(
      bottomNav: _nav(),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        child: KeyedSubtree(key: ValueKey(_tab), child: page),
      ),
    );
  }

  /// Ember-style floating frosted pill nav with a raised glowing center action orb
  Widget _nav() {
    final p = PaletteScope.of(context).palette;
    return SizedBox(
      height: 76,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                height: 64,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: p.isDark
                      ? const Color(0xFF1A1F28).withValues(alpha: 0.86)
                      : Colors.white.withValues(alpha: 0.86),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: p.isDark ? Colors.white.withValues(alpha: 0.12) : Colors.white,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: p.isDark ? 0.5 : 0.10),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    _navItem(0, CupertinoIcons.house_fill, 'Beranda'),
                    _navItem(1, CupertinoIcons.chart_pie_fill, 'Anggaran'),
                    const SizedBox(width: 72),
                    _navItem(2, CupertinoIcons.shield_lefthalf_fill, 'Ruang Aman'),
                    _navItem(-1, CupertinoIcons.arrow_2_circlepath, 'Segarkan', onTap: _refresh),
                  ],
                ),
              ),
            ),
          ),
          // Raised glowing ember orb
          Positioned(
            bottom: 18,
            child: SpringTap(
              onTap: _openCreate,
              child: Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    center: Alignment(-0.3, -0.4),
                    colors: [Color(0xFFFF9A5A), Color(0xFFF26B27), Color(0xFFD9481A)],
                  ),
                  border: Border.all(color: p.canvas, width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: AppPalette.tangerine.withValues(alpha: 0.5),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(CupertinoIcons.camera_fill, color: Colors.white, size: 24),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label, {VoidCallback? onTap}) {
    final p = PaletteScope.of(context).palette;
    final active = _tab == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap ?? () => setState(() => _tab = index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: active ? AppPalette.tangerine.withValues(alpha: 0.14) : Colors.transparent,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Icon(icon, size: 19, color: active ? AppPalette.tangerine : p.textSoft),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: active ? p.textPrimary : p.textSoft,
                fontSize: 10,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
