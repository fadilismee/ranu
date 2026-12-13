import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../data/curriculum_bank.dart';
import '../services/api_service.dart';
import '../theme/smart_learn_theme.dart';

class ArenaScreen extends StatefulWidget {
  final Map<String, dynamic>? profile;
  final VoidCallback onRewardEarned;

  const ArenaScreen({
    super.key,
    required this.profile,
    required this.onRewardEarned,
  });

  @override
  State<ArenaScreen> createState() => _ArenaScreenState();
}

class _ArenaScreenState extends State<ArenaScreen> {
  String _mode = 'royale'; // 'royale' | 'minigame'
  String _arenaTrack = 'skill_english'; // 'skill_english' | 'skill_major' | 'exam_uts'

  // Battle Royale State
  bool _brActive = false;
  bool _brDone = false;
  int _brRound = 0;
  int _brScore = 0;
  int _brAlive = 4;
  int? _brPicked;
  int _brSec = 15;
  Timer? _brTimer;

  // Mini Game (Word Match) State
  int? _selectedEnIdx;
  final Set<int> _matchedIndices = {};
  bool _mgDone = false;

  @override
  void dispose() {
    _brTimer?.cancel();
    super.dispose();
  }

  String get _level => widget.profile?['educationLevel']?.toString() ?? 'SMP';
  String get _major => widget.profile?['majorTrack']?.toString() ?? 'Umum';

  List<SkillQuestion> get _brQuestions => CurriculumBank.getQuestions(
        level: _level,
        major: _major,
        mode: _arenaTrack,
      );

  void _startRoyale() {
    _brTimer?.cancel();
    setState(() {
      _brActive = true;
      _brDone = false;
      _brRound = 0;
      _brScore = 0;
      _brAlive = 4;
      _brPicked = null;
      _brSec = 15;
    });
    _tickRoyale();
  }

  void _tickRoyale() {
    _brTimer?.cancel();
    _brTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || !_brActive || _brDone) {
        t.cancel();
        return;
      }
      if (_brSec <= 1) {
        _advanceRoyale(timedOut: true);
      } else {
        setState(() => _brSec--);
      }
    });
  }

  Future<void> _advanceRoyale({bool timedOut = false}) async {
    _brTimer?.cancel();
    final q = _brQuestions[_brRound];
    final correct = !timedOut && _brPicked == q.correctIndex;
    if (correct) _brScore++;

    if (_brRound + 1 < _brQuestions.length) {
      setState(() {
        _brRound++;
        _brPicked = null;
        _brSec = 15;
        _brAlive = (_brAlive - 1).clamp(2, 4);
      });
      _tickRoyale();
    } else {
      final xp = _brScore * 20 + 20;
      final coins = _brScore * 15 + 10;
      await OpenSipilApi.addYouthXp(
        xpDelta: xp,
        coinsDelta: coins,
        lessonId: 'battle-royale-$_level',
      );
      widget.onRewardEarned();
      if (mounted) {
        setState(() {
          _brActive = false;
          _brDone = true;
          _brAlive = _brScore >= 2 ? 1 : 2;
        });
      }
    }
  }

  Future<void> _tapWordEn(int idx) async {
    if (_matchedIndices.contains(idx)) return;
    setState(() => _selectedEnIdx = idx);
  }

  Future<void> _tapWordId(int idIdx, int total) async {
    if (_selectedEnIdx == null || _matchedIndices.contains(idIdx)) return;
    if (_selectedEnIdx == idIdx) {
      setState(() {
        _matchedIndices.add(idIdx);
        _selectedEnIdx = null;
      });
      if (_matchedIndices.length == total) {
        await OpenSipilApi.addYouthXp(
          xpDelta: 35,
          coinsDelta: 20,
          lessonId: 'minigame-match-$_level',
          englishWordsDelta: total,
        );
        widget.onRewardEarned();
        if (mounted) setState(() => _mgDone = true);
      }
    } else {
      setState(() => _selectedEnIdx = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final xp = (widget.profile?['xp'] as num?)?.toInt() ?? 280;
    final coins = (widget.profile?['coins'] as num?)?.toInt() ?? 120;
    final streak = (widget.profile?['streakDays'] as num?)?.toInt() ?? 6;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        // Header + Coins & Streak Badges
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Arena Game',
                  style: TextStyle(
                    color: SLColors.navy,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                Row(
                  children: [
                    Text(
                      'Jenjang $_level · $xp XP · ',
                      style: const TextStyle(color: SLColors.textMuted, fontSize: 12),
                    ),
                    const Icon(Icons.local_fire_department_rounded, size: 14, color: Color(0xFFF97316)),
                    const SizedBox(width: 2),
                    Text(
                      '$streak Hari',
                      style: const TextStyle(color: SLColors.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: SLColors.cream,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.monetization_on_rounded, size: 15, color: Color(0xFFD97706)),
                  const SizedBox(width: 4),
                  Text(
                    '$coins Koin',
                    style: const TextStyle(
                      color: SLColors.navy,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Segmented Switch: Battle Royale | Mini Game
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: SLColors.border),
          ),
          child: Row(
            children: [
              ('royale', Icons.sports_esports_rounded, 'Battle Royale'),
              ('minigame', Icons.bolt_rounded, 'Mini Game Kata'),
            ].map((item) {
              final active = _mode == item.$1;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _mode = item.$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: active ? SLColors.navy : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          item.$2,
                          size: 16,
                          color: active ? Colors.white : SLColors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          item.$3,
                          style: TextStyle(
                            color: active ? Colors.white : SLColors.textMuted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),

        if (_mode == 'royale') ..._buildBattleRoyale() else ..._buildMiniGame(),
      ],
    );
  }

  List<Widget> _buildBattleRoyale() {
    if (!_brActive && !_brDone) {
      return [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: SLColors.lavender,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Battle Royale\nPembelajaran',
                      style: TextStyle(
                        color: SLColors.navy,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Duel cepat 3 ronde melawan pelajar se-jenjang! Bertahan hingga akhir untuk menang +80 XP.',
                      style: TextStyle(color: SLColors.navy, fontSize: 12, height: 1.35),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const CharacterArt(
                assetPath: 'assets/images/ranu.png',
                size: 110,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Arena Mode Selector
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
                'Pilih Tantangan Arena',
                style: TextStyle(color: SLColors.navy, fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  ('skill_english', 'English Duel', Icons.translate_rounded),
                  ('skill_major', 'Sains & Jurusan', Icons.calculate_rounded),
                  ('exam_uts', 'Blitz UTS', Icons.timer_rounded),
                ].map((m) {
                  final active = _arenaTrack == m.$1;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: m.$1 == 'exam_uts' ? 0 : 6),
                      child: GestureDetector(
                        onTap: () => setState(() => _arenaTrack = m.$1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                          decoration: BoxDecoration(
                            color: active ? SLColors.lavender : SLColors.canvas,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: active ? SLColors.primary : SLColors.border, width: active ? 1.6 : 1),
                          ),
                          child: Column(
                            children: [
                              Icon(m.$3, size: 18, color: active ? SLColors.primary : SLColors.textMuted),
                              const SizedBox(height: 4),
                              Text(
                                m.$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: active ? SLColors.navy : SLColors.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text(
                'Pemain di Lobby ($_level)',
                style: const TextStyle(
                  color: SLColors.navy,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _playerBubble('Kamu', true, SLColors.lime),
                  _playerBubble('Raka', true, SLColors.iceBlue),
                  _playerBubble('Nadia', true, SLColors.blush),
                  _playerBubble('Dimas', true, SLColors.cream),
                ],
              ),
              const SizedBox(height: 16),
              SpringBounce(
                onTap: _startRoyale,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [SLColors.navy, SLColors.primary]),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.play_arrow_rounded, color: SLColors.lime, size: 20),
                      SizedBox(width: 6),
                      Text(
                        'Mulai Pertandingan Royale',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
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
        _buildLeaderboardCard(),
      ];
    }

    if (_brDone) {
      final totalQ = _brQuestions.length;
      final earnedXp = _brScore * 20 + 20;
      final earnedCoins = _brScore * 15 + 10;
      final acc = totalQ == 0 ? 0 : ((_brScore / totalQ) * 100).round();

      return [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [SLColors.lime, Color(0xFFECFCCB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: SLColors.navy,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _brAlive == 1 ? 'JUARA #1' : 'PERINGKAT #2',
                      style: const TextStyle(color: SLColors.lime, fontSize: 10.5, fontWeight: FontWeight.w900),
                    ),
                  ),
                  Text(
                    'Akurasi $acc%',
                    style: const TextStyle(color: SLColors.navy, fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const CharacterArt(
                assetPath: 'assets/images/naya_trophy.png',
                size: 98,
              ),
              const SizedBox(height: 8),
              Text(
                _brAlive == 1 ? 'Menang Battle Royale!' : 'Pertandingan Selesai!',
                style: const TextStyle(
                  color: SLColors.navy,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _resultStatTile('Skor', '$_brScore/$totalQ'),
                  const SizedBox(width: 8),
                  _resultStatTile('XP', '+$earnedXp'),
                  const SizedBox(width: 8),
                  _resultStatTile('Koin', '+$earnedCoins'),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() {
                        _brActive = false;
                        _brDone = false;
                      }),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SLColors.navy,
                        side: const BorderSide(color: SLColors.navy),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      ),
                      child: const Text('Lobi Arena', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: SpringBounce(
                      onTap: _startRoyale,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        decoration: BoxDecoration(
                          color: SLColors.navy,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Center(
                          child: Text(
                            'Main Ronde Baru',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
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
        _buildLeaderboardCard(),
      ];
    }

    final q = _brQuestions[_brRound];
    return [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: SLColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: SLColors.lime,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'RONDE ${_brRound + 1}/${_brQuestions.length} · $_brAlive Bertahan',
                    style: const TextStyle(
                      color: SLColors.navy,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                        '${_brSec}s',
                        style: const TextStyle(
                          color: Color(0xFFE11D48),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              q.prompt,
              style: const TextStyle(
                color: SLColors.navy,
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 14),
            ...List.generate(q.options.length, (i) {
              final sel = _brPicked == i;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SpringBounce(
                  onTap: () => setState(() => _brPicked = i),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: sel ? SLColors.iceBlue : SLColors.canvas,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: sel ? SLColors.navy : SLColors.border,
                        width: sel ? 1.6 : 1,
                      ),
                    ),
                    child: Text(
                      q.options[i],
                      style: TextStyle(
                        color: SLColors.navy,
                        fontSize: 13.5,
                        fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
            SpringBounce(
              onTap: _brPicked == null ? () {} : () => _advanceRoyale(),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 13),
                decoration: BoxDecoration(
                  color: _brPicked == null
                      ? SLColors.navy.withValues(alpha: 0.4)
                      : SLColors.navy,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Center(
                  child: Text(
                    'Kunci Jawaban!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildMiniGame() {
    final pairs = CurriculumBank.getMiniGamePairs(_level);
    // Shuffled display order for Indonesian column
    final idOrder = [2, 0, 4, 1, 3];

    if (_mgDone) {
      return [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: SLColors.iceBlue,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            children: [
              const CharacterArt(
                assetPath: 'assets/images/buddy.png',
                size: 84,
              ),
              const SizedBox(height: 10),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bolt_rounded, color: SLColors.skyBlueDeep, size: 22),
                  SizedBox(width: 4),
                  Text(
                    'Semua Kata Cocok!',
                    style: TextStyle(
                      color: SLColors.navy,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                '+35 XP & +20 Koin Belajar berhasil diklaim!',
                style: TextStyle(
                  color: SLColors.mint,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              SpringBounce(
                onTap: () => setState(() {
                  _matchedIndices.clear();
                  _selectedEnIdx = null;
                  _mgDone = false;
                }),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: SLColors.navy,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Center(
                    child: Text(
                      'Main Lagi',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ];
    }

    return [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: SLColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Cocokkan Kosakata Inggris',
                  style: TextStyle(
                    color: SLColors.navy,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${_matchedIndices.length}/${pairs.length}',
                  style: const TextStyle(
                    color: SLColors.mint,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Ketuk kata Inggris di kiri, lalu ketuk artinya di kanan.',
              style: TextStyle(color: SLColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: List.generate(pairs.length, (i) {
                      final done = _matchedIndices.contains(i);
                      final sel = _selectedEnIdx == i;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SpringBounce(
                          onTap: () => _tapWordEn(i),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                            decoration: BoxDecoration(
                              color: done
                                  ? SLColors.mintSoft
                                  : (sel ? SLColors.navy : SLColors.iceBlue),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              pairs[i].en,
                              style: TextStyle(
                                color: done
                                    ? SLColors.mint
                                    : (sel ? Colors.white : SLColors.navy),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    children: idOrder.map((origIdx) {
                      final done = _matchedIndices.contains(origIdx);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SpringBounce(
                          onTap: () => _tapWordId(origIdx, pairs.length),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                            decoration: BoxDecoration(
                              color: done ? SLColors.mintSoft : SLColors.cream,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: done ? SLColors.mint : SLColors.border,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              pairs[origIdx].id,
                              style: TextStyle(
                                color: done ? SLColors.mint : SLColors.navy,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  Widget _resultStatTile(String label, String val) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Text(val, style: const TextStyle(color: SLColors.navy, fontSize: 16, fontWeight: FontWeight.w900)),
              Text(label, style: const TextStyle(color: SLColors.textMuted, fontSize: 11, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );

  Widget _buildLeaderboardCard() {
    final myName = (widget.profile?['displayName']?.toString() ?? 'Kamu').split(' ').first;
    final myXp = (widget.profile?['xp'] as num?)?.toInt() ?? 280;
    final myLower = myName.toLowerCase();
    final mockPool = [
      (name: 'Raka Pratama', level: _level, score: myXp + 180, isMe: false),
      (name: 'Nadia Putri', level: _level, score: (myXp + 45).clamp(140, 9999), isMe: false),
      (name: 'Dimas Aditya', level: _level, score: (myXp - 35).clamp(90, 9999), isMe: false),
      (name: 'Safa Aulia', level: _level, score: (myXp - 80).clamp(60, 9999), isMe: false),
      (name: 'Bima Mahendra', level: _level, score: (myXp + 95).clamp(120, 9999), isMe: false),
    ].where((m) => m.name.split(' ').first.toLowerCase() != myLower).take(4).toList();
    final entries = [
      ...mockPool,
      (name: myName, level: _level, score: myXp, isMe: true),
    ]..sort((a, b) => b.score.compareTo(a.score));

    final myRank = entries.indexWhere((e) => e.isMe) + 1;
    final top1 = entries[0];
    final top2 = entries[1];
    final top3 = entries[2];
    final rest = entries.skip(3).toList();

    Widget podiumCol(dynamic entry, int rank, double height, Color badgeBg) {
      return Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (rank == 1)
              const Padding(
                padding: EdgeInsets.only(bottom: 3),
                child: Icon(Icons.workspace_premium_rounded, color: SLColors.lime, size: 22),
              ),
            CircleAvatar(
              radius: rank == 1 ? 24 : 20,
              backgroundColor: entry.isMe ? SLColors.lime : Colors.white,
              child: Text(
                entry.name.substring(0, 1).toUpperCase(),
                style: TextStyle(
                  color: SLColors.navy,
                  fontSize: rank == 1 ? 16 : 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              entry.isMe ? '${entry.name} (Kamu)' : entry.name.split(' ').first,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${entry.score} XP',
                style: const TextStyle(color: SLColors.lime, fontSize: 10, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: height,
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              ),
              alignment: Alignment.center,
              child: Text(
                '$rank',
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: SLColors.border),
      ),
      child: Column(
        children: [
          // Podium Top Section (Behance Reference Style in Ranu Colors)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [SLColors.navy, SLColors.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Klasemen Arena',
                      style: TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w800),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: SLColors.lime, borderRadius: BorderRadius.circular(999)),
                      child: Text(
                        'Divisi $_level',
                        style: const TextStyle(color: SLColors.navy, fontSize: 10.5, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: SLColors.lime, borderRadius: BorderRadius.circular(8)),
                        child: Text(
                          '#$myRank',
                          style: const TextStyle(color: SLColors.navy, fontSize: 12, fontWeight: FontWeight.w900),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          myRank <= 3
                              ? 'Kamu masuk 3 besar di Divisi $_level!'
                              : 'Kamu di peringkat #$myRank — mainkan ronde baru untuk naik ke podium!',
                          style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 162,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      podiumCol(top2, 2, 58, Colors.white.withValues(alpha: 0.22)),
                      podiumCol(top1, 1, 78, SLColors.skyBlue.withValues(alpha: 0.65)),
                      podiumCol(top3, 3, 44, Colors.white.withValues(alpha: 0.16)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Remaining Ranked Rows (#4, #5...)
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: List.generate(rest.length, (i) {
                final e = rest[i];
                final rank = i + 4;
                return Container(
                  margin: EdgeInsets.only(bottom: i == rest.length - 1 ? 0 : 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: e.isMe ? SLColors.lavender : SLColors.canvas,
                    borderRadius: BorderRadius.circular(14),
                    border: e.isMe ? Border.all(color: SLColors.primary.withValues(alpha: 0.4)) : null,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 24,
                        child: Text(
                          '#$rank',
                          style: const TextStyle(color: SLColors.navy, fontSize: 13, fontWeight: FontWeight.w900),
                        ),
                      ),
                      const SizedBox(width: 6),
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: e.isMe ? SLColors.primary : SLColors.iceBlue,
                        child: Text(
                          e.name.substring(0, 1).toUpperCase(),
                          style: TextStyle(
                            color: e.isMe ? Colors.white : SLColors.navy,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          e.isMe ? '${e.name} (Kamu)' : e.name,
                          style: const TextStyle(color: SLColors.navy, fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                      ),
                      Text(
                        '${e.score} XP',
                        style: const TextStyle(color: SLColors.primary, fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _playerBubble(String name, bool alive, Color bg) => Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: Border.all(color: SLColors.navy, width: 1.5),
            ),
            child: Icon(
              CupertinoIcons.person_fill,
              color: SLColors.navy,
              size: 22,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            name,
            style: const TextStyle(
              color: SLColors.navy,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
}
