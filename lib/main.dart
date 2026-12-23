import 'dart:async';
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'providers/game_state.dart';
import 'providers/match_state.dart';
import 'screens/auth_screen.dart';
import 'screens/community_screen.dart';
import 'screens/home_screen.dart';
import 'screens/more_screen.dart';
import 'screens/placement_screen.dart';
import 'screens/practice_screen.dart';
import 'services/analytics_service.dart';
import 'services/app_i18n.dart';
import 'services/audio_service.dart';
import 'services/purchases_service.dart';
import 'theme/ludi_theme.dart';

bool firebaseAvailable = false;

Future<void>? _purchasesInitFuture;
Future<void>? _audioInitFuture;

Future<void> _initFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseAvailable = true;
  } catch (_) {
    // Firebase optional in local/dev until config is added.
  }
}

/// Runs non-critical services right after [runApp] so cold start hits Frame 1
/// immediately without blocking on analytics, audio prefs, or match rooms.
void _initDeferredServices({
  required GameState gameState,
  required MatchState matchState,
  required String langKey,
}) {
  _purchasesInitFuture = PurchasesService.init().catchError((_) {});
  _audioInitFuture = AudioService().init().catchError((_) {});

  unawaited(
    AnalyticsService.instance.init().then((_) {
      AnalyticsService.instance.log('app_open', {
        'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
      });
      if (gameState.stages.isEmpty) return;
      final currentStage = gameState.stages.firstWhere(
        (stage) => stage.isUnlocked && stage.progress < 1.0,
        orElse: () => gameState.stages.last,
      );
      unawaited(
        AnalyticsService.instance.setUserProperties(
          language: langKey,
          isPro: gameState.isPremium,
          stage: currentStage.id,
          streak: gameState.streak,
        ),
      );
    }).catchError((_) {}),
  );

  unawaited(
    matchState
        .load(isPremium: gameState.isPremium)
        .then((_) => matchState.loadRooms())
        .catchError((_) {}),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final gameState = GameState();
  late SharedPreferences sp;

  // Parallelize the minimal startup essentials before rendering Frame 1.
  await Future.wait<void>([
    _initFirebase(),
    SharedPreferences.getInstance().then((prefs) => sp = prefs),
    gameState.loadFromStorage(),
  ]);

  final storedLang = sp.getString('app_display_lang');
  final hasChosenLang = storedLang != null;
  final langKey = storedLang ?? 'en';
  AppI18n.set(langKey == 'zh' ? DisplayLang.zh : DisplayLang.en);

  final matchState = MatchState();
  final i18n = AppI18n();

  runApp(
    MahjongApp(
      gameState: gameState,
      matchState: matchState,
      i18n: i18n,
      initialLanguageChosen: hasChosenLang,
    ),
  );

  _initDeferredServices(
    gameState: gameState,
    matchState: matchState,
    langKey: langKey,
  );
}

class MahjongApp extends StatelessWidget {
  const MahjongApp({
    super.key,
    required this.gameState,
    required this.matchState,
    required this.i18n,
    this.initialLanguageChosen,
  });

  final GameState gameState;
  final MatchState matchState;
  final AppI18n i18n;
  final bool? initialLanguageChosen;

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
            home: AuthGate(initialLanguageChosen: initialLanguageChosen),
          );
        },
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, this.initialLanguageChosen});

  final bool? initialLanguageChosen;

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
      }
      unawaited(_syncPurchasesForUser(user, gameState));
    });
  }

  Future<void> _syncPurchasesForUser(User? user, GameState gameState) async {
    try {
      await (_purchasesInitFuture ?? PurchasesService.init());
      if (user != null) {
        await PurchasesService.login(user.uid);
        await PurchasesService.syncToGameState(gameState);
      } else {
        await PurchasesService.logout();
      }
    } catch (_) {
      // Purchases sync is non-critical; never crash auth flow.
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _LanguageGate(
      initialHasChosen: widget.initialLanguageChosen,
      child: const _AuthFlow(),
    );
  }
}

class _AuthFlow extends StatefulWidget {
  const _AuthFlow();

  @override
  State<_AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<_AuthFlow> {
  @override
  Widget build(BuildContext context) {
    if (!firebaseAvailable) {
      return const AuthScreen();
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
  const _LanguageGate({required this.child, this.initialHasChosen});

  final Widget child;
  final bool? initialHasChosen;

  @override
  State<_LanguageGate> createState() => _LanguageGateState();
}

class _LanguageGateState extends State<_LanguageGate> {
  bool? _hasChosen;

  @override
  void initState() {
    super.initState();
    _hasChosen = widget.initialHasChosen;
    if (_hasChosen == null) {
      _checkChosen();
    }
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
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    final logoCacheW = (110 * dpr).round().clamp(110, 320);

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
                              cacheWidth: logoCacheW,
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
  int _currentIndex = 0;
  final Set<int> _visitedTabs = <int>{0};
  bool? _syncedPremium;
  Timer? _warmAssetsTimer;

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
    // Start BGM once deferred audio preferences finish loading, and gently
    // warm only 2 lightweight icons after Frame 1 settles (never blocking boot).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_startBgmAfterInit());
      _warmAssetsTimer = Timer(const Duration(milliseconds: 650), () {
        unawaited(_precacheWarmHeroAssets());
      });
    });
  }

  @override
  void dispose() {
    _warmAssetsTimer?.cancel();
    super.dispose();
  }

  Future<void> _startBgmAfterInit() async {
    try {
      await (_audioInitFuture ?? AudioService().init());
      if (!mounted) return;
      await AudioService().startBgm();
    } catch (_) {
      // BGM is non-critical; never crash MainShell.
    }
  }

  Future<void> _precacheWarmHeroAssets() async {
    if (!mounted) return;
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    final warmTargets = <(String, int)>[
      ('assets/images/crown.png', (38 * dpr).round().clamp(48, 128)),
      ('assets/images/mascot_happy.png', (100 * dpr).round().clamp(96, 256)),
    ];
    for (final (path, cacheW) in warmTargets) {
      if (!mounted) return;
      try {
        await precacheImage(
          ResizeImage(AssetImage(path), width: cacheW),
          context,
        );
      } catch (_) {
        // Ignore missing/test asset preload failures cleanly.
      }
    }
  }

  void switchToTab(int index) {
    if (mounted && index != _currentIndex) {
      setState(() {
        _currentIndex = index;
        _visitedTabs.add(index);
      });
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

    final dockBar = Container(
      decoration: BoxDecoration(
        color: kIsWeb
            ? LudiColors.ivoryElevated.withAlpha(248)
            : LudiColors.ivoryElevated.withAlpha(236),
        border: const Border(
          top: BorderSide(color: LudiColors.warmBorder, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1F2B24).withAlpha(14),
            blurRadius: 14,
            offset: const Offset(0, -3),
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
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
    );

    return Scaffold(
      body: ValueListenableBuilder<int>(
        valueListenable: AppI18n.languageNotifier,
        builder: (context, lang, child) {
          // Lazily instantiate tabs 1-3 only on first tap so Frame 1 mounts
          // ONLY HomeScreen (zero eager Firestore leaderboard queries or
          // hidden tab trees at startup). Visited tabs remain alive inside
          // IndexedStack with TickerMode disabling off-screen animations.
          return IndexedStack(
            index: _currentIndex,
            children: [
              for (var i = 0; i < _screens.length; i++)
                if (_visitedTabs.contains(i))
                  TickerMode(
                    enabled: i == _currentIndex,
                    child: KeyedSubtree(
                      key: ValueKey('tab-$i-$lang'),
                      child: _screens[i],
                    ),
                  )
                else
                  const SizedBox.shrink(),
            ],
          );
        },
      ),
      bottomNavigationBar: RepaintBoundary(
        child: kIsWeb
            ? dockBar
            : ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: dockBar,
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
