import 'dart:async';
import 'dart:ui';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'providers/game_state.dart';
import 'providers/match_state.dart';
import 'services/analytics_service.dart';
import 'services/purchases_service.dart';
import 'services/app_i18n.dart';
import 'services/audio_service.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/community_screen.dart';
import 'screens/practice_screen.dart';
import 'screens/more_screen.dart';
import 'screens/placement_screen.dart';
import 'theme/ludi_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseAvailable = true;
  } catch (_) {
    // Firebase optional in local/dev until config is added.
  }
  await AnalyticsService.instance.init();
  AnalyticsService.instance.log('app_open', {
    'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
  });
  await PurchasesService.init();
  // Load audio preferences
  await AudioService().init();
  // Load display language preference
  final sp = await SharedPreferences.getInstance();
  final langKey = sp.getString('app_display_lang') ?? 'en';
  AppI18n.set(langKey == 'zh' ? DisplayLang.zh : DisplayLang.en);
  final gameState = GameState();
  await gameState.loadFromStorage();
  final currentStage = gameState.stages.firstWhere(
    (stage) => stage.isUnlocked && stage.progress < 1.0,
    orElse: () => gameState.stages.last,
  );
  await AnalyticsService.instance.setUserProperties(
    language: langKey,
    isPro: gameState.isPremium,
    stage: currentStage.id,
    streak: gameState.streak,
  );
  final matchState = MatchState();
  await matchState.load();
  await matchState.loadRooms();
  final i18n = AppI18n();
  runApp(MahjongApp(gameState: gameState, matchState: matchState, i18n: i18n));
}

bool firebaseAvailable = false;

class MahjongApp extends StatelessWidget {
  const MahjongApp({
    super.key,
    required this.gameState,
    required this.matchState,
    required this.i18n,
  });

  final GameState gameState;
  final MatchState matchState;
  final AppI18n i18n;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: gameState),
        ChangeNotifierProvider.value(value: matchState),
        ChangeNotifierProvider.value(value: i18n),
      ],
      child: ValueListenableBuilder<int>(
        valueListenable: AppI18n.languageNotifier,
        builder: (context, langVersion, _) {
          return MaterialApp(
            key: ValueKey('ludi-app-$langVersion'),
            title: 'Ludi',
            debugShowCheckedModeBanner: false,
            theme: LudiTheme.buildLightTheme(),
            home: const AuthGate(),
          );
        },
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<User?>? _authSub;

  @override
  void initState() {
    super.initState();
    if (!firebaseAvailable) return;
    final gameState = context.read<GameState>();
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        gameState.loadCloudProgress();
        PurchasesService.login(user.uid);
        PurchasesService.syncToGameState(gameState);
      } else {
        PurchasesService.logout();
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const _LanguageGate(child: _AuthFlow());
  }
}

class _AuthFlow extends StatefulWidget {
  const _AuthFlow();
  @override
  State<_AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<_AuthFlow> {
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    _checkLocal();
  }

  Future<void> _checkLocal() async {
    if (mounted) setState(() => _checked = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked) {
      return const Scaffold(
        backgroundColor: LudiColors.ivoryCanvas,
        body: Center(
          child: CircularProgressIndicator(color: LudiColors.jade),
        ),
      );
    }

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: LudiColors.ivoryCanvas,
            body: Center(
              child: CircularProgressIndicator(color: LudiColors.jade),
            ),
          );
        }
        if (snapshot.hasData && snapshot.data != null) {
          final user = snapshot.data!;
          final game = context.read<GameState>();
          final createdAt = user.metadata.creationTime;
          final freshAccount =
              createdAt != null &&
              DateTime.now().difference(createdAt) < const Duration(days: 2);
          if (freshAccount &&
              !game.placementDone &&
              game.completedLessons == 0) {
            return PlacementScreen(game: game, onDone: () => setState(() {}));
          }
          return const MainShell();
        }
        return const AuthScreen();
      },
    );
  }
}

class _LanguageGate extends StatefulWidget {
  const _LanguageGate({required this.child});
  final Widget child;
  @override
  State<_LanguageGate> createState() => _LanguageGateState();
}

class _LanguageGateState extends State<_LanguageGate> {
  bool? _hasChosen;
  @override
  void initState() {
    super.initState();
    _checkChosen();
  }

  Future<void> _checkChosen() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _hasChosen = p.getString('app_display_lang') != null);
    }
  }

  void _onLanguageSelected() {
    setState(() => _hasChosen = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_hasChosen == null) {
      return const Scaffold(
        backgroundColor: LudiColors.ivoryCanvas,
        body: Center(
          child: CircularProgressIndicator(color: LudiColors.jade),
        ),
      );
    }
    if (!_hasChosen!) {
      return _LanguageSelectScreen(onSelected: _onLanguageSelected);
    }
    return widget.child;
  }
}

class _LanguageSelectScreen extends StatelessWidget {
  const _LanguageSelectScreen({required this.onSelected});
  final VoidCallback onSelected;

  Future<void> _pick(BuildContext context, DisplayLang lang) async {
    AudioService().playTileClick();
    final p = await SharedPreferences.getInstance();
    await p.setString('app_display_lang', lang == DisplayLang.zh ? 'zh' : 'en');
    AppI18n.set(lang);
    AnalyticsService.instance.log('language_selected', {
      'language': lang == DisplayLang.zh ? 'zh' : 'en',
    });
    onSelected();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LudiColors.ivoryTop,
      body: Stack(
        children: [
          const LudiIvoryBackdrop(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 28,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 118,
                          height: 118,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: LudiColors.ivoryElevated,
                            border: Border.all(
                              color: LudiColors.jadeBorder,
                              width: 2.5,
                            ),
                            boxShadow: LudiShadows.elevated,
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/topbar_logo.png',
                              width: 110,
                              height: 110,
                              fit: BoxFit.cover,
                              filterQuality: FilterQuality.medium,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        AppI18n.t('auth.appName'),
                        textAlign: TextAlign.center,
                        style: ludiFont(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: LudiColors.jadeDeep,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        AppI18n.t('lang.title'),
                        textAlign: TextAlign.center,
                        style: ludiFont(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: LudiColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        AppI18n.t('lang.changeLater'),
                        textAlign: TextAlign.center,
                        style: LudiText.subtitle(color: LudiColors.inkMuted),
                      ),
                      const SizedBox(height: 28),
                      LudiCard(
                        bottomLip: true,
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _LanguageOptionButton(
                              tileMark: '中',
                              tileColor: LudiColors.jade,
                              tileBg: LudiColors.jadeTint,
                              label: AppI18n.t('lang.chinese'),
                              onTap: () => _pick(context, DisplayLang.zh),
                            ),
                            const SizedBox(height: 14),
                            _LanguageOptionButton(
                              tileMark: 'En',
                              tileColor: LudiColors.goldText,
                              tileBg: LudiColors.goldTint,
                              label: AppI18n.t('lang.english'),
                              onTap: () => _pick(context, DisplayLang.en),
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
        ],
      ),
    );
  }
}

class _LanguageOptionButton extends StatelessWidget {
  const _LanguageOptionButton({
    required this.tileMark,
    required this.tileColor,
    required this.tileBg,
    required this.label,
    required this.onTap,
  });

  final String tileMark;
  final Color tileColor;
  final Color tileBg;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Ludi3DButton.outlined(
      onPressed: onTap,
      height: 66,
      borderColor: LudiColors.jadeBorder,
      lipColor: LudiColors.jadeBorder,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tileBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: tileColor.withAlpha(70),
                width: 1.25,
              ),
            ),
            child: Text(
              tileMark,
              style: ludiFont(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: tileColor,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: ludiFont(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: LudiColors.ink,
              ),
            ),
          ),
          const Icon(
            Icons.arrow_forward_rounded,
            color: LudiColors.jade,
            size: 22,
          ),
        ],
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  static final mainShellKey = GlobalKey<_MainShellState>();

  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const List<String> _kPrecacheAssets = [
    'assets/images/logo.png',
    'assets/images/crown.png',
    'assets/images/mascot_happy.png',
    'assets/images/mascot_wink.png',
    'assets/images/mascot_excited.png',
    'assets/images/mascot_thinking.png',
    'assets/tiles/m1.png',
    'assets/tiles/p5.png',
    'assets/tiles/s1.png',
    'assets/tiles/red.png',
    'assets/tiles/green.png',
    'assets/tiles/east.png',
  ];

  int _currentIndex = 0;
  bool? _syncedPremium;

  final _screens = const [
    HomeScreen(),
    CommunityScreen(),
    PracticeScreen(),
    MoreScreen(),
  ];

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.screen('home');
    // Start BGM and warm up key UI assets after the first frame without
    // blocking startup. Every async call catches errors defensively.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AudioService().startBgm().catchError((_) {});
      _precacheKeyAssets();
    });
  }

  Future<void> _precacheKeyAssets() async {
    for (final path in _kPrecacheAssets) {
      if (!mounted) return;
      try {
        await precacheImage(AssetImage(path), context);
      } catch (_) {
        // Ignore missing/test asset preload failures cleanly.
      }
    }
  }

  void switchToTab(int index) {
    if (mounted && index != _currentIndex) {
      setState(() => _currentIndex = index);
      const names = ['home', 'community', 'practice', 'more'];
      if (index >= 0 && index < names.length) {
        AnalyticsService.instance.screen(names[index]);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = context.select<GameState, bool>((g) => g.isPremium);
    if (_syncedPremium != isPremium) {
      _syncedPremium = isPremium;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<MatchState>().updatePremium(isPremium);
      });
    }
    return Scaffold(
      body: ValueListenableBuilder<int>(
        valueListenable: AppI18n.languageNotifier,
        builder: (context, lang, child) {
          // IndexedStack keeps every tab's State alive across tab switches so
          // CommunityScreen's leaderboard Stream stays subscribed, while
          // TickerMode disables hidden tabs' animations to hold 60fps.
          return IndexedStack(
            index: _currentIndex,
            children: [
              for (var i = 0; i < _screens.length; i++)
                TickerMode(
                  enabled: i == _currentIndex,
                  child: KeyedSubtree(
                    key: ValueKey('tab-$i-$lang'),
                    child: _screens[i],
                  ),
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: RepaintBoundary(
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              decoration: BoxDecoration(
                color: LudiColors.ivoryElevated.withAlpha(240),
                border: const Border(
                  top: BorderSide(color: LudiColors.warmBorder, width: 1),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1F2B24).withAlpha(16),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _navItem(
                            0,
                            Icons.home_rounded,
                            Icons.home_outlined,
                            AppI18n.t('nav.home'),
                          ),
                          _navItem(
                            1,
                            Icons.people_rounded,
                            Icons.people_outline_rounded,
                            AppI18n.t('nav.community'),
                          ),
                          _navItem(
                            2,
                            Icons.school_rounded,
                            Icons.school_outlined,
                            AppI18n.t('nav.practice'),
                          ),
                          _navItem(
                            3,
                            Icons.more_horiz_rounded,
                            Icons.more_horiz_rounded,
                            AppI18n.t('nav.more'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(
    int index,
    IconData activeIcon,
    IconData inactiveIcon,
    String label,
  ) {
    final active = _currentIndex == index;
    return GestureDetector(
      onTap: () {
        AudioService().playClick();
        switchToTab(index);
      },
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 78,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(
                horizontal: active ? 18 : 14,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: active ? LudiColors.jadeTint : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                border: active
                    ? Border.all(
                        color: LudiColors.jadeBorder.withAlpha(180),
                        width: 1,
                      )
                    : null,
              ),
              child: Icon(
                active ? activeIcon : inactiveIcon,
                color: active ? LudiColors.jade : LudiColors.inkMuted,
                size: active ? 23.5 : 22.5,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ludiFont(
                fontSize: 11,
                fontWeight: active ? FontWeight.w900 : FontWeight.w600,
                color: active ? LudiColors.jadeDeep : LudiColors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
