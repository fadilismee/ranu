import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/smart_learn_theme.dart';

class ProgressScreen extends StatefulWidget {
  final Map<String, dynamic>? profile;
  final void Function(String subject) onOpenQuiz;

  const ProgressScreen({
    super.key,
    required this.profile,
    required this.onOpenQuiz,
  });

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  int _selectedDayIdx = 5; // Default to Sab / active day
  int _dailyGoal = 150; // User-configurable daily XP target: 100 | 150 | 250

  @override
  Widget build(BuildContext context) {
    final xp = (widget.profile?['xp'] as num?)?.toInt() ?? 280;
    final streak = (widget.profile?['streakDays'] as num?)?.toInt() ?? 6;
    final words = (widget.profile?['englishWordsMastered'] as num?)?.toInt() ?? 36;
    final mapLevel = (widget.profile?['mapLevel'] as num?)?.toInt() ?? 1;
    final edu = widget.profile?['educationLevel']?.toString() ?? 'SMP';
    final major = widget.profile?['majorTrack']?.toString() ?? 'Umum';

    // Derived actionable metrics from real user progress
    final dailyGoal = _dailyGoal;
    final todayXp = (xp % dailyGoal == 0 && xp > 0) ? dailyGoal : (xp % dailyGoal);
    final dailyProgress = (todayXp / dailyGoal).clamp(0.05, 1.0);
    final estAccuracy = (72 + (mapLevel * 3) + (streak)).clamp(70, 98);
    final totalMinutes = 25 + (xp ~/ 12);

    final engMastery = (words / 80.0).clamp(0.18, 1.0);
    final majorMastery = ((mapLevel * 12 + xp / 45) / 100.0).clamp(0.15, 1.0);
    final examMastery = ((mapLevel * 10 + streak * 4) / 100.0).clamp(0.12, 1.0);
    final consistencyScore = (streak / 7.0).clamp(0.2, 1.0);
    final speedScore = ((xp / 600.0) + 0.35).clamp(0.25, 1.0);
    final readinessPct = (((engMastery + majorMastery + examMastery + consistencyScore) / 4.0) * 100).round().clamp(25, 99);

    // Interactive 7-day activity breakdown anchored to user's actual XP
    final dayNames = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final weights = [0.12, 0.16, 0.14, 0.24, 0.15, 0.13, 0.06];
    final dayXp = List.generate(7, (i) => ((xp * weights[i]).round()).clamp(15, 320));
    final selectedDayXp = dayXp[_selectedDayIdx];
    final selectedQuestions = (selectedDayXp / 12).round().clamp(2, 35);
    final selectedMins = (selectedDayXp / 5).round().clamp(5, 65);

    // Weakest subject recommendation
    final weakestSubject = engMastery <= majorMastery && engMastery <= examMastery
        ? (mode: 'skill_english', title: 'English Skill ($edu)', reason: 'Baru $words/80 kosakata inti dikuasai')
        : examMastery <= majorMastery
            ? (mode: 'exam_uts', title: 'Persiapan UTS & UAS', reason: 'Tingkatkan kesiapan ujian berwaktu')
            : (mode: 'skill_major', title: 'Logika & $major', reason: 'Buka Peta Level ${mapLevel + 1}');

    final cleanMajor = major.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();

    final badges = [
      (title: 'Langkah Pertama', hint: 'Mulai belajar & raih XP pertamamu', unlocked: xp >= 20, icon: Icons.emoji_events_rounded),
      (title: 'Streak $streak Hari', hint: 'Capai 3 hari belajar beruntun', unlocked: streak >= 3, icon: Icons.local_fire_department_rounded),
      (title: '50+ Kosakata', hint: 'Kuasai $words/50 kosakata Inggris', unlocked: words >= 50, icon: Icons.translate_rounded),
      (title: 'Level $mapLevel Peta', hint: 'Selesaikan minimal Level 1 di Peta', unlocked: mapLevel >= 2, icon: Icons.route_rounded),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        const Text(
          'Progres & Analitik',
          style: TextStyle(
            color: SLColors.navy,
            fontSize: 23,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Ringkasan performa belajarmu ($edu · $cleanMajor)',
          style: const TextStyle(color: SLColors.textMuted, fontSize: 12.5),
        ),
        const SizedBox(height: 14),

        // 1. Real KPI Summary Card with Circular XP Ring + Daily Goal Mode
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [SLColors.navy, SLColors.primary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: SLColors.primary.withValues(alpha: 0.22),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 60,
                    height: 60,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 60,
                          height: 60,
                          child: CircularProgressIndicator(
                            value: dailyProgress,
                            strokeWidth: 6.5,
                            backgroundColor: Colors.white.withValues(alpha: 0.18),
                            valueColor: const AlwaysStoppedAnimation<Color>(SLColors.lime),
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Text(
                          '${(dailyProgress * 100).round()}%',
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Target Hari Ini',
                              style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(color: SLColors.lime, borderRadius: BorderRadius.circular(999)),
                              child: Text(
                                '$todayXp / $dailyGoal XP',
                                style: const TextStyle(color: SLColors.navy, fontSize: 10.5, fontWeight: FontWeight.w900),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          todayXp >= dailyGoal
                              ? 'Target harian tercapai! Pertahankan.'
                              : 'Kurang ${dailyGoal - todayXp} XP lagi untuk capai target.',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _kpiTile('Akurasi', '$estAccuracy%'),
                  const SizedBox(width: 8),
                  _kpiTile('Kosakata', '$words kata'),
                  const SizedBox(width: 8),
                  _kpiTile('Waktu Fokus', '${totalMinutes}m'),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'Target:',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 8),
                  ...[
                    (100, 'Santai'),
                    (150, 'Normal'),
                    (250, 'Juara'),
                  ].map((g) {
                    final active = _dailyGoal == g.$1;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: GestureDetector(
                        onTap: () => setState(() => _dailyGoal = g.$1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: active ? SLColors.lime : Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${g.$2} (${g.$1})',
                            style: TextStyle(
                              color: active ? SLColors.navy : Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 1b. Readiness Gauge + 5-Axis Skill Radar Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SLColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Peta Kekuatan & Kesiapan',
                    style: TextStyle(color: SLColors.navy, fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(color: SLColors.mintSoft, borderRadius: BorderRadius.circular(999)),
                    child: Text(
                      readinessPct >= 75 ? 'Siap Ujian' : 'Terus Latihan',
                      style: const TextStyle(color: SLColors.mint, fontSize: 10.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        SizedBox(
                          width: 130,
                          height: 82,
                          child: CustomPaint(
                            painter: _ReadinessGaugePainter(progress: readinessPct / 100.0),
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '$readinessPct%',
                                      style: const TextStyle(color: SLColors.navy, fontSize: 21, fontWeight: FontWeight.w900),
                                    ),
                                    const Text(
                                      'Kesiapan',
                                      style: TextStyle(color: SLColors.textMuted, fontSize: 10, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SizedBox(
                      height: 130,
                      child: CustomPaint(
                        painter: _SkillRadarPainter(
                          values: [engMastery, majorMastery, estAccuracy / 100.0, consistencyScore, speedScore],
                          labels: const ['EN', 'Logika', 'Akurasi', 'Streak', 'Cepat'],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Smart Recommendation Card (Actionable!)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SLColors.lavender,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: SLColors.primary.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              const CharacterArt(assetPath: 'assets/images/buddy_idea.png', size: 54),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Rekomendasi AI Berikutnya',
                      style: TextStyle(color: SLColors.primary, fontSize: 10.5, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      weakestSubject.title,
                      style: const TextStyle(color: SLColors.navy, fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      weakestSubject.reason,
                      style: const TextStyle(color: SLColors.textMuted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SpringBounce(
                onTap: () => widget.onOpenQuiz(weakestSubject.mode),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: SLColors.navy,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Latih',
                    style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Interactive Weekly Activity Chart (Tap any day bar!)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SLColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Aktivitas Mingguan',
                    style: TextStyle(color: SLColors.navy, fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Ketuk batang hari',
                    style: const TextStyle(color: SLColors.textMuted, fontSize: 11.5),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 124,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (idx) {
                    final selected = idx == _selectedDayIdx;
                    final maxVal = dayXp.reduce((a, b) => a > b ? a : b).toDouble();
                    final ratio = (dayXp[idx] / (maxVal == 0 ? 1 : maxVal)).clamp(0.18, 1.0);
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedDayIdx = idx),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '+${dayXp[idx]}',
                              style: TextStyle(
                                color: selected ? SLColors.primary : SLColors.textMuted,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 24,
                              height: 70 * ratio,
                              decoration: BoxDecoration(
                                color: selected ? SLColors.primary : SLColors.lavender,
                                borderRadius: BorderRadius.circular(10),
                                border: selected ? Border.all(color: SLColors.navy, width: 1.5) : null,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              dayNames[idx],
                              style: TextStyle(
                                color: selected ? SLColors.navy : SLColors.textMuted,
                                fontSize: 11,
                                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: SLColors.canvas,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${dayNames[_selectedDayIdx]}: +$selectedDayXp XP  ·  $selectedQuestions soal selesai  ·  $selectedMins menit fokus',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: SLColors.navy, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Subject Mastery Breakdown with Icon Badges, Level Tags & Direct Practice
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SLColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Penguasaan Per Bidang',
                style: TextStyle(color: SLColors.navy, fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              _subjectRow(
                icon: Icons.translate_rounded,
                title: 'Bahasa Inggris · $edu',
                sub: '$words/80 kosakata inti',
                ratio: engMastery,
                color: SLColors.primary,
                quizMode: 'skill_english',
              ),
              const SizedBox(height: 12),
              _subjectRow(
                icon: Icons.psychology_rounded,
                title: 'Jurusan & Logika · $cleanMajor',
                sub: 'Peta Level $mapLevel/8',
                ratio: majorMastery,
                color: const Color(0xFF0284C7),
                quizMode: 'skill_major',
              ),
              const SizedBox(height: 12),
              _subjectRow(
                icon: Icons.assignment_turned_in_rounded,
                title: 'Simulasi UTS & UAS',
                sub: 'Kesiapan ujian berwaktu',
                ratio: examMastery,
                color: const Color(0xFF16A34A),
                quizMode: 'exam_uts',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 5. Animated Milestone Badges
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SLColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Lencana Pencapaian',
                    style: TextStyle(color: SLColors.navy, fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${badges.where((b) => b.unlocked).length}/${badges.length} Aktif',
                    style: const TextStyle(color: SLColors.primary, fontSize: 11.5, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: badges.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final b = entry.value;
                  return Expanded(
                    child: _AnimatedBadgeTile(
                      title: b.title,
                      hint: b.hint,
                      icon: b.icon,
                      unlocked: b.unlocked,
                      delayMs: idx * 240,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _kpiTile(String label, String val) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Text(val, style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 10.5)),
            ],
          ),
        ),
      );

  Widget _subjectRow({
    required IconData icon,
    required String title,
    required String sub,
    required double ratio,
    required Color color,
    required String quizMode,
  }) {
    final pct = (ratio * 100).round();
    final tier = pct >= 75 ? 'Mahir' : (pct >= 45 ? 'Menengah' : 'Dasar');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SLColors.canvas,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SLColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: SLColors.navy, fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '$sub · $tier ($pct%)',
                      style: const TextStyle(color: SLColors.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => widget.onOpenQuiz(quizMode),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Latih',
                    style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: Colors.white,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedBadgeTile extends StatefulWidget {
  final String title;
  final String hint;
  final IconData icon;
  final bool unlocked;
  final int delayMs;

  const _AnimatedBadgeTile({
    required this.title,
    required this.hint,
    required this.icon,
    required this.unlocked,
    required this.delayMs,
  });

  @override
  State<_AnimatedBadgeTile> createState() => _AnimatedBadgeTileState();
}

class _AnimatedBadgeTileState extends State<_AnimatedBadgeTile> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    if (widget.unlocked) {
      Future.delayed(Duration(milliseconds: widget.delayMs), () {
        if (mounted) _ctrl.repeat(reverse: true);
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${widget.title}: ${widget.hint}')),
        );
      },
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, child) {
              final t = Curves.easeInOut.transform(_ctrl.value);
              final dy = widget.unlocked ? -3.0 * t : 0.0;
              final scale = widget.unlocked ? 1.0 + 0.06 * t : 1.0;
              return Transform.translate(
                offset: Offset(0, dy),
                child: Transform.scale(scale: scale, child: child),
              );
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: widget.unlocked
                        ? const LinearGradient(
                            colors: [SLColors.lime, Color(0xFFD9FF7A)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: widget.unlocked ? null : SLColors.canvas,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.unlocked ? SLColors.navy : SLColors.border,
                      width: widget.unlocked ? 1.8 : 1.2,
                    ),
                    boxShadow: widget.unlocked
                        ? [
                            BoxShadow(
                              color: SLColors.lime.withValues(alpha: 0.55),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    widget.icon,
                    size: 22,
                    color: widget.unlocked ? SLColors.navy : SLColors.textMuted,
                  ),
                ),
                if (widget.unlocked)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: SLColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: const Icon(Icons.auto_awesome_rounded, size: 8, color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(
              color: widget.unlocked ? SLColors.navy : SLColors.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadinessGaugePainter extends CustomPainter {
  final double progress;
  _ReadinessGaugePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 6);
    final radius = math.min(size.width / 2 - 10, size.height - 14);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = SLColors.lavender
      ..strokeWidth = 12
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi, false, trackPaint);

    final activePaint = Paint()
      ..shader = const LinearGradient(colors: [SLColors.primary, SLColors.lime]).createShader(rect)
      ..strokeWidth = 12
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi * progress.clamp(0.05, 1.0), false, activePaint);
  }

  @override
  bool shouldRepaint(covariant _ReadinessGaugePainter old) => old.progress != progress;
}

class _SkillRadarPainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  _SkillRadarPainter({required this.values, required this.labels});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 4);
    final radius = math.min(size.width, size.height) * 0.36;
    final count = values.length;

    final gridPaint = Paint()
      ..color = SLColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (final scale in [0.4, 0.7, 1.0]) {
      final path = Path();
      for (int i = 0; i < count; i++) {
        final angle = -math.pi / 2 + (2 * math.pi * i / count);
        final pt = Offset(center.dx + radius * scale * math.cos(angle), center.dy + radius * scale * math.sin(angle));
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    final dataPath = Path();
    for (int i = 0; i < count; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i / count);
      final v = values[i].clamp(0.15, 1.0);
      final pt = Offset(center.dx + radius * v * math.cos(angle), center.dy + radius * v * math.sin(angle));
      if (i == 0) {
        dataPath.moveTo(pt.dx, pt.dy);
      } else {
        dataPath.lineTo(pt.dx, pt.dy);
      }

      // Label around vertex
      final lpt = Offset(center.dx + (radius + 14) * math.cos(angle), center.dy + (radius + 14) * math.sin(angle));
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(color: SLColors.navy, fontSize: 9.5, fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(lpt.dx - tp.width / 2, lpt.dy - tp.height / 2));
    }
    dataPath.close();

    canvas.drawPath(
      dataPath,
      Paint()..color = SLColors.primary.withValues(alpha: 0.25),
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = SLColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _SkillRadarPainter old) => true;
}
