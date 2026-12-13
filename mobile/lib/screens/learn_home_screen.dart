import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../data/curriculum_bank.dart';
import '../services/api_service.dart';
import '../theme/smart_learn_theme.dart';

class LearnHomeScreen extends StatefulWidget {
  final Map<String, dynamic>? profile;
  final List<Map<String, dynamic>> competitions;
  final VoidCallback onRefresh;
  final void Function(String mode) onOpenQuiz;
  final VoidCallback onOpenPersonalize;
  final VoidCallback onGoToArena;
  final VoidCallback onGoToCompetitions;
  final VoidCallback onGoToSafeSpace;
  final VoidCallback onGoToProgress;
  final VoidCallback? onGoToAiVision;
  final VoidCallback? onGoToFriends;
  final VoidCallback? onGoToMap;
  final VoidCallback? onGoToMindMap;
  final void Function(int toolTab)? onGoToTools;
  final VoidCallback? onGoToCampus;

  const LearnHomeScreen({
    super.key,
    required this.profile,
    required this.competitions,
    required this.onRefresh,
    required this.onOpenQuiz,
    required this.onOpenPersonalize,
    required this.onGoToArena,
    required this.onGoToCompetitions,
    required this.onGoToSafeSpace,
    required this.onGoToProgress,
    this.onGoToAiVision,
    this.onGoToFriends,
    this.onGoToMap,
    this.onGoToMindMap,
    this.onGoToTools,
    this.onGoToCampus,
  });

  @override
  State<LearnHomeScreen> createState() => _LearnHomeScreenState();
}

class _LearnHomeScreenState extends State<LearnHomeScreen> {
  int _buddyModeIndex = 0;
  Timer? _buddyTimer;

  @override
  void initState() {
    super.initState();
    _buddyTimer = Timer.periodic(const Duration(milliseconds: 4500), (_) {
      if (!mounted) return;
      setState(() {
        _buddyModeIndex = (_buddyModeIndex + 1) % _buddyModes.length;
      });
    });
  }

  @override
  void dispose() {
    _buddyTimer?.cancel();
    super.dispose();
  }

  static const _buddyModes = [
    (
      tag: 'AI Buddy Vision',
      title: 'Foto Soal & Tanya PR',
      subtitle: 'Jepret soal Matematika, IPA, atau Bahasa Inggris — dibahas langkah demi langkah.',
      cta: 'Buka AI Vision',
      charAsset: 'assets/images/buddy_idea.png',
      accent: SLColors.primary,
      bgTop: Color(0xFFEDE6FF),
      bgBottom: Color(0xFFF6F2FF),
      action: 'vision',
    ),
    (
      tag: 'Mind Map Kilat',
      title: 'Ubah Catatan Jadi Bagan',
      subtitle: 'Upload PDF atau foto catatan tanganmu jadi peta pikiran bercabang otomatis.',
      cta: 'Buat Mind Map',
      charAsset: 'assets/images/naya.png',
      accent: Color(0xFF0284C7),
      bgTop: Color(0xFFE0F2FE),
      bgBottom: Color(0xFFF0F9FF),
      action: 'mindmap',
    ),
    (
      tag: 'Latihan Adaptif',
      title: 'Siap UTS, UAS & OSN',
      subtitle: 'Soal terpersonalisasi sesuai jenjang dan jurusanmu biar makin percaya diri.',
      cta: 'Mulai Latihan',
      charAsset: 'assets/images/ranu_study.png',
      accent: Color(0xFF15803D),
      bgTop: Color(0xFFECFCCB),
      bgBottom: Color(0xFFF7FEE7),
      action: 'quiz',
    ),
    (
      tag: 'Ruang Aman',
      title: 'Butuh Teman Cerita?',
      subtitle: 'Garda & Safa siap mendengarkan dan menghubungkanmu dengan pendamping BEM.',
      cta: 'Buka Ruang Aman',
      charAsset: 'assets/images/safa.png',
      accent: Color(0xFFBE123C),
      bgTop: Color(0xFFFFE4E6),
      bgBottom: Color(0xFFFFF1F2),
      action: 'safe',
    ),
  ];

  Future<void> _toggleNotify(String courseId) async {
    await OpenSipilApi.updateYouthProfile(toggleNotifyCourseId: courseId);
    widget.onRefresh();
  }

  void _triggerBuddyAction(String action) {
    switch (action) {
      case 'mindmap':
        (widget.onGoToMindMap ?? () {})();
        break;
      case 'quiz':
        widget.onOpenQuiz('skill_major');
        break;
      case 'safe':
        widget.onGoToSafeSpace();
        break;
      default:
        (widget.onGoToAiVision ?? () {})();
    }
  }

  @override
  Widget build(BuildContext context) {
    final xp = (widget.profile?['xp'] as num?)?.toInt() ?? 280;
    final coins = (widget.profile?['coins'] as num?)?.toInt() ?? 120;
    final streak = (widget.profile?['streakDays'] as num?)?.toInt() ?? 6;
    final name = (widget.profile?['displayName']?.toString() ?? 'Pelajar').trim();
    final shortName = name.isEmpty ? 'Pelajar' : name.split(' ').first;
    final edu = widget.profile?['educationLevel']?.toString() ?? 'SMP';
    final gradeClass = widget.profile?['gradeClass']?.toString() ?? '';
    final major = widget.profile?['majorTrack']?.toString() ?? 'Umum';
    final avatarKey = widget.profile?['avatarKey']?.toString() ?? 'ranu';
    final notifySet = Set<String>.from((widget.profile?['notifyCourses'] as List?) ?? []);

    final courses = CurriculumBank.comingSoonCourses(edu, major);
    final mode = _buddyModes[_buddyModeIndex % _buddyModes.length];

    return RefreshIndicator(
      onRefresh: () async => widget.onRefresh(),
      color: SLColors.navy,
      child: ListView(
        padding: const EdgeInsets.only(top: 12, bottom: 72),
        children: [
          // 1. Top Header: Custom PP + Personalized Greeting + Streak & Coins
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Semantics(
                  button: true,
                  label: 'Ubah foto profil pelajar',
                  child: RanuUserAvatar(
                    customBytes: OpenSipilApi.customAvatarBytes,
                    avatarKey: avatarKey,
                    size: 50,
                    showEditBadge: true,
                    onTap: () => showRanuAvatarPickerSheet(
                      context: context,
                      currentAvatarKey: avatarKey,
                      onUpdated: () {
                        setState(() {});
                        widget.onRefresh();
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Halo, $shortName',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: SLColors.navy,
                                fontSize: 17.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Semantics(
                            button: true,
                            label: 'Ubah jenjang dan kelas pelajar',
                            child: InkWell(
                              onTap: widget.onOpenPersonalize,
                              borderRadius: BorderRadius.circular(999),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(minHeight: 48),
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: SLColors.lavender,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      gradeClass.isNotEmpty ? '$edu · $gradeClass' : edu,
                                      style: const TextStyle(
                                        color: SLColors.primary,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _headerStatPill(Icons.bolt_rounded, '$xp XP', SLColors.primary, SLColors.lavender),
                          _headerStatPill(Icons.monetization_on_rounded, '$coins Koin', const Color(0xFFD97706), SLColors.cream),
                          _headerStatPill(Icons.local_fire_department_rounded, '$streak Hari', const Color(0xFFF97316), const Color(0xFFFFEDD5)),
                          if ((int.tryParse('${OpenSipilApi.systemConfig['xpMultiplier'] ?? 1}') ?? 1) > 1)
                            _headerStatPill(
                              Icons.auto_awesome_rounded,
                              '${OpenSipilApi.systemConfig['xpMultiplier']}x XP',
                              const Color(0xFF15803D),
                              const Color(0xFFDCFCE7),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: 'Notifikasi pelajar',
                  child: GestureDetector(
                    onTap: () => _openNotificationsSheet(context, streak, xp),
                    child: Container(
                      width: 48,
                      height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: SLColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: SLColors.navy.withValues(alpha: 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Icon(Icons.notifications_none_rounded, size: 22, color: SLColors.navy),
                        Positioned(
                          right: 10,
                          top: 10,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: SLColors.danger,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 1.4),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (OpenSipilApi.systemConfig['announcementEnabled'] == true &&
              (OpenSipilApi.systemConfig['announcementTitle']?.toString() ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF5B3BFF), Color(0xFF8A6BFF)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: SLColors.lime,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        OpenSipilApi.systemConfig['announcementBadge']?.toString() ?? 'INFO',
                        style: const TextStyle(
                          color: SLColors.navy,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            OpenSipilApi.systemConfig['announcementTitle']?.toString() ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if ((OpenSipilApi.systemConfig['announcementBody']?.toString() ?? '').isNotEmpty)
                            Text(
                              OpenSipilApi.systemConfig['announcementBody']?.toString() ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 2. Dynamic Switchable AI Buddy Hero Card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [mode.bgTop, mode.bgBottom],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: mode.accent.withValues(alpha: 0.12),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    child: Column(
                      key: ValueKey(_buddyModeIndex),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                mode.tag,
                                style: TextStyle(
                                  color: mode.accent,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Row(
                              children: List.generate(_buddyModes.length, (idx) {
                                final active = idx == _buddyModeIndex;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  margin: const EdgeInsets.only(left: 4),
                                  width: active ? 16 : 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: active ? mode.accent : SLColors.navy.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                );
                              }),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    mode.title,
                                    style: const TextStyle(
                                      color: SLColors.navy,
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    mode.subtitle,
                                    style: const TextStyle(
                                      color: SLColors.textMuted,
                                      fontSize: 11.5,
                                      height: 1.35,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Semantics(
                                    button: true,
                                    label: mode.cta,
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => _triggerBuddyAction(mode.action),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(minHeight: 48),
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          widthFactor: 1.0,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: mode.accent,
                                              borderRadius: BorderRadius.circular(999),
                                            ),
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    mode.cta,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.w800,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 5),
                                                  const Icon(Icons.arrow_forward_rounded, size: 14, color: Colors.white),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            CharacterArt(
                              assetPath: mode.charAsset,
                              size: 86,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Test Skill Card with clean modern CTA Pill
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Test Skill: ${formatEduTrack(edu, major)}',
                                style: const TextStyle(
                                  color: SLColors.navy,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              const Text(
                                'Soal adaptif sesuai jenjang & jurusanmu',
                                style: TextStyle(color: SLColors.textMuted, fontSize: 11.5),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: SLColors.lime,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  '+60 XP & +30 Koin',
                                  style: TextStyle(
                                    color: SLColors.navy,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Semantics(
                          button: true,
                          label: 'Mulai Test Skill',
                          child: SpringBounce(
                            onTap: () => widget.onOpenQuiz('skill_major'),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 48),
                              alignment: Alignment.center,
                              color: Colors.transparent,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: SLColors.navy,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Mulai',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    SizedBox(width: 4),
                                    Icon(Icons.arrow_forward_rounded, size: 14, color: SLColors.lime),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Guided Daily Flow Row: Peta Level & Mind Map AI
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Expanded(
                  child: SpringBounce(
                    onTap: widget.onGoToMap ?? () {},
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: SLColors.lime.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: const Icon(Icons.route_rounded, size: 18, color: SLColors.navy),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Peta Level ${widget.profile?['mapLevel'] ?? 1}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: SLColors.navy, fontSize: 13, fontWeight: FontWeight.w800),
                                ),
                                const Text(
                                  'Misi harianmu',
                                  style: TextStyle(color: SLColors.textMuted, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SpringBounce(
                    onTap: widget.onGoToMindMap ?? () {},
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: SLColors.lavender,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: const Icon(Icons.account_tree_rounded, size: 18, color: SLColors.navy),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Mind Map AI',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: SLColors.navy, fontSize: 13, fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  'PDF ke bagan',
                                  style: TextStyle(color: SLColors.textMuted, fontSize: 11),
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
          ),
          const SizedBox(height: 18),

          // 3. Test Skill & Persiapan Ujian (UTS, UAS, Ujian Akhir / UTBK)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Test Skill & Ujian ($edu)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: SLColors.navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: widget.onGoToProgress,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Analitik',
                        style: TextStyle(
                          color: SLColors.skyBlue,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(Icons.arrow_forward_rounded, size: 14, color: SLColors.skyBlue),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            height: 216,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [
                _actionPastelCard(
                  bg: SLColors.lime,
                  icon: CupertinoIcons.textformat_abc,
                  tag: 'Test Skill',
                  title: 'English Skill\n($edu Level)',
                  sub: 'Vocabulary & Grammar',
                  art: 'assets/images/ranu.png',
                  onTap: () => widget.onOpenQuiz('skill_english'),
                ),
                const SizedBox(width: 12),
                _actionPastelCard(
                  bg: SLColors.lavender,
                  icon: CupertinoIcons.doc_checkmark_fill,
                  tag: 'Timer 90s',
                  title: 'Persiapan UTS\n& UAS Sekolah',
                  sub: 'Simulasi Soal $major',
                  art: 'assets/images/naya.png',
                  onTap: () => widget.onOpenQuiz('exam_uts'),
                ),
                const SizedBox(width: 12),
                _actionPastelCard(
                  bg: const Color(0xFFDCEBFF),
                  icon: CupertinoIcons.rosette,
                  tag: 'Ujian Akhir',
                  title: edu == 'SMA' ? 'Tryout UTBK\n& Ujian Akhir' : 'Ujian Akhir\n& Kenaikan',
                  sub: 'Tryout berwaktu + skor',
                  art: 'assets/images/buddy.png',
                  onTap: () => widget.onOpenQuiz('exam_final'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 4. Mini Game & Battle Royale Highlight Banner
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: SpringBounce(
              onTap: widget.onGoToArena,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SLColors.navy,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    const CharacterArt(
                      assetPath: 'assets/images/ranu.png',
                      size: 64,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.sports_esports_rounded, size: 14, color: SLColors.lime),
                              SizedBox(width: 5),
                              Text(
                                'Battle Royale & Mini Game',
                                style: TextStyle(
                                  color: SLColors.lime,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Duel kuis 4 pemain & cocokkan kosakata untuk panen XP!',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(CupertinoIcons.chevron_right, color: Colors.white, size: 16),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Quick Productivity Row: respects remote feature flags & prevents horizontal overflow
          if (OpenSipilApi.isFeatureEnabled('aiBuddyVision') ||
              OpenSipilApi.isFeatureEnabled('studyTools'))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  if (OpenSipilApi.isFeatureEnabled('aiBuddyVision')) ...[
                    _quickToolPill(
                      icon: Icons.auto_awesome_rounded,
                      label: 'AI Buddy',
                      bg: SLColors.lavender,
                      onTap: widget.onGoToAiVision ?? () {},
                    ),
                    if (OpenSipilApi.isFeatureEnabled('studyTools')) const SizedBox(width: 7),
                  ],
                  if (OpenSipilApi.isFeatureEnabled('studyTools')) ...[
                    _quickToolPill(
                      icon: Icons.calendar_month_rounded,
                      label: 'Kalender',
                      bg: SLColors.iceBlue,
                      onTap: () => widget.onGoToTools?.call(0),
                    ),
                    const SizedBox(width: 7),
                    _quickToolPill(
                      icon: Icons.note_alt_rounded,
                      label: 'Catatan',
                      bg: SLColors.cream,
                      onTap: () => widget.onGoToTools?.call(1),
                    ),
                    const SizedBox(width: 7),
                    _quickToolPill(
                      icon: Icons.summarize_rounded,
                      label: 'Resume',
                      bg: SLColors.mintSoft,
                      onTap: () => widget.onGoToTools?.call(2),
                    ),
                  ],
                ],
              ),
            ),
          // Ads Poster Carousel (diatur dari Dashboard Admin)
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Poster & Info Pilihan',
                  style: TextStyle(
                    color: SLColors.navy,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                GestureDetector(
                  onTap: widget.onGoToCompetitions,
                  child: const Text(
                    'Lihat Lomba & Course',
                    style: TextStyle(
                      color: SLColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 300,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              itemCount: OpenSipilApi.appAds.isNotEmpty ? OpenSipilApi.appAds.length : 3,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (_, idx) {
                final fallbackAds = [
                  {
                    'title': 'Bootcamp Coding & UTBK Mahasiswa ITB',
                    'subtitle': 'Kelas intensif akhir pekan bersama mentor kampus ITB.',
                    'badge': 'FEATURED',
                    'posterUrl': '',
                    'ctaLabel': 'Daftar Kelas',
                  },
                  {
                    'title': 'Olimpiade Sains & English Nasional 2026',
                    'subtitle': 'Gratis sertifikat nasional & peluang beasiswa pelajar.',
                    'badge': 'INFO LOMBA',
                    'posterUrl': '',
                    'ctaLabel': 'Cek Poster',
                  },
                  {
                    'title': 'Campus Expo & Beasiswa 2026',
                    'subtitle': 'Kenali PTN/PTS favorit bersama UGM × UI × ITB.',
                    'badge': 'CAMPUS EXPO',
                    'posterUrl': '',
                    'ctaLabel': 'Ikut Expo',
                  },
                ];
                final ad = OpenSipilApi.appAds.isNotEmpty
                    ? OpenSipilApi.appAds[idx]
                    : fallbackAds[idx % fallbackAds.length];
                final posterUrl = ad['posterUrl']?.toString().trim() ?? '';
                final title = ad['title']?.toString() ?? 'Info Ranu';
                final subtitle = ad['subtitle']?.toString() ?? '';
                final badge = ad['badge']?.toString() ?? 'POSTER';
                final ctaLabel = ad['ctaLabel']?.toString().trim().isNotEmpty == true
                    ? ad['ctaLabel'].toString()
                    : 'Lihat Detail';

                final posterAsset = idx % 3 == 0
                    ? 'assets/images/poster_bootcamp.jpg'
                    : idx % 3 == 1
                        ? 'assets/images/poster_olimpiade.jpg'
                        : 'assets/images/poster_seminar.jpg';

                Widget buildPosterImage() {
                  if (posterUrl.isNotEmpty) {
                    return Image.network(
                      posterUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Image.asset(
                        posterAsset,
                        fit: BoxFit.cover,
                      ),
                    );
                  }
                  return Image.asset(
                    posterAsset,
                    fit: BoxFit.cover,
                  );
                }

                return Semantics(
                  button: true,
                  label: title,
                  child: SpringBounce(
                    onTap: () {
                      showDialog<void>(
                        context: context,
                        builder: (ctx) => Dialog(
                          backgroundColor: Colors.transparent,
                          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 380),
                            child: SingleChildScrollView(
                              child: Container(
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AspectRatio(
                                      aspectRatio: 3 / 4,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          buildPosterImage(),
                                          Positioned(
                                            top: 10,
                                            right: 10,
                                            child: Semantics(
                                              button: true,
                                              label: 'Tutup pratinjau poster',
                                              child: GestureDetector(
                                                onTap: () => Navigator.of(ctx).pop(),
                                                child: Container(
                                                  width: 40,
                                                  height: 40,
                                                  decoration: BoxDecoration(
                                                    color: Colors.black.withValues(alpha: 0.55),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons.close_rounded,
                                                    color: Colors.white,
                                                    size: 20,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        style: const TextStyle(
                                          color: SLColors.navy,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      if (subtitle.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          subtitle,
                                          style: TextStyle(
                                            color: SLColors.navy.withValues(alpha: 0.7),
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 12),
                                      SizedBox(
                                        width: double.infinity,
                                        height: 46,
                                        child: ElevatedButton.icon(
                                          onPressed: () {
                                            Navigator.of(ctx).pop();
                                            widget.onGoToCompetitions();
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: SLColors.primary,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(14),
                                            ),
                                          ),
                                          icon: const Icon(Icons.open_in_new_rounded, size: 17),
                                          label: Text(
                                            ctaLabel,
                                            style: const TextStyle(fontWeight: FontWeight.w800),
                                          ),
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
                    ),
                    );
                  },
                    child: Container(
                      width: 224,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E164B),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: SLColors.primary.withValues(alpha: 0.16),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: SLColors.navy.withValues(alpha: 0.14),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          buildPosterImage(),
                          Positioned(
                            top: 10,
                            left: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: SLColors.lime,
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.22),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: Text(
                                badge,
                                style: const TextStyle(
                                  color: SLColors.navy,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.22),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    ctaLabel,
                                    style: const TextStyle(
                                      color: SLColors.navy,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.zoom_in_rounded,
                                    size: 13,
                                    color: SLColors.primary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),

          // 5. Video Course / Materi (Coming Soon — dengan tombol Ingatkan Saya!)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Course & Materi',
                  style: TextStyle(
                    color: SLColors.navy,
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: SLColors.cream,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Coming Soon',
                    style: TextStyle(
                      color: SLColors.flame,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          ...courses.asMap().entries.map((entry) {
            final idx = entry.key;
            final c = entry.value;
            final cid = 'course-$edu-$idx';
            final notified = notifySet.contains(cid);
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: SLColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: SLColors.iceBlue,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(CupertinoIcons.lock_fill, color: SLColors.navy, size: 17),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.title,
                            style: const TextStyle(
                              color: SLColors.navy,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${c.tag} · ${c.desc}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: SLColors.textMuted, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SpringBounce(
                      onTap: () => _toggleNotify(cid),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: notified ? SLColors.mintSoft : SLColors.canvas,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: notified ? SLColors.mint : SLColors.border,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              notified ? Icons.check_circle_rounded : Icons.notifications_active_rounded,
                              size: 13,
                              color: notified ? SLColors.mint : SLColors.navy,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              notified ? 'Diingatkan' : 'Ingatkan',
                              style: TextStyle(
                                color: notified ? SLColors.mint : SLColors.navy,
                                fontSize: 11,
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
            );
          }),
          const SizedBox(height: 8),

          // 6. Discreet Safe Help Banner -> BEM Kampus & SAPA 129
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: SpringBounce(
              onTap: widget.onGoToSafeSpace,
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: SLColors.blush,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        CupertinoIcons.heart_fill,
                        color: Color(0xFFE11D48),
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ada bullying, oknum sekolah, atau kekerasan di rumah?',
                            style: TextStyle(
                              color: SLColors.navy,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Lapor aman ke BEM Kampus terdekat → UPTD PPA / Polisi.',
                            style: TextStyle(color: SLColors.textMuted, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    const Icon(CupertinoIcons.chevron_right, size: 16, color: SLColors.navy),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openNotificationsSheet(BuildContext context, int streak, int xp) {
    final savedComps = widget.competitions.where((c) => c['bookmarked'] == true).length;
    final items = [
      (
        icon: Icons.local_fire_department_rounded,
        color: SLColors.flame,
        bg: const Color(0xFFFFEDD5),
        title: 'Jaga Streak $streak Hari!',
        sub: 'Selesaikan 1 Test Skill hari ini untuk menambah streak & XP.',
        onTap: () {
          Navigator.pop(context);
          widget.onOpenQuiz('skill_major');
        },
      ),
      (
        icon: Icons.calendar_month_rounded,
        color: SLColors.primary,
        bg: SLColors.lavender,
        title: 'Cek Jadwal Kalender & Catatan',
        sub: 'Sinkronkan pengingat belajarmu ke Google Calendar.',
        onTap: () {
          Navigator.pop(context);
          widget.onGoToTools?.call(0);
        },
      ),
      (
        icon: Icons.emoji_events_rounded,
        color: const Color(0xFFD97706),
        bg: SLColors.cream,
        title: savedComps > 0 ? '$savedComps Lomba Tersimpan' : 'Lomba Terbaru Tersedia',
        sub: 'Lihat poster lomba dan cek syarat pendaftaran sesuai jenjangmu.',
        onTap: () {
          Navigator.pop(context);
          widget.onGoToCompetitions();
        },
      ),
    ];

    showModalBottomSheet<void>(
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
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Notifikasi Belajar',
                        style: TextStyle(color: SLColors.navy, fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: SLColors.lavender, borderRadius: BorderRadius.circular(999)),
                      child: Text(
                        '$xp XP',
                        style: const TextStyle(color: SLColors.primary, fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: SLColors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...items.map(
                  (it) => GestureDetector(
                    onTap: it.onTap,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: SLColors.canvas,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: SLColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(color: it.bg, shape: BoxShape.circle),
                            child: Icon(it.icon, color: it.color, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  it.title,
                                  style: const TextStyle(color: SLColors.navy, fontSize: 13.5, fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  it.sub,
                                  style: const TextStyle(color: SLColors.textMuted, fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: SLColors.textMuted),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _quickToolPill({
    required IconData icon,
    required String label,
    required Color bg,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Semantics(
        button: true,
        label: 'Buka $label',
        child: SpringBounce(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white, width: 1.2),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 16, color: SLColors.navy),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    maxLines: 1,
                    style: const TextStyle(
                      color: SLColors.navy,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _headerStatPill(IconData icon, String text, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _actionPastelCard({
    required Color bg,
    required IconData icon,
    required String tag,
    required String title,
    required String sub,
    required String art,
    required VoidCallback onTap,
  }) {
    return SpringBounce(
      onTap: onTap,
      child: Container(
        width: 212,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -6,
              bottom: -6,
              child: CharacterArt(assetPath: art, size: 88),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: Icon(icon, size: 16, color: SLColors.navy),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        tag,
                        style: const TextStyle(
                          color: SLColors.navy,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 48),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: SLColors.navy,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.18,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        sub,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: SLColors.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Mulai',
                        style: TextStyle(
                          color: SLColors.navy,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 20,
                        height: 20,
                        decoration: const BoxDecoration(
                          color: SLColors.navy,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(CupertinoIcons.play_fill, color: Colors.white, size: 9),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
