import 'package:flutter/material.dart';

/// Vector brand logos for Google, Microsoft, and GitHub without external assets or emojis.
class SocialBrandLogo extends StatelessWidget {
  final String provider;
  final double size;

  const SocialBrandLogo({
    super.key,
    required this.provider,
    this.size = 18,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SocialBrandPainter(provider),
      ),
    );
  }
}

class _SocialBrandPainter extends CustomPainter {
  final String provider;

  const _SocialBrandPainter(this.provider);

  @override
  void paint(Canvas canvas, Size size) {
    if (provider == 'discord') {
      _paintDiscord(canvas, size);
    } else if (provider == 'github') {
      _paintGitHub(canvas, size);
    } else {
      _paintGoogle(canvas, size);
    }
  }

  void _paintDiscord(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);
    final paint = Paint()..color = const Color(0xFF5865F2);
    final outer = Path()
      ..moveTo(20.32, 4.37)
      ..cubicTo(18.78, 3.66, 17.13, 3.15, 15.39, 2.86)
      ..cubicTo(15.18, 3.24, 14.94, 3.73, 14.78, 4.11)
      ..cubicTo(12.98, 3.84, 11.18, 3.84, 9.38, 4.11)
      ..cubicTo(9.21, 3.72, 8.97, 3.24, 8.76, 2.86)
      ..cubicTo(7.02, 3.15, 5.37, 3.66, 3.83, 4.37)
      ..cubicTo(0.53, 9.05, -0.32, 13.58, 0.10, 18.06)
      ..cubicTo(1.88, 19.37, 3.92, 20.41, 6.09, 21.09)
      ..cubicTo(6.55, 20.46, 6.96, 19.79, 7.31, 19.09)
      ..cubicTo(6.66, 18.84, 6.04, 18.54, 5.44, 18.19)
      ..cubicTo(5.57, 18.10, 5.69, 18.00, 5.81, 17.90)
      ..cubicTo(9.74, 19.70, 13.99, 19.70, 17.87, 17.90)
      ..cubicTo(17.99, 18.00, 18.11, 18.10, 18.24, 18.19)
      ..cubicTo(17.64, 18.54, 17.02, 18.84, 16.37, 19.09)
      ..cubicTo(16.73, 19.79, 17.14, 20.46, 17.59, 21.09)
      ..cubicTo(19.76, 20.41, 21.80, 19.37, 23.59, 18.06)
      ..cubicTo(24.09, 12.88, 22.75, 8.38, 20.04, 4.40)
      ..close();
    final leftEye = Path()
      ..addOval(Rect.fromCenter(center: const Offset(8.02, 12.91), width: 3.4, height: 4.1));
    final rightEye = Path()
      ..addOval(Rect.fromCenter(center: const Offset(15.99, 12.91), width: 3.4, height: 4.1));
    final combined = Path.combine(
      PathOperation.difference,
      outer,
      Path.combine(PathOperation.union, leftEye, rightEye),
    );
    canvas.drawPath(combined, paint);
    canvas.restore();
  }

  void _paintGoogle(Canvas canvas, Size size) {
    final stroke = size.width * 0.21;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red top-left to top-right
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.55, 1.85, false, paint);

    // Yellow left
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.45, 1.32, false, paint);

    // Green bottom
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.72, 1.75, false, paint);

    // Blue right
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.05, 0.85, false, paint);

    // Blue horizontal crossbar
    final barPaint = Paint()..color = const Color(0xFF4285F4);
    final barHeight = stroke * 0.92;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.50,
          (size.height - barHeight) / 2,
          size.width * 0.46,
          barHeight,
        ),
        Radius.circular(barHeight * 0.2),
      ),
      barPaint,
    );
  }

  void _paintGitHub(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);
    final paint = Paint()..color = const Color(0xFF17181C);
    final path = Path()
      ..moveTo(12, 0.5)
      ..cubicTo(5.65, 0.5, 0.5, 5.65, 0.5, 12)
      ..cubicTo(0.5, 17.08, 3.79, 21.38, 8.36, 22.9)
      ..cubicTo(8.93, 23.0, 9.14, 22.65, 9.14, 22.35)
      ..lineTo(9.14, 20.42)
      ..cubicTo(5.94, 21.12, 5.27, 18.88, 5.27, 18.88)
      ..cubicTo(4.75, 17.55, 4.0, 17.2, 4.0, 17.2)
      ..cubicTo(2.96, 16.49, 4.08, 16.5, 4.08, 16.5)
      ..cubicTo(5.23, 16.58, 5.84, 17.68, 5.84, 17.68)
      ..cubicTo(6.86, 19.43, 8.52, 18.92, 9.18, 18.63)
      ..cubicTo(9.28, 17.89, 9.58, 17.38, 9.91, 17.1)
      ..cubicTo(7.36, 16.81, 4.68, 15.82, 4.68, 11.42)
      ..cubicTo(4.68, 10.17, 5.13, 9.14, 5.86, 8.34)
      ..cubicTo(5.74, 8.05, 5.35, 6.88, 5.97, 5.3)
      ..cubicTo(5.97, 5.3, 6.94, 4.99, 9.14, 6.48)
      ..cubicTo(10.06, 6.22, 11.04, 6.09, 12.02, 6.09)
      ..cubicTo(13.0, 6.09, 13.98, 6.22, 14.9, 6.48)
      ..cubicTo(17.1, 4.99, 18.07, 5.3, 18.07, 5.3)
      ..cubicTo(18.69, 6.88, 18.3, 8.05, 18.18, 8.34)
      ..cubicTo(18.91, 9.14, 19.36, 10.17, 19.36, 11.42)
      ..cubicTo(19.36, 15.83, 16.67, 16.81, 14.11, 17.09)
      ..cubicTo(14.52, 17.45, 14.89, 18.15, 14.89, 19.23)
      ..lineTo(14.89, 22.35)
      ..cubicTo(14.89, 22.66, 15.1, 23.01, 15.68, 22.9)
      ..cubicTo(20.21, 21.38, 23.5, 17.08, 23.5, 12)
      ..cubicTo(23.5, 5.65, 18.35, 0.5, 12, 0.5)
      ..close();
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SocialBrandPainter oldDelegate) =>
      oldDelegate.provider != provider;
}
