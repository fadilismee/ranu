import 'package:flutter/material.dart';
import '../theme/smart_learn_theme.dart';

class LearningMapScreen extends StatelessWidget {
  final Map<String, dynamic>? profile;
  final void Function(String mode, {int? mapLevelNumber}) onStartLevel;

  const LearningMapScreen({
    super.key,
    required this.profile,
    required this.onStartLevel,
  });

  @override
  Widget build(BuildContext context) {
    final edu = profile?['educationLevel']?.toString() ?? 'SMP';
    final major = profile?['majorTrack']?.toString() ?? 'Umum';
    final shortMajor = major.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();
    final currentLevel = (profile?['mapLevel'] as num?)?.toInt() ?? 1;
    final xp = (profile?['xp'] as num?)?.toInt() ?? 240;

    final nodes = [
      (lvl: 1, unit: 'Bab 1: Fondasi', title: 'Kosakata Inti $edu', mode: 'skill_english', xpReward: 35),
      (lvl: 2, unit: 'Bab 1: Fondasi', title: 'Logika Dasar $shortMajor', mode: 'skill_major', xpReward: 40),
      (lvl: 3, unit: 'Bab 1: Fondasi', title: 'Grammar & Pemahaman', mode: 'skill_english', xpReward: 45),
      (lvl: 4, unit: 'Bab 1: Fondasi', title: 'Uji Tengah Bab (UTS)', mode: 'exam_uts', xpReward: 60),
      (lvl: 5, unit: 'Bab 2: Pendalaman', title: 'Analisis Kasus $shortMajor', mode: 'skill_major', xpReward: 50),
      (lvl: 6, unit: 'Bab 2: Pendalaman', title: 'Academic English', mode: 'skill_english', xpReward: 55),
      (lvl: 7, unit: 'Bab 2: Pendalaman', title: 'Latihan Soal HOTS', mode: 'skill_major', xpReward: 65),
      (lvl: 8, unit: 'Bab 2: Pendalaman', title: 'Tantangan Akhir (UAS)', mode: 'exam_final', xpReward: 90),
    ];

    const waveOffsets = [-0.46, 0.0, 0.46, 0.0, -0.46, 0.0, 0.46, 0.0];
    final progressRatio = ((currentLevel - 1) / nodes.length).clamp(0.0, 1.0);
    final activeNode = nodes[(currentLevel - 1).clamp(0, nodes.length - 1)];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        // Top Adventure Summary Banner with Direct Continue CTA
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [SLColors.navy, SLColors.primary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: SLColors.primary.withValues(alpha: 0.24),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const CharacterArt(assetPath: 'assets/images/ranu.png', size: 64),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: SLColors.lime,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Peta Level · $edu · $shortMajor',
                            style: const TextStyle(
                              color: SLColors.navy,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Jalur Petualangan Belajar',
                          style: TextStyle(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Level $currentLevel dari ${nodes.length} · $xp XP terkumpul',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progressRatio == 0 ? 0.08 : progressRatio,
                  minHeight: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  valueColor: const AlwaysStoppedAnimation<Color>(SLColors.lime),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Misi aktif: ${activeNode.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SpringBounce(
                    onTap: () => onStartLevel(activeNode.mode, mapLevelNumber: activeNode.lvl),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: SLColors.lime,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Lanjut',
                            style: TextStyle(color: SLColors.navy, fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.play_arrow_rounded, size: 15, color: SLColors.navy),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Winding S-Curve Level Nodes
        ...List.generate(nodes.length, (i) {
          final n = nodes[i];
          final isDone = n.lvl < currentLevel;
          final isCurrent = n.lvl == currentLevel;
          final isLocked = n.lvl > currentLevel;
          final showUnitHeader = i == 0 || nodes[i - 1].unit != n.unit;
          final alignX = waveOffsets[i % waveOffsets.length];
          final unitNodes = nodes.where((e) => e.unit == n.unit).toList();
          final unitDone = unitNodes.where((e) => e.lvl < currentLevel).length;

          return Column(
            children: [
              if (showUnitHeader)
                Container(
                  width: double.infinity,
                  margin: EdgeInsets.only(top: i == 0 ? 0 : 18, bottom: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: i == 0 ? SLColors.iceBlue : SLColors.lavender,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: const Icon(Icons.flag_rounded, size: 18, color: SLColors.primary),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              n.unit,
                              style: const TextStyle(
                                color: SLColors.navy,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '$unitDone dari ${unitNodes.length} misi selesai',
                              style: const TextStyle(color: SLColors.textMuted, fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${((unitDone / unitNodes.length) * 100).round()}%',
                          style: const TextStyle(color: SLColors.primary, fontSize: 11, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),

              // Connector road from previous node
              if (i > 0 && !showUnitHeader)
                SizedBox(
                  height: 36,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _StepConnectorPainter(
                      fromX: waveOffsets[(i - 1) % waveOffsets.length],
                      toX: alignX,
                      active: n.lvl <= currentLevel,
                    ),
                  ),
                ),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment(alignX, 0),
                      child: SpringBounce(
                        onTap: isLocked
                            ? () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Selesaikan Level ${n.lvl - 1} terlebih dahulu untuk membuka Level ${n.lvl}.'),
                                  ),
                                );
                              }
                            : () => onStartLevel(n.mode, mapLevelNumber: n.lvl),
                        child: Column(
                          children: [
                            if (isCurrent)
                              Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: SLColors.primary,
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: [
                                    BoxShadow(
                                      color: SLColors.primary.withValues(alpha: 0.35),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: const Text(
                                  'MULAI SEKARANG',
                                  style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900),
                                ),
                              ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isCurrent && alignX >= 0)
                                  const Padding(
                                    padding: EdgeInsets.only(right: 10),
                                    child: CharacterArt(assetPath: 'assets/images/naya.png', size: 54),
                                  ),
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    if (isCurrent)
                                      Container(
                                        width: 88,
                                        height: 88,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: SLColors.lime.withValues(alpha: 0.65),
                                          border: Border.all(color: SLColors.primary, width: 2.5),
                                        ),
                                      ),
                                    Container(
                                      width: 72,
                                      height: 72,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: isDone
                                            ? const LinearGradient(colors: [Color(0xFF16A34A), Color(0xFF22C55E)])
                                            : isCurrent
                                                ? const LinearGradient(colors: [SLColors.navy, SLColors.primary])
                                                : null,
                                        color: isLocked ? const Color(0xFFE2E8F0) : null,
                                        boxShadow: [
                                          BoxShadow(
                                            color: (isDone
                                                    ? const Color(0xFF15803D)
                                                    : isCurrent
                                                        ? SLColors.navy
                                                        : const Color(0xFFCBD5E1))
                                                .withValues(alpha: 0.45),
                                            blurRadius: 0,
                                            offset: const Offset(0, 5),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            isDone
                                                ? Icons.check_rounded
                                                : isLocked
                                                    ? Icons.lock_rounded
                                                    : Icons.play_arrow_rounded,
                                            color: isLocked ? SLColors.textMuted : Colors.white,
                                            size: 25,
                                          ),
                                          Text(
                                            'Lv.${n.lvl}',
                                            style: TextStyle(
                                              color: isLocked ? SLColors.textMuted : Colors.white,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if (isCurrent && alignX < 0)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 10),
                                    child: CharacterArt(assetPath: 'assets/images/naya.png', size: 54),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (isDone)
                              const Padding(
                                padding: EdgeInsets.only(bottom: 4),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.star_rounded, size: 14, color: Color(0xFFF59E0B)),
                                    Icon(Icons.star_rounded, size: 16, color: Color(0xFFF59E0B)),
                                    Icon(Icons.star_rounded, size: 14, color: Color(0xFFF59E0B)),
                                  ],
                                ),
                              ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isCurrent ? SLColors.primary : SLColors.border,
                                  width: isCurrent ? 1.6 : 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    n.title,
                                    style: const TextStyle(
                                      color: SLColors.navy,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    isDone
                                        ? 'Selesai · Ketuk Ulangi (+${n.xpReward} XP)'
                                        : isCurrent
                                            ? '+${n.xpReward} XP · Siap Dimainkan'
                                            : 'Terkunci · +${n.xpReward} XP',
                                    style: TextStyle(
                                      color: isDone
                                          ? const Color(0xFF16A34A)
                                          : isCurrent
                                              ? SLColors.primary
                                              : SLColors.textMuted,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        }),
      ],
    );
  }
}

class _StepConnectorPainter extends CustomPainter {
  final double fromX;
  final double toX;
  final bool active;

  _StepConnectorPainter({
    required this.fromX,
    required this.toX,
    required this.active,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p1 = Offset(size.width * (0.5 + fromX * 0.25), 0);
    final p2 = Offset(size.width * (0.5 + toX * 0.25), size.height);
    final path = Path()
      ..moveTo(p1.dx, p1.dy)
      ..cubicTo(p1.dx, size.height * 0.5, p2.dx, size.height * 0.5, p2.dx, p2.dy);

    final trackPaint = Paint()
      ..color = active ? SLColors.lavender : const Color(0xFFE2E8F0)
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, trackPaint);

    final innerPaint = Paint()
      ..color = active ? SLColors.primary : const Color(0xFFCBD5E1)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, innerPaint);
  }

  @override
  bool shouldRepaint(covariant _StepConnectorPainter old) =>
      old.fromX != fromX || old.toX != toX || old.active != active;
}
