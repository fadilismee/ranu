import 'dart:math' as math;
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

/// RANU Brand Design Tokens (Belajar · Berteman · Aman Bersama)
class SLColors {
  static const Color canvas = Color(0xFFFAF8FF);
  static const Color white = Color(0xFFFFFFFF);
  static const Color navy = Color(0xFF1E164B);       // Deep Ranu Indigo
  static const Color skyBlue = Color(0xFF8A6BFF);    // Ranu Aksen Soft Violet
  static const Color skyBlueDeep = Color(0xFF5B3BFF); // Ranu Utama Electric Violet
  static const Color primary = Color(0xFF5B3BFF);     // Ranu Utama Electric Violet
  static const Color iceBlue = Color(0xFFEDE6FF);    // Ranu Pendukung Soft Lavender
  static const Color lime = Color(0xFFC8FF4D);       // Ranu Pertumbuhan Lime
  static const Color lavender = Color(0xFFEDE6FF);
  static const Color blush = Color(0xFFFCE7F3);
  static const Color cream = Color(0xFFFFF7E8);      // Ranu Latar Ramah Cream
  static const Color mint = Color(0xFF16A34A);
  static const Color mintSoft = Color(0xFFE8FCEB);
  static const Color flame = Color(0xFFF97316);
  static const Color danger = Color(0xFFE11D48);
  static const Color textMuted = Color(0xFF645E82);
  static const Color slate = Color(0xFF645E82);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE6DFF7);
}

/// Official RANU Logo Mark (8x8 Grid R + Sweeping Arch + 4-Point Sparkle + Lime Leg)
class RanuLogoMark extends StatelessWidget {
  final double size;
  const RanuLogoMark({super.key, this.size = 34});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.08),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.26),
        border: Border.all(color: const Color(0xFFEDE6FF)),
        boxShadow: [
          BoxShadow(
            color: SLColors.primary.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _RanuLogoPainter(),
      ),
    );
  }
}

class _RanuLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64.0;
    canvas.save();
    canvas.scale(s, s);

    // Top R bowl (#5B3BFF)
    final purplePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF6F52FF), Color(0xFF5B3BFF)],
      ).createShader(const Rect.fromLTWH(8, 4, 48, 38));
    final topBowl = Path()
      ..moveTo(8, 10)
      ..cubicTo(8, 6.5, 10.5, 4, 14, 4)
      ..lineTo(34, 4)
      ..cubicTo(48, 4, 56, 12, 56, 23)
      ..cubicTo(56, 32, 50, 38, 41, 40)
      ..cubicTo(30, 34, 18, 35, 8, 42)
      ..close();
    canvas.drawPath(topBowl, purplePaint);

    // Bottom-right lime leg (#C8FF4D)
    final limePaint = Paint()..color = const Color(0xFFC8FF4D);
    final limeLeg = Path()
      ..moveTo(33, 38)
      ..lineTo(46, 37)
      ..lineTo(57, 54)
      ..cubicTo(58.5, 56.5, 56.5, 60, 53, 60)
      ..lineTo(41, 60)
      ..cubicTo(38.5, 60, 36.5, 58.5, 35.5, 56.5)
      ..lineTo(26, 42)
      ..close();
    canvas.drawPath(limeLeg, limePaint);

    // Sweeping lavender arch ribbon (#8A6BFF -> #C2B2FF)
    final lavenderPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [Color(0xFF8A6BFF), Color(0xFFC2B2FF)],
      ).createShader(const Rect.fromLTWH(8, 29, 39, 31));
    final arch = Path()
      ..moveTo(8, 42)
      ..cubicTo(17, 30, 34, 29, 47, 38)
      ..cubicTo(35, 39, 27, 45, 24, 55)
      ..cubicTo(23, 58, 20.5, 60, 17.5, 60)
      ..lineTo(13, 60)
      ..cubicTo(10, 60, 8, 57.5, 8, 54.5)
      ..close();
    canvas.drawPath(arch, lavenderPaint);

    // White 4-point sparkle star inside upper R
    final starPaint = Paint()..color = Colors.white;
    final star = Path()
      ..moveTo(40, 12)
      ..lineTo(42, 18)
      ..lineTo(48, 20)
      ..lineTo(42, 22)
      ..lineTo(40, 28)
      ..lineTo(38, 22)
      ..lineTo(32, 20)
      ..lineTo(38, 18)
      ..close();
    canvas.drawPath(star, starPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Unified soft input decoration across all forms (zero harsh black borders)
class SLInput {
  static InputDecoration soft({
    required String label,
    String? hint,
    IconData? icon,
    Widget? suffix,
    bool alignLabelWithHint = false,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: alignLabelWithHint,
      prefixIcon: icon != null ? Icon(icon, color: SLColors.skyBlueDeep, size: 20) : null,
      suffixIcon: suffix,
      filled: true,
      fillColor: SLColors.canvas,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SLColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SLColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SLColors.skyBlueDeep, width: 1.6),
      ),
    );
  }
}

/// Formats education level + major track cleanly without nested parentheses
String formatEduTrack(String edu, String major) {
  if (major.isEmpty || major == 'Umum') return edu;
  final shortMajor = major.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();
  return '$edu · $shortMajor';
}

/// Consistent sub-page navigation bar with a 44x44 Back-to-Home button
class SubPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback onBack;
  final Widget? trailing;

  const SubPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    required this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 16, 4),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Kembali ke Beranda',
            child: InkWell(
              onTap: onBack,
              borderRadius: BorderRadius.circular(999),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.arrow_back_ios_new_rounded, color: SLColors.navy, size: 19),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: SLColors.navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: SLColors.textMuted, fontSize: 11.5),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Clean Light Mobile Stage with Floating White Pill Bottom Navigation (4 Icon/Label Tabs, #1C274C active pill)
class SmartLearnStage extends StatelessWidget {
  final Widget child;
  final Widget? bottomNav;

  const SmartLearnStage({
    super.key,
    required this.child,
    this.bottomNav,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8EEF5),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 520;
          final phone = Container(
            decoration: BoxDecoration(
              color: SLColors.canvas,
              borderRadius: isWide ? BorderRadius.circular(42) : BorderRadius.zero,
              border: isWide ? Border.all(color: Colors.white, width: 6) : null,
              boxShadow: isWide
                  ? [
                      BoxShadow(
                        color: SLColors.navy.withValues(alpha: 0.14),
                        blurRadius: 48,
                        offset: const Offset(0, 22),
                      ),
                    ]
                  : null,
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                // Subtle airy sky-blue & lavender ambient glow at top
                Positioned(
                  top: -90,
                  left: -40,
                  right: -40,
                  child: IgnorePointer(
                    child: Container(
                      height: 240,
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, -0.4),
                          radius: 1.0,
                          colors: [
                            SLColors.skyBlue.withValues(alpha: 0.16),
                            SLColors.canvas.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SafeArea(bottom: false, child: child),
                if (bottomNav != null)
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: isWide ? 10 : MediaQuery.of(context).padding.bottom + 8,
                    child: bottomNav!,
                  ),
              ],
            ),
          );

          if (!isWide) return phone;

          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 428, maxHeight: 910),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(36),
                  child: phone,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Renders generated transparent character PNGs cleanly on any pastel card
class CharacterArt extends StatelessWidget {
  final String assetPath;
  final double size;
  final bool blendWhite;

  const CharacterArt({
    super.key,
    required this.assetPath,
    this.size = 90,
    this.blendWhite = true,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      height: size,
      fit: BoxFit.contain,
    );
  }
}

/// SmartLearn Signature Circular Play Button with Progress Arc Ring
class CircularProgressPlayButton extends StatelessWidget {
  final double progress; // 0.0 - 1.0
  final VoidCallback onTap;
  final double size;

  const CircularProgressPlayButton({
    super.key,
    required this.progress,
    required this.onTap,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    return SpringBounce(
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _ArcProgressPainter(progress: progress),
          child: Center(
            child: Container(
              width: size - 12,
              height: size - 12,
              decoration: const BoxDecoration(
                color: SLColors.navy,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                CupertinoIcons.play_fill,
                color: Colors.white,
                size: 15,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ArcProgressPainter extends CustomPainter {
  final double progress;
  _ArcProgressPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 2;
    final bgPaint = Paint()
      ..color = SLColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(center, radius, bgPaint);

    final fgPaint = Paint()
      ..color = SLColors.navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.05, 1.0),
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcProgressPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// SmartLearn Hatched Weekly Skill Progress Bar Chart (Sen–Min)
class HatchedSkillChart extends StatelessWidget {
  final List<({String day, double value, bool isPeak})> bars;

  const HatchedSkillChart({super.key, required this.bars});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 148,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: bars.map((b) {
          final h = (b.value.clamp(0.18, 1.0)) * 96;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (b.isPeak)
                    Container(
                      margin: const EdgeInsets.only(bottom: 5),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: SLColors.lime,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        '+30%',
                        style: TextStyle(
                          color: SLColors.navy,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  Container(
                    height: h,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: b.isPeak ? SLColors.navy : SLColors.iceBlue,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: b.isPeak
                        ? null
                        : CustomPaint(
                            painter: _DiagonalHatchPainter(
                              color: SLColors.skyBlue.withValues(alpha: 0.45),
                            ),
                          ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    b.day,
                    style: TextStyle(
                      color: b.isPeak ? SLColors.navy : SLColors.textMuted,
                      fontSize: 11,
                      fontWeight: b.isPeak ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _DiagonalHatchPainter extends CustomPainter {
  final Color color;
  _DiagonalHatchPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (double y = -size.width; y < size.height + size.width; y += 8) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y + size.width), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DiagonalHatchPainter oldDelegate) => false;
}

class SpringBounce extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const SpringBounce({super.key, required this.child, required this.onTap});

  @override
  State<SpringBounce> createState() => _SpringBounceState();
}

class _SpringBounceState extends State<SpringBounce> {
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
        scale: _down ? 0.965 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Reusable circular user avatar showing custom PP photo or selected Ranu character
class RanuUserAvatar extends StatelessWidget {
  final Uint8List? customBytes;
  final String avatarKey;
  final double size;
  final bool showEditBadge;
  final VoidCallback? onTap;

  const RanuUserAvatar({
    super.key,
    this.customBytes,
    this.avatarKey = 'ranu',
    this.size = 48,
    this.showEditBadge = false,
    this.onTap,
  });

  static String assetForKey(String key) {
    switch (key) {
      case 'naya':
        return 'assets/images/naya.png';
      case 'safa':
        return 'assets/images/safa.png';
      case 'buddy':
        return 'assets/images/buddy.png';
      case 'garda':
        return 'assets/images/garda.png';
      default:
        return 'assets/images/ranu.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: SLColors.lavender,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: SLColors.primary.withValues(alpha: 0.16),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: customBytes != null && customBytes!.isNotEmpty
            ? Image.memory(customBytes!, width: size, height: size, fit: BoxFit.cover)
            : Padding(
                padding: EdgeInsets.all(size * 0.06),
                child: Image.asset(
                  assetForKey(avatarKey),
                  fit: BoxFit.contain,
                ),
              ),
      ),
    );

    final content = showEditBadge
        ? Stack(
            clipBehavior: Clip.none,
            children: [
              avatar,
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: size * 0.38,
                  height: size * 0.38,
                  decoration: BoxDecoration(
                    color: SLColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.8),
                  ),
                  child: Icon(
                    Icons.camera_alt_rounded,
                    size: size * 0.2,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          )
        : avatar;

    if (onTap == null) return content;
    return GestureDetector(onTap: onTap, child: content);
  }
}

Future<void> showRanuAvatarPickerSheet({
  required BuildContext context,
  required String currentAvatarKey,
  required VoidCallback onUpdated,
}) async {
  final picker = ImagePicker();
  const characters = [
    (key: 'ranu', name: 'Ranu', role: 'Sahabat Belajar'),
    (key: 'naya', name: 'Naya', role: 'Kolaborasi'),
    (key: 'safa', name: 'Safa', role: 'Suara Aman'),
    (key: 'buddy', name: 'Buddy', role: 'Asisten AI'),
    (key: 'garda', name: 'Garda', role: 'Penjaga'),
  ];

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 428),
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Ubah Foto Profil (PP)',
                      style: TextStyle(
                        color: SLColors.navy,
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded, color: SLColors.textMuted),
                  ),
                ],
              ),
              const Text(
                'Unggah fotomu sendiri atau pilih karakter Ranu favoritmu.',
                style: TextStyle(color: SLColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        try {
                          Uint8List? bytes;
                          final fp = await FilePicker.platform.pickFiles(
                            type: FileType.image,
                            withData: true,
                          );
                          if (fp != null && fp.files.isNotEmpty) {
                            bytes = fp.files.first.bytes;
                            if (bytes == null && fp.files.first.path != null) {
                              final xfile = XFile(fp.files.first.path!);
                              bytes = await xfile.readAsBytes();
                            }
                          } else {
                            final picked = await picker.pickImage(
                              source: ImageSource.gallery,
                              maxWidth: 512,
                              maxHeight: 512,
                              imageQuality: 85,
                            );
                            if (picked != null) {
                              bytes = await picked.readAsBytes();
                            }
                          }
                          if (bytes == null || bytes.isEmpty) return;
                          await OpenSipilApi.saveCustomAvatar(bytes);
                          if (ctx.mounted) Navigator.pop(ctx);
                          onUpdated();
                        } catch (e) {
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text('Gagal memuat foto: $e')),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.photo_library_rounded, size: 18),
                      label: const Text('Pilih Foto Galeri'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SLColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  if (OpenSipilApi.customAvatarBytes != null) ...[
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () async {
                        await OpenSipilApi.saveCustomAvatar(null);
                        if (ctx.mounted) Navigator.pop(ctx);
                        onUpdated();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SLColors.danger,
                        side: const BorderSide(color: SLColors.border),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('Hapus Foto'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Atau Pilih Karakter Ranu',
                style: TextStyle(color: SLColors.navy, fontSize: 12.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: characters.map((c) {
                  final selected = OpenSipilApi.customAvatarBytes == null && currentAvatarKey == c.key;
                  return GestureDetector(
                    onTap: () async {
                      await OpenSipilApi.saveCustomAvatar(null);
                      try {
                        await OpenSipilApi.updateYouthProfile(avatarKey: c.key);
                      } catch (_) {}
                      if (ctx.mounted) Navigator.pop(ctx);
                      onUpdated();
                    },
                    child: Column(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: selected ? SLColors.lavender : SLColors.canvas,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected ? SLColors.primary : SLColors.border,
                              width: selected ? 2.4 : 1.2,
                            ),
                          ),
                          child: Image.asset(RanuUserAvatar.assetForKey(c.key), fit: BoxFit.contain),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          c.name,
                          style: TextStyle(
                            color: selected ? SLColors.primary : SLColors.navy,
                            fontSize: 11,
                            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    ),
  );
}
