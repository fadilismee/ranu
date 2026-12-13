import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../data/curriculum_bank.dart';
import '../services/api_service.dart';
import '../theme/smart_learn_theme.dart';

class InteractiveQuizSheet extends StatefulWidget {
  final String initialMode; // 'skill_english' | 'skill_major' | 'exam_uts' | 'exam_uas' | 'exam_final'
  final String educationLevel;
  final String majorTrack;
  final int? mapLevelNumber;
  final VoidCallback onXpEarned;

  const InteractiveQuizSheet({
    super.key,
    required this.initialMode,
    required this.educationLevel,
    required this.majorTrack,
    this.mapLevelNumber,
    required this.onXpEarned,
  });

  @override
  State<InteractiveQuizSheet> createState() => _InteractiveQuizSheetState();
}

class _InteractiveQuizSheetState extends State<InteractiveQuizSheet> {
  late String _mode;
  int _qIdx = 0;
  int? _picked;
  int _score = 0;
  bool _finished = false;
  bool _saving = false;
  int _secondsLeft = 90;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _startTimerIfExam();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool get _isExam => _mode.startsWith('exam_');

  void _startTimerIfExam() {
    _timer?.cancel();
    if (_isExam) {
      _secondsLeft = 90;
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted || _finished) {
          t.cancel();
          return;
        }
        if (_secondsLeft <= 1) {
          t.cancel();
          _finishNow();
        } else {
          setState(() => _secondsLeft--);
        }
      });
    }
  }

  List<SkillQuestion> get _questions => CurriculumBank.getQuestions(
        level: widget.educationLevel,
        major: widget.majorTrack,
        mode: _mode,
      );

  Future<void> _finishNow() async {
    _timer?.cancel();
    setState(() => _saving = true);
    final earnedXp = (_score * 20) + (_isExam ? 25 : 15);
    final earnedCoins = (_score * 10) + 10;
    await OpenSipilApi.addYouthXp(
      xpDelta: earnedXp,
      coinsDelta: earnedCoins,
      lessonId: '${widget.educationLevel}-$_mode',
      englishWordsDelta: _mode == 'skill_english' ? 3 : 0,
    );
    if (widget.mapLevelNumber != null) {
      try {
        await OpenSipilApi.advanceMapLevel(widget.mapLevelNumber!);
      } catch (_) {}
    }
    widget.onXpEarned();
    if (mounted) {
      setState(() {
        _saving = false;
        _finished = true;
      });
    }
  }

  Future<void> _next() async {
    if (_picked == null) return;
    if (_picked == _questions[_qIdx].correctIndex) _score++;
    if (_qIdx + 1 < _questions.length) {
      setState(() {
        _qIdx++;
        _picked = null;
      });
    } else {
      await _finishNow();
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _questions[_qIdx];

    return SmartLearnStage(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
              Row(
                children: [
                  const CharacterArt(
                    assetPath: 'assets/images/buddy.png',
                    size: 38,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isExam ? 'Simulasi Ujian (${widget.educationLevel})' : 'Test Skill (${widget.educationLevel})',
                          style: const TextStyle(
                            color: SLColors.navy,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Jurusan: ${widget.majorTrack}',
                          style: const TextStyle(color: SLColors.textMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  if (_isExam && !_finished)
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: SLColors.blush,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.timer_rounded, size: 13, color: Color(0xFFE11D48)),
                          const SizedBox(width: 4),
                          Text(
                            '${_secondsLeft}s',
                            style: const TextStyle(
                              color: Color(0xFFE11D48),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Semantics(
                    button: true,
                    label: 'Tutup sesi kuis',
                    child: InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(999),
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          CupertinoIcons.xmark_circle_fill,
                          color: SLColors.textMuted,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Mode Selector Pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(right: 12),
                child: Row(
                  children: [
                    ('skill_english', 'Test English'),
                    ('skill_major', 'Test ${widget.majorTrack.split(' ').first}'),
                    ('exam_uts', 'Simulasi UTS'),
                    ('exam_uas', 'Simulasi UAS'),
                    ('exam_final', widget.educationLevel == 'SMA' ? 'UTBK / Akhir' : 'Ujian Akhir'),
                  ].map((m) {
                    final active = _mode == m.$1;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: SpringBounce(
                        onTap: () => setState(() {
                          _mode = m.$1;
                          _qIdx = 0;
                          _picked = null;
                          _score = 0;
                          _finished = false;
                          _startTimerIfExam();
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: active ? SLColors.navy : SLColors.iceBlue,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            m.$2,
                            style: TextStyle(
                              color: active ? Colors.white : SLColors.navy,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              if (_finished) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: SLColors.lime.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      const CharacterArt(
                        assetPath: 'assets/images/naya.png',
                        size: 92,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Selesai! Benar $_score dari ${_questions.length}',
                        style: const TextStyle(
                          color: SLColors.navy,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '+${(_score * 20) + (_isExam ? 25 : 15)} XP  ·  +${(_score * 10) + 10} Koin Belajar!',
                        style: const TextStyle(
                          color: SLColors.mint,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SpringBounce(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      color: SLColors.navy,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Center(
                      child: Text(
                        'Mantap, Lanjutkan!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ] else ...[
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: SLColors.lime,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'SOAL ${_qIdx + 1} DARI ${_questions.length}',
                        style: const TextStyle(
                          color: SLColors.navy,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: (_qIdx + 1) / _questions.length,
                          minHeight: 8,
                          backgroundColor: SLColors.iceBlue,
                          valueColor: const AlwaysStoppedAnimation<Color>(SLColors.navy),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: SLColors.iceBlue,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        q.prompt,
                        style: const TextStyle(
                          color: SLColors.navy,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(q.hint, style: const TextStyle(color: SLColors.textMuted, fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...List.generate(q.options.length, (i) {
                          final selected = _picked == i;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: SpringBounce(
                              onTap: () => setState(() => _picked = i),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                                decoration: BoxDecoration(
                                  color: selected ? SLColors.iceBlue : Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: selected ? SLColors.navy : SLColors.border,
                                    width: selected ? 1.8 : 1,
                                  ),
                                ),
                                child: Text(
                                  q.options[i],
                                  style: TextStyle(
                                    color: SLColors.navy,
                                    fontSize: 14,
                                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SpringBounce(
                  onTap: _picked == null || _saving ? () {} : _next,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    decoration: BoxDecoration(
                      color: (_picked == null || _saving) ? SLColors.iceBlue : SLColors.navy,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Center(
                      child: Text(
                        _saving
                            ? 'Menyimpan...'
                            : (_qIdx + 1 < _questions.length
                                ? 'Soal Berikutnya'
                                : 'Selesai & Klaim Hadiah'),
                        style: TextStyle(
                          color: (_picked == null || _saving) ? SLColors.textMuted : Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
    );
  }
}
