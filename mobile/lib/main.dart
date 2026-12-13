import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'screens/ai_tutor_quiz_sheet.dart';
import 'screens/ai_vision_screen.dart';
import 'screens/arena_screen.dart';
import 'screens/campus_marketplace_screen.dart';
import 'screens/competitions_screen.dart';
import 'screens/learn_home_screen.dart';
import 'screens/learning_map_screen.dart';
import 'screens/login_screen.dart';
import 'screens/mind_map_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/personalize_sheet.dart';
import 'screens/profile_settings_screen.dart';
import 'screens/progress_screen.dart';
import 'screens/safe_space_screen.dart';
import 'screens/snap_friends_screen.dart';
import 'screens/study_tools_screen.dart';
import 'services/api_service.dart';
import 'theme/smart_learn_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await OpenSipilApi.initSession();
  runApp(const RuangTumbuhApp());
}

class RuangTumbuhApp extends StatefulWidget {
  const RuangTumbuhApp({super.key});

  @override
  State<RuangTumbuhApp> createState() => _RuangTumbuhAppState();
}

class _RuangTumbuhAppState extends State<RuangTumbuhApp> {
  bool _authenticated = OpenSipilApi.isLoggedIn;
  bool _needsOnboarding = false;
  int _initialTab = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ranu — Belajar · Berteman · Aman Bersama',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light().copyWith(
        scaffoldBackgroundColor: SLColors.canvas,
        colorScheme: const ColorScheme.light(
          primary: SLColors.skyBlueDeep,
          secondary: SLColors.skyBlue,
        ),
      ),
      home: _authenticated
          ? (_needsOnboarding
              ? OnboardingSetupScreen(
                  onCompleted: () => setState(() => _needsOnboarding = false),
                )
              : RuangTumbuhShell(
                  initialTab: _initialTab,
                  onLogout: () async {
                    await OpenSipilApi.logout();
                    if (mounted) {
                      setState(() {
                        _authenticated = false;
                        _needsOnboarding = false;
                      });
                    }
                  },
                ))
          : LoginScreen(
              onAuthenticated: ({int initialTab = 0, bool needsOnboarding = false}) {
                setState(() {
                  _initialTab = initialTab;
                  _needsOnboarding = needsOnboarding;
                  _authenticated = true;
                });
              },
            ),
    );
  }
}

class RuangTumbuhShell extends StatefulWidget {
  final int initialTab;
  final VoidCallback? onLogout;

  const RuangTumbuhShell({super.key, this.initialTab = 0, this.onLogout});

  @override
  State<RuangTumbuhShell> createState() => _RuangTumbuhShellState();
}

class _RuangTumbuhShellState extends State<RuangTumbuhShell> {
  // 0: Belajar, 1: Arena, 2: Lomba, 3: Progres, 4: Aman, 5: Profil & Settings, 6: Buddy AI Vision, 7: Teman & Snap Chat, 8: Peta Level, 9: Mind Map, 10: Kalender/Catatan/Resume
  late int _tab = widget.initialTab;
  int _prevTab = 0;
  int _studyToolTab = 0;
  bool _hubOpen = false;
  bool _inChatRoom = false;
  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _competitions = [];
  int _unreadSnaps = 0;
  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    _refresh();
    _syncTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      await OpenSipilApi.fetchPublicFeed();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  void _goToTab(int next, {int? studyToolTab}) {
    if (next == _tab && !_hubOpen && studyToolTab == null) return;
    setState(() {
      _prevTab = _tab;
      _tab = next;
      if (studyToolTab != null) _studyToolTab = studyToolTab;
      _hubOpen = false;
      _inChatRoom = false;
    });
  }

  Future<void> _refresh() async {
    try {
      final res = await Future.wait([
        OpenSipilApi.getYouthProfile(),
        OpenSipilApi.getCompetitions(),
        OpenSipilApi.getFriendsData(),
        OpenSipilApi.fetchPublicFeed(),
      ]);
      if (mounted) {
        final friendsData = res[2] as Map<String, dynamic>;
        setState(() {
          _profile = res[0] as Map<String, dynamic>;
          _competitions = res[1] as List<Map<String, dynamic>>;
          _unreadSnaps = int.tryParse('${friendsData['totalUnread'] ?? 0}') ?? 0;
        });
      }
    } catch (_) {}
  }

  void _openQuiz([String mode = 'skill_english', int? mapLevelNumber]) {
    final edu = _profile?['educationLevel']?.toString() ?? 'SMP';
    final major = _profile?['majorTrack']?.toString() ?? 'Umum';
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => InteractiveQuizSheet(
          initialMode: mode,
          educationLevel: edu,
          majorTrack: major,
          mapLevelNumber: mapLevelNumber,
          onXpEarned: _refresh,
        ),
      ),
    );
  }

  void _openPersonalize() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PersonalizeSheet(
        profile: _profile,
        onSaved: _refresh,
        onLogout: widget.onLogout,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final edu = _profile?['educationLevel']?.toString() ?? 'SMP';
    final forward = _tab >= _prevTab;

    final Widget page = switch (_tab) {
      1 => ArenaScreen(
          profile: _profile,
          onRewardEarned: _refresh,
        ),
      2 => CompetitionsScreen(
          competitions: _competitions,
          userLevel: edu,
          onRefresh: _refresh,
        ),
      3 => ProgressScreen(
          profile: _profile,
          onOpenQuiz: _openQuiz,
        ),
      4 => SafeSpaceScreen(
          profile: _profile,
          onQuickExitToStudy: () => _goToTab(0),
        ),
      5 => ProfileSettingsScreen(
          profile: _profile,
          onOpenPersonalize: _openPersonalize,
          onRefresh: _refresh,
          onGoToProgress: () => _goToTab(3),
          onGoToFriends: () => _goToTab(7),
          onGoToSafeSpace: () => _goToTab(4),
          onLogout: widget.onLogout,
        ),
      6 => AiVisionScreen(
          profile: _profile,
          onXpEarned: _refresh,
        ),
      7 => SnapFriendsScreen(
          profile: _profile,
          onChallengeArena: () => _goToTab(1),
          onChatRoomChanged: (open) {
            if (_inChatRoom != open) setState(() => _inChatRoom = open);
          },
        ),
      8 => LearningMapScreen(
          profile: _profile,
          onStartLevel: (mode, {int? mapLevelNumber}) => _openQuiz(mode, mapLevelNumber),
        ),
      9 => MindMapScreen(
          onXpEarned: _refresh,
        ),
      10 => StudyToolsScreen(
          profile: _profile,
          competitions: _competitions,
          initialToolTab: _studyToolTab,
          onXpEarned: _refresh,
        ),
      11 => CampusMarketplaceScreen(
          profile: _profile,
          onRefresh: _refresh,
        ),
      _ => LearnHomeScreen(
          profile: _profile,
          competitions: _competitions,
          onRefresh: _refresh,
          onOpenQuiz: _openQuiz,
          onOpenPersonalize: _openPersonalize,
          onGoToArena: () => _goToTab(1),
          onGoToCompetitions: () => _goToTab(2),
          onGoToProgress: () => _goToTab(3),
          onGoToSafeSpace: () => _goToTab(4),
          onGoToAiVision: () => _goToTab(6),
          onGoToFriends: () => _goToTab(7),
          onGoToMap: () => _goToTab(8),
          onGoToMindMap: () => _goToTab(9),
          onGoToTools: (toolIdx) => _goToTab(10, studyToolTab: toolIdx),
          onGoToCampus: () => _goToTab(11),
        ),
    };

    final subHeaderTitle = switch (_tab) {
      1 => 'Arena Game',
      2 => 'Info Lomba & Course',
      3 => 'Progres & Analitik',
      6 => 'Buddy AI Vision',
      7 => _inChatRoom ? null : 'Teman & Komunitas',
      8 => 'Peta Level',
      9 => 'Mind Map AI',
      10 => 'Kalender, Note & Resume',
      11 => 'Kelas, Seminar & Donasi',
      _ => null,
    };

    final Widget wrappedPage = subHeaderTitle == null
        ? page
        : Column(
            children: [
              SubPageHeader(
                title: subHeaderTitle,
                onBack: () => _goToTab(0),
              ),
              Expanded(child: page),
            ],
          );

    final showBottomNav = _tab == 0 || _tab == 5 || _hubOpen;
    final maintenanceOn = OpenSipilApi.systemConfig['maintenanceMode'] == true;
    final maintenanceMsg = OpenSipilApi.systemConfig['maintenanceMessage']?.toString() ??
        'Ranu sedang dalam pemeliharaan sistem terjadwal.';

    if (maintenanceOn && _tab != 4) {
      return SmartLearnStage(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CharacterArt(assetPath: 'assets/images/garda.png', size: 96),
                const SizedBox(height: 16),
                const Text(
                  'Pemeliharaan Sistem Ranu',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: SLColors.navy,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  maintenanceMsg,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: SLColors.textMuted, fontSize: 13.5),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () => _goToTab(4),
                    icon: const Icon(Icons.verified_user_rounded, size: 18),
                    label: const Text('Buka Ruang Aman Darurat (SAPA 129)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SLColors.danger,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SmartLearnStage(
      bottomNav: showBottomNav ? _threeButtonHubDock() : null,
      child: Stack(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final isIncoming = child.key == ValueKey(_tab);
              final beginOffset = isIncoming
                  ? Offset(forward ? 0.12 : -0.12, 0.0)
                  : Offset(forward ? -0.08 : 0.08, 0.0);
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: beginOffset,
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: KeyedSubtree(key: ValueKey(_tab), child: wrappedPage),
          ),

          // Hub Launcher Overlay when center button is clicked
          if (_hubOpen)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _hubOpen = false),
                child: Container(
                  color: SLColors.navy.withValues(alpha: 0.28),
                  alignment: Alignment.bottomCenter,
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 96),
                  child: GestureDetector(
                    onTap: () {},
                    child: _hubMenuCard(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _hubMenuCard() {
    final allItems = [
      (
        key: 'arenaGame',
        tab: 1,
        title: 'Arena Game',
        sub: 'Battle Royale & Kata',
        bg: SLColors.cream,
        art: 'assets/images/ranu.png',
        icon: Icons.sports_esports_rounded,
        badge: null,
      ),
      (
        key: 'competitions',
        tab: 2,
        title: 'Info Lomba & Course',
        sub: 'Poster, Lomba & Kelas',
        bg: SLColors.iceBlue,
        art: 'assets/images/naya_trophy.png',
        icon: Icons.emoji_events_rounded,
        badge: OpenSipilApi.campusPrograms.isNotEmpty
            ? '${OpenSipilApi.campusPrograms.length} Course'
            : null,
      ),
      (
        key: 'friendsRadar',
        tab: 7,
        title: 'Teman & Chat',
        sub: 'Radar sekitar',
        bg: SLColors.mintSoft,
        art: null,
        icon: Icons.forum_rounded,
        badge: _unreadSnaps > 0 ? '$_unreadSnaps Baru' : null,
      ),
      (
        key: 'safeSpace',
        tab: 4,
        title: 'Ruang Aman',
        sub: 'Advokasi BEM & PPA',
        bg: SLColors.blush,
        art: 'assets/images/garda.png',
        icon: Icons.verified_user_rounded,
        badge: null,
      ),
    ];
    final items = allItems
        .where((it) => OpenSipilApi.isFeatureEnabled(it.key))
        .toList();

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.92, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: SLColors.border),
          boxShadow: [
            BoxShadow(
              color: SLColors.navy.withValues(alpha: 0.16),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Row(
              children: [
                const Text(
                  'Jelajahi Fitur Ranu',
                  style: TextStyle(
                    color: SLColors.navy,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Semantics(
                  button: true,
                  label: 'Tutup menu fitur',
                  child: InkWell(
                    onTap: () => setState(() => _hubOpen = false),
                    borderRadius: BorderRadius.circular(999),
                    child: const SizedBox(
                      width: 36,
                      height: 36,
                      child: Icon(Icons.close_rounded, color: SLColors.textMuted, size: 22),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.75,
              children: items.map((it) {
                final active = _tab == it.tab;
                return SpringBounce(
                  onTap: () => _goToTab(it.tab),
                  child: Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: it.bg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: active ? SLColors.navy : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        if (it.art != null)
                          CharacterArt(assetPath: it.art!, size: 42)
                        else
                          Container(
                            width: 38,
                            height: 38,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(it.icon, color: SLColors.navy, size: 19),
                          ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                it.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: SLColors.navy,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                it.badge ?? it.sub,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: it.badge != null ? SLColors.navy : SLColors.textMuted,
                                  fontSize: 10,
                                  fontWeight: it.badge != null ? FontWeight.w800 : FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            ],
          ),
        ),
      ),
    );
  }

  /// Expandable Center Launcher: collapses to ONLY the center button, expands on tap to reveal Belajar | Close | Profil + Hub Menu above
  Widget _threeButtonHubDock() {
    final isHome = _tab == 0;
    final isProfile = _tab == 5;
    final isSubSection = _tab != 0 && _tab != 5;

    Widget sideNavItem({
      required bool active,
      required IconData icon,
      required String label,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: active ? SLColors.iceBlue : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 18,
                        color: active ? SLColors.navy : SLColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: TextStyle(
                          color: active ? SLColors.navy : SLColors.textMuted,
                          fontSize: 12,
                          fontWeight: active ? FontWeight.w800 : FontWeight.w600,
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
    }

    final centerButton = Semantics(
      button: true,
      label: _hubOpen ? 'Tutup menu fitur' : 'Buka menu fitur',
      child: SpringBounce(
        onTap: () => setState(() => _hubOpen = !_hubOpen),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _hubOpen || isSubSection
                  ? const [SLColors.primary, SLColors.skyBlue]
                  : const [SLColors.navy, SLColors.primary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: SLColors.navy.withValues(alpha: 0.28),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedRotation(
                turns: _hubOpen ? 0.125 : 0.0,
                duration: const Duration(milliseconds: 220),
                child: Icon(
                  _hubOpen ? Icons.close_rounded : Icons.grid_view_rounded,
                  size: 23,
                  color: _hubOpen ? Colors.white : SLColors.lime,
                ),
              ),
              if (_unreadSnaps > 0 && !_hubOpen)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: SLColors.danger,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return Center(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutQuart,
        width: _hubOpen ? 348 : 60,
        height: _hubOpen ? 68 : 60,
        padding: EdgeInsets.symmetric(horizontal: _hubOpen ? 12 : 0, vertical: _hubOpen ? 6 : 0),
        decoration: BoxDecoration(
          color: _hubOpen ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: _hubOpen ? Border.all(color: SLColors.border) : null,
          boxShadow: _hubOpen
              ? [
                  BoxShadow(
                    color: SLColors.navy.withValues(alpha: 0.14),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final showSides = _hubOpen && constraints.maxWidth >= 290;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (showSides) ...[
                  sideNavItem(
                    active: isHome,
                    icon: CupertinoIcons.house_fill,
                    label: 'Belajar',
                    onTap: () => _goToTab(0),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: centerButton,
                  ),
                  sideNavItem(
                    active: isProfile,
                    icon: CupertinoIcons.person_crop_circle_fill,
                    label: 'Profil',
                    onTap: () => _goToTab(5),
                  ),
                ] else
                  centerButton,
              ],
            );
          },
        ),
      ),
    );
  }
}
