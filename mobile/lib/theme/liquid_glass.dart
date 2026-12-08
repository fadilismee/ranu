import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Budgetly × Ember × Liquid Glass Adaptive Palette
/// Default: Warm Cream + Peach Atmospheric Glow + Crisp White Sheets + Deep Obsidian Anchors
/// Toggleable to: Deep Obsidian Teal-Ember Glass
class AppPalette {
  final bool isDark;

  const AppPalette({this.isDark = false});

  Color get canvas => isDark ? const Color(0xFF0D1115) : const Color(0xFFFAF7F2);
  Color get sheet => isDark ? const Color(0xFF161B22) : const Color(0xFFFFFFFF);
  Color get card => isDark ? const Color(0xFF191F27) : const Color(0xFFFFFFFF);
  Color get subtleSurface =>
      isDark ? const Color(0xFF212832) : const Color(0xFFF4EFE8);
  Color get border => isDark
      ? Colors.white.withValues(alpha: 0.09)
      : const Color(0xFF18181B).withValues(alpha: 0.06);

  Color get textPrimary => isDark ? const Color(0xFFF9FAFB) : const Color(0xFF141519);
  Color get textMuted => isDark ? const Color(0xFF94A3B8) : const Color(0xFF78756F);
  Color get textSoft => isDark ? const Color(0xFF64748B) : const Color(0xFFA39E96);

  // Signature Budgetly & Ember Accents
  static const Color tangerine = Color(0xFFF26B27);
  static const Color emberRed = Color(0xFFFF4422);
  static const Color peachWash = Color(0xFFF9CFAF);
  static const Color lavenderWash = Color(0xFFE7E9FD);
  static const Color mint = Color(0xFF1EA966);
  static const Color mintSoft = Color(0xFFE8F8EF);
  static const Color sky = Color(0xFF2563EB);
  static const Color skySoft = Color(0xFFEEF4FF);
  static const Color blushSoft = Color(0xFFFDF0ED);
  static const Color obsidian = Color(0xFF141519);
}

/// Inherited palette provider so any widget can adapt seamlessly
class PaletteScope extends InheritedWidget {
  final AppPalette palette;
  final VoidCallback onToggleTheme;

  const PaletteScope({
    super.key,
    required this.palette,
    required this.onToggleTheme,
    required super.child,
  });

  static PaletteScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PaletteScope>()!;

  @override
  bool updateShouldNotify(covariant PaletteScope oldWidget) =>
      oldWidget.palette.isDark != palette.isDark;
}

/// Fluid Atmospheric Stage inspired by Budgetly's warm peach-apricot top wash
/// & floating frosted pill navigation bar with Ember's glowing center orb.
class FluidMobileStage extends StatelessWidget {
  final Widget child;
  final Widget? bottomNav;

  const FluidMobileStage({
    super.key,
    required this.child,
    this.bottomNav,
  });

  @override
  Widget build(BuildContext context) {
    final p = PaletteScope.of(context).palette;

    return Scaffold(
      backgroundColor: p.isDark ? const Color(0xFF07090C) : const Color(0xFFEDE8E0),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 520;

          final phoneBody = Container(
            decoration: BoxDecoration(
              color: p.canvas,
              borderRadius: isWide ? BorderRadius.circular(46) : BorderRadius.zero,
              border: isWide
                  ? Border.all(
                      color: p.isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : Colors.white.withValues(alpha: 0.9),
                      width: isWide ? 6 : 0,
                    )
                  : null,
              boxShadow: isWide
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: p.isDark ? 0.65 : 0.14),
                        blurRadius: 50,
                        offset: const Offset(0, 24),
                      ),
                    ]
                  : null,
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                // Budgetly Signature Top Warm Peach-Apricot Atmospheric Glow
                Positioned(
                  top: -110,
                  left: -60,
                  right: -60,
                  child: IgnorePointer(
                    child: Container(
                      height: 330,
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(-0.2, -0.5),
                          radius: 1.05,
                          colors: p.isDark
                              ? [
                                  AppPalette.tangerine.withValues(alpha: 0.24),
                                  const Color(0xFF1CE8D0).withValues(alpha: 0.08),
                                  Colors.transparent,
                                ]
                              : [
                                  const Color(0xFFF9C8A0).withValues(alpha: 0.72),
                                  const Color(0xFFFDE3CC).withValues(alpha: 0.42),
                                  p.canvas.withValues(alpha: 0.0),
                                ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Soft Lavender Secondary Mesh Orb (Ember style)
                Positioned(
                  top: 70,
                  right: -80,
                  child: IgnorePointer(
                    child: Container(
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: p.isDark
                              ? [
                                  const Color(0xFF6366F1).withValues(alpha: 0.16),
                                  Colors.transparent,
                                ]
                              : [
                                  const Color(0xFFDCE1FF).withValues(alpha: 0.55),
                                  Colors.transparent,
                                ],
                        ),
                      ),
                    ),
                  ),
                ),

                SafeArea(
                  bottom: false,
                  child: child,
                ),

                if (bottomNav != null)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: isWide ? 16 : MediaQuery.of(context).padding.bottom + 12,
                    child: bottomNav!,
                  ),
              ],
            ),
          );

          if (!isWide) return phoneBody;

          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 432, maxHeight: 920),
                child: phoneBody,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Budgetly Split-Weight Expressive Display Number ("Rp 1.288" bold + ",52 T" soft muted)
class SplitBalanceDisplay extends StatelessWidget {
  final String formattedIdr;
  final double fontSize;
  final Color? color;

  const SplitBalanceDisplay({
    super.key,
    required this.formattedIdr,
    this.fontSize = 33,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = PaletteScope.of(context).palette;
    final mainColor = color ?? p.textPrimary;

    // Example input: "Rp 1288,52 T" or "Rp 296,57 M"
    final commaIdx = formattedIdr.indexOf(',');
    String major = formattedIdr;
    String minor = '';
    if (commaIdx != -1) {
      major = formattedIdr.substring(0, commaIdx);
      minor = formattedIdr.substring(commaIdx);
    }

    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: major,
            style: TextStyle(
              color: mainColor,
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.1,
              height: 1.1,
            ),
          ),
          if (minor.isNotEmpty)
            TextSpan(
              text: minor,
              style: TextStyle(
                color: mainColor.withValues(alpha: 0.45),
                fontSize: fontSize * 0.72,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.5,
              ),
            ),
        ],
      ),
    );
  }
}

/// Soft Tactile Bento Card (with optional mesh gradient & spring tap)
class SoftBentoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Gradient? gradient;
  final Color? backgroundColor;
  final VoidCallback? onTap;
  final Border? border;

  const SoftBentoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 26,
    this.gradient,
    this.backgroundColor,
    this.onTap,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final p = PaletteScope.of(context).palette;
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? (backgroundColor ?? p.card) : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: border ?? Border.all(color: p.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isDark ? 0.30 : 0.045),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );

    if (onTap == null) return card;
    return SpringTap(onTap: onTap!, child: card);
  }
}

/// Ember Signature Dark Glowing AI Coach Insight Banner (#131316 + Glowing Tangerine Mesh Flare)
class EmberCoachCard extends StatelessWidget {
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onTap;

  const EmberCoachCard({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF141316),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppPalette.tangerine.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Ember bottom-right glowing radial flame flare
          Positioned(
            right: -45,
            bottom: -55,
            child: Container(
              width: 175,
              height: 175,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFFF5A1F).withValues(alpha: 0.52),
                    const Color(0xFFF27D33).withValues(alpha: 0.16),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Glowing Red-Orange Sparkle Rounded Square Badge
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFF6B2C), Color(0xFFE12D1B)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF4D1F).withValues(alpha: 0.45),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    CupertinoIcons.sparkles,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: Color(0xFFFFB088),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                          ),
                          if (actionLabel != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                actionLabel!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        message,
                        style: const TextStyle(
                          color: Color(0xFFF3F4F6),
                          fontSize: 12.5,
                          height: 1.42,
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
    );

    if (onTap == null) return card;
    return SpringTap(onTap: onTap!, child: card);
  }
}

/// Budgetly Signature Vibrant Circular Category Icon with Overlapping Mini Sub-Badge
class CategoryOrbBadge extends StatelessWidget {
  final String category;
  final bool verified;

  const CategoryOrbBadge({
    super.key,
    required this.category,
    this.verified = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = PaletteScope.of(context).palette;

    Color bg;
    IconData icon;
    switch (category) {
      case 'Proyek & APBD':
        bg = const Color(0xFF6366F1);
        icon = CupertinoIcons.chart_bar_alt_fill;
        break;
      case 'Pungli & Layanan':
        bg = const Color(0xFFE5484D);
        icon = CupertinoIcons.exclamationmark_shield_fill;
        break;
      case 'Lingkungan':
        bg = const Color(0xFF1EA966);
        icon = CupertinoIcons.leaf_arrow_circlepath;
        break;
      default:
        bg = const Color(0xFFF26B27);
        icon = CupertinoIcons.hammer_fill;
    }

    return SizedBox(
      width: 46,
      height: 46,
      child: Stack(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: bg.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: bg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.white, size: 16),
              ),
            ),
          ),
          if (verified)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 17,
                height: 17,
                decoration: BoxDecoration(
                  color: AppPalette.mint,
                  shape: BoxShape.circle,
                  border: Border.all(color: p.card, width: 2),
                ),
                child: const Icon(
                  CupertinoIcons.checkmark,
                  size: 9,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Nixtio Dribbble-inspired 3D Liquid Vessel / Cylinder Level Meter with Floating Pill Tag
class LiquidVesselGauge extends StatelessWidget {
  final String label;
  final String sublabel;
  final double percentage;
  final Color liquidColor;

  const LiquidVesselGauge({
    super.key,
    required this.label,
    required this.sublabel,
    required this.percentage,
    required this.liquidColor,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = percentage.clamp(4.0, 100.0);

    return Column(
      children: [
        Container(
          width: 72,
          height: 102,
          decoration: BoxDecoration(
            color: const Color(0xFF14181F),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: liquidColor.withValues(alpha: 0.22),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              // Liquid Fill with 3D cylindrical sheen
              AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                width: double.infinity,
                height: 102 * (clamped / 100),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      liquidColor.withValues(alpha: 0.95),
                      liquidColor.withValues(alpha: 0.55),
                    ],
                  ),
                ),
              ),
              // Vertical glass reflection highlight
              Positioned(
                left: 8,
                top: 8,
                bottom: 8,
                child: Container(
                  width: 5,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
              ),
              // Floating crisp white percentage pill right inside the cylinder
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.28),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Text(
                    '${percentage.toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: Color(0xFF111317),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 7),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: PaletteScope.of(context).palette.textPrimary,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          sublabel,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: PaletteScope.of(context).palette.textMuted,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

/// Smooth Curved Area Sparkline Chart (Budgetly & Ember Statistics curve)
class SmoothSparklineChart extends StatelessWidget {
  final List<double> points;
  final Color lineColor;
  final double height;

  const SmoothSparklineChart({
    super.key,
    required this.points,
    this.lineColor = AppPalette.tangerine,
    this.height = 68,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _SmoothAreaPainter(points: points, color: lineColor),
      ),
    );
  }
}

class _SmoothAreaPainter extends CustomPainter {
  final List<double> points;
  final Color color;

  _SmoothAreaPainter({required this.points, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final minVal = points.reduce(math.min);
    final maxVal = points.reduce(math.max);
    final range = (maxVal - minVal).abs() < 0.001 ? 1.0 : (maxVal - minVal);

    final coords = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final norm = (points[i] - minVal) / range;
      final y = size.height - 8 - (norm * (size.height - 18));
      coords.add(Offset(x, y));
    }

    final path = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (var i = 0; i < coords.length - 1; i++) {
      final p0 = coords[i];
      final p1 = coords[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.30),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, strokePaint);

    // Glowing end indicator dot
    final last = coords.last;
    canvas.drawCircle(last, 6, Paint()..color = color.withValues(alpha: 0.25));
    canvas.drawCircle(last, 3.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SmoothAreaPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.points != points;
}

/// Budgetly / Ember Segmented Capsule Switch (White/Soft Capsule with Solid Obsidian Active Pill!)
class ObsidianSegmentedTabs<T> extends StatelessWidget {
  final List<({T value, String label})> items;
  final T selected;
  final ValueChanged<T> onChanged;

  const ObsidianSegmentedTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = PaletteScope.of(context).palette;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.isDark ? const Color(0xFF191E26) : const Color(0xFFF0ECE5),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: items.map((item) {
          final active = item.value == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(item.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 210),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
                decoration: BoxDecoration(
                  color: active
                      ? (p.isDark ? AppPalette.tangerine : AppPalette.obsidian)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: active ? Colors.white : p.textMuted,
                    fontSize: 12.2,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

enum PillTone { obsidian, tangerine, mint, soft, crimson }

/// Tactile Stadium Pill CTA (Budgetly Obsidian / Tangerine / Soft Cream)
class StadiumPillButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final PillTone tone;
  final bool compact;
  final bool expand;

  const StadiumPillButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.tone = PillTone.obsidian,
    this.compact = false,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = PaletteScope.of(context).palette;

    Color bg;
    Color fg = Colors.white;
    switch (tone) {
      case PillTone.tangerine:
        bg = AppPalette.tangerine;
        break;
      case PillTone.mint:
        bg = AppPalette.mint;
        break;
      case PillTone.crimson:
        bg = const Color(0xFFE5484D);
        break;
      case PillTone.soft:
        bg = p.subtleSurface;
        fg = p.textPrimary;
        break;
      case PillTone.obsidian:
        bg = p.isDark ? Colors.white : AppPalette.obsidian;
        fg = p.isDark ? AppPalette.obsidian : Colors.white;
        break;
    }

    final pill = Container(
      width: expand ? double.infinity : null,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 14 : 20,
        vertical: compact ? 8 : 13,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        boxShadow: tone == PillTone.soft
            ? null
            : [
                BoxShadow(
                  color: bg.withValues(alpha: 0.25),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 14.5 : 16.5, color: fg),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: compact ? 12 : 13.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return Opacity(opacity: 0.45, child: pill);
    return SpringTap(onTap: onTap!, child: pill);
  }
}

/// Frosted Translucent Glass Pill Badge
class FrostedGlassChip extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;

  const FrostedGlassChip({super.key, required this.child, this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = PaletteScope.of(context).palette;
    final box = ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: p.isDark
                ? Colors.white.withValues(alpha: 0.10)
                : Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: p.isDark
                  ? Colors.white.withValues(alpha: 0.16)
                  : Colors.white.withValues(alpha: 0.9),
            ),
          ),
          child: child,
        ),
      ),
    );
    if (onTap == null) return box;
    return SpringTap(onTap: onTap!, child: box);
  }
}

class SpringTap extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const SpringTap({super.key, required this.child, required this.onTap});

  @override
  State<SpringTap> createState() => _SpringTapState();
}

class _SpringTapState extends State<SpringTap> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
