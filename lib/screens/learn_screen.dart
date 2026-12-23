import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/game_state.dart';
import '../models/wrong_answer.dart';
import '../models/mahjong_data.dart';
import '../models/quiz_answer.dart';
import '../theme/ludi_theme.dart';
import '../widgets/mascot_widget.dart';
import '../widgets/mahjong_tile.dart';
import '../widgets/quiz/question_inputs.dart';
import '../widgets/quiz/tile_markers.dart';
import '../services/analytics_service.dart';
import '../services/audio_service.dart';
import '../services/app_i18n.dart';
import 'paywall_screen.dart';

String _bi(String en, String zh) => AppI18n.current == DisplayLang.zh ? zh : en;

/// ── LearnScreen ──
class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  String? _selectedStageId;
  final Map<String, GlobalKey> _stageKeys = {};
  final Map<String, GlobalKey> _lessonKeys = {};
  late final AudioService _audio;

  // Multi-choice selection state
  final Set<int> _selectedOptions = {};

  // Tile ordering state
  List<String> _shuffledOrderingTiles = [];
  bool _orderingSubmitted = false;

  // Fill-in-the-blank answer
  String _answerText = '';

  // Matching answers: left item -> chosen right item
  Map<String, String> _matches = {};

  // Lesson intro card (shown before the dialogue starts) — Gary 2026-11-24 D3a
  bool _showLessonIntro = false;
  DateTime? _lessonStartedAt;

  // Quiz feedback state
  bool? _feedbackCorrect;
  bool _feedbackActive = false;
  bool _feedbackLostHeart = false;
  int _feedbackStreak = 0;
  Set<String> _unlockedStagesBeforeAnswer = const {};

  // Press scale state
  int? _pressedOptionIndex;

  void _resetQuestionUiState() {
    _selectedOptions.clear();
    _answerText = '';
    _matches = {};
    _feedbackCorrect = null;
    _feedbackActive = false;
    _feedbackLostHeart = false;
    _feedbackStreak = 0;
    _shuffledOrderingTiles = [];
    _orderingSubmitted = false;
    _pressedOptionIndex = null;
  }

  /// Detect mascot expression from message text.
  MascotExpression _getMascotExpression(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('correct') ||
        lower.contains('well done') ||
        lower.contains('great') ||
        lower.contains('excellent') ||
        lower.contains('right') ||
        lower.contains('good')) {
      return MascotExpression.happy;
    }
    if (lower.contains('wrong') ||
        lower.contains('try again') ||
        lower.contains('not quite') ||
        lower.contains('incorrect') ||
        lower.contains('no,')) {
      return MascotExpression.sad;
    }
    if (lower.contains('wow') ||
        lower.contains('amazing') ||
        lower.contains('incredible') ||
        lower.contains('unbelievable') ||
        lower.contains('fantastic')) {
      return MascotExpression.excited;
    }
    if (lower.contains('think') ||
        lower.contains('consider') ||
        lower.contains('strategy') ||
        lower.contains('analyze') ||
        lower.contains('plan')) {
      return MascotExpression.thinking;
    }
    if (lower.contains('proud') ||
        lower.contains('achievement') ||
        lower.contains('unlocked') ||
        lower.contains('congratulations') ||
        lower.contains('congrats')) {
      return MascotExpression.content;
    }
    return MascotExpression.happy;
  }

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.screen('learn');
    _audio = AudioService();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final game = context.read<GameState>();
      if (game.targetStageId != null) {
        _handleStageNavigation(game);
      }
    });
  }

  void _handleStageNavigation(GameState game) {
    final target = game.targetStageId;
    game.clearTargetStage();
    if (target == null) return;
    setState(() {
      _selectedStageId = target;
    });
    Future.delayed(const Duration(milliseconds: 100), () {
      final key = _stageKeys[target];
      if (key?.currentContext != null) {
        Scrollable.ensureVisible(
          key!.currentContext!,
          duration: const Duration(milliseconds: 400),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();

    if (game.showOnboarding) {
      return _buildOnboarding(game);
    }

    if (game.currentLessonId != null || game.isReviewMode) {
      return _buildLessonView(game);
    }

    return _buildStageList(game);
  }

  // ═══ Onboarding ═══
  Widget _buildOnboarding(GameState game) {
    return Scaffold(
      backgroundColor: LudiColors.ivoryCanvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: LudiCard(
                bottomLip: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MascotWidget(
                      expression: MascotExpression.happy,
                      size: 112,
                      framed: true,
                    ),
                    const SizedBox(height: 22),
                    Text(
                      _bi('Welcome to Ludi!', '歡迎來到 Ludi！'),
                      textAlign: TextAlign.center,
                      style: LudiText.heading(color: LudiColors.jadeDeep),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _bi(
                        "Learn board games step by step.\nI'm your panda guide!",
                        '一步一步學會香港麻雀。\n我是你的熊貓導師！',
                      ),
                      textAlign: TextAlign.center,
                      style: LudiText.subtitle(color: LudiColors.inkSecondary),
                    ),
                    const SizedBox(height: 28),
                    Ludi3DButton(
                      label: AppI18n.t('placement.startHere'),
                      onPressed: () => game.completeOnboarding(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ═══ Stage / Lesson List ═══
  Widget _buildStageList(GameState game) {
    final totalLessonCount = game.stages.fold(
      0,
      (sum, s) => sum + s.lessonCount,
    );
    return Scaffold(
      backgroundColor: LudiColors.ivoryCanvas,
      appBar: AppBar(
        backgroundColor: LudiColors.ivoryElevated,
        surfaceTintColor: Colors.transparent,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: LudiColors.warmBorder),
        ),
        title: Text(
          AppI18n.t('settings.learning'),
          style: ludiFont(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: LudiColors.jadeDeep,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: _buildHeartsIndicator(
                game,
                onTap: !game.canStartLesson
                    ? () => _showOutOfHeartsSheet(game)
                    : null,
              ),
            ),
          ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _bi('Choose Your Lesson', '選擇課程'),
                  style: LudiText.heading(color: LudiColors.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  _bi(
                    '${game.completedLessons} / $totalLessonCount lessons completed',
                    '已完成 ${game.completedLessons} / $totalLessonCount 課',
                  ),
                  style: LudiText.subtitle(color: LudiColors.inkMuted),
                ),
                const SizedBox(height: 18),
                if (_selectedStageId == null)
                  ..._buildStageCards(game)
                else
                  ..._buildLessonCards(game),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildStageCards(GameState game) {
    return game.stages.asMap().entries.map((entry) {
      final stageIdx = entry.key;
      final stage = entry.value;
      final key = _stageKeys.putIfAbsent(stage.id, () => GlobalKey());
      final prevStage = stageIdx > 0 ? game.stages[stageIdx - 1] : null;
      final prevCompleted = prevStage?.completedLessons ?? 0;
      final prevTotal = prevStage?.lessonCount ?? 0;
      final prevFullyDone = prevTotal > 0 && prevCompleted >= prevTotal;
      final unlockProgress = prevTotal > 0
          ? (prevCompleted / prevTotal).clamp(0.0, 1.0).toDouble()
          : 0.0;
      final inProgress =
          stage.isUnlocked &&
          stage.completedLessons > 0 &&
          stage.completedLessons < stage.lessonCount;

      return Padding(
        key: key,
        padding: const EdgeInsets.only(bottom: 12),
        child: GestureDetector(
          onTap: stage.isUnlocked
              ? () => setState(() => _selectedStageId = stage.id)
              : null,
          child: LudiCard(
            bottomLip: stage.isUnlocked,
            color: stage.isUnlocked
                ? LudiColors.ivoryElevated
                : LudiColors.ivorySurface,
            borderColor: inProgress
                ? LudiColors.jade
                : stage.isUnlocked
                ? LudiColors.warmBorder
                : LudiColors.divider,
            lipColor: inProgress
                ? LudiColors.jadeBorder
                : LudiColors.warmBorderStrong,
            padding: const EdgeInsets.all(15),
            borderRadius: 17,
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 56,
                  decoration: BoxDecoration(
                    color: stage.isUnlocked
                        ? LudiColors.ivoryCanvas
                        : const Color(0xFFECE7DB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: stage.isUnlocked
                          ? stage.color.withAlpha(140)
                          : const Color(0xFFD5CEBE),
                      width: 1.8,
                    ),
                    boxShadow: stage.isUnlocked
                        ? [
                            BoxShadow(
                              color: stage.color.withAlpha(24),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: stage.progress >= 1.0
                        ? Image.asset(
                            'assets/images/crown.png',
                            width: 24,
                            height: 24,
                            fit: BoxFit.contain,
                          )
                        : Icon(
                            stage.icon,
                            color: stage.isUnlocked
                                ? stage.color
                                : const Color(0xFFA8A08E),
                            size: 22,
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stage.localizedTitle,
                        style: ludiFont(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: stage.isUnlocked
                              ? LudiColors.ink
                              : LudiColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        stage.localizedSubtitle,
                        style: ludiFont(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: stage.isUnlocked
                              ? LudiColors.inkSecondary
                              : LudiColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (stage.isUnlocked && stage.progress >= 1.0)
                      LudiBadge(
                        label: _bi('Cleared', '已通關'),
                        icon: Icons.workspace_premium_rounded,
                        backgroundColor: LudiColors.goldTint,
                        foregroundColor: LudiColors.goldText,
                        borderColor: LudiColors.goldBorder,
                      )
                    else if (stage.isUnlocked) ...[
                      Text(
                        '${stage.completedLessons}/${stage.lessonCount}',
                        style: ludiFont(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: stage.color,
                        ),
                      ),
                    ] else ...[
                      const Icon(
                        Icons.lock_rounded,
                        size: 18,
                        color: LudiColors.inkMuted,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        prevTotal > 0 ? '$prevCompleted/$prevTotal' : '',
                        style: ludiFont(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: LudiColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: 56,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: unlockProgress,
                            minHeight: 4,
                            backgroundColor: LudiColors.warmBorder,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              prevFullyDone
                                  ? LudiColors.jade
                                  : LudiColors.gold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (stage.isUnlocked) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: stage.color,
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildLessonCards(GameState game) {
    final stage = game.stages.firstWhere(
      (s) => s.id == _selectedStageId,
      orElse: () => game.stages.first,
    );
    final lessons = game.allLessons
        .where((l) => l.stageId == _selectedStageId)
        .toList();
    lessons.sort((a, b) => a.id.compareTo(b.id));

    return [
      GestureDetector(
        onTap: () => setState(() => _selectedStageId = null),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: stage.color.withAlpha(24),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 14,
                  color: stage.color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  stage.localizedTitle,
                  style: ludiFont(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: stage.color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ...lessons.map((lesson) {
        final key = _lessonKeys.putIfAbsent(lesson.id, () => GlobalKey());
        final completed = game.isLessonCompleted(lesson.id);
        final unlocked = game.isLessonUnlocked(lesson.id);
        final bestAccuracy = game.getLessonBestAccuracy(lesson.id);
        // Gary 2026-11-24 (D2a): a crown means a perfect run, check means done.
        final crowned = completed && bestAccuracy >= 100;
        final isCurrent = game.lastLessonId == lesson.id && !completed;

        return Padding(
          key: key,
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: unlocked ? () => _openLesson(game, lesson.id) : null,
            child: LudiCard(
              bottomLip: unlocked,
              color: isCurrent
                  ? LudiColors.jadeTint
                  : unlocked
                  ? LudiColors.ivoryElevated
                  : LudiColors.ivorySurface,
              borderColor: isCurrent
                  ? LudiColors.jade
                  : unlocked
                  ? LudiColors.warmBorder
                  : LudiColors.divider,
              lipColor: isCurrent
                  ? LudiColors.jadeBorder
                  : LudiColors.warmBorderStrong,
              padding: const EdgeInsets.all(14),
              borderRadius: 15,
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: completed
                          ? (crowned ? LudiColors.gold : LudiColors.jade)
                          : isCurrent
                          ? LudiColors.jadeBright
                          : unlocked
                          ? LudiColors.jadeTint
                          : Colors.transparent,
                      border: !completed && !isCurrent && unlocked
                          ? Border.all(color: LudiColors.jade, width: 2)
                          : null,
                    ),
                    child: Center(
                      child: completed
                          ? Icon(
                              crowned
                                  ? Icons.workspace_premium_rounded
                                  : Icons.check_rounded,
                              color: Colors.white,
                              size: crowned ? 20 : 18,
                            )
                          : isCurrent
                          ? const Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 20,
                            )
                          : !unlocked
                          ? const Icon(
                              Icons.lock_rounded,
                              size: 16,
                              color: LudiColors.inkMuted,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lesson.localizedTitle,
                          style: ludiFont(
                            fontSize: 14.5,
                            fontWeight: unlocked
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: completed
                                ? LudiColors.inkSecondary
                                : unlocked
                                ? LudiColors.ink
                                : LudiColors.inkMuted,
                            decoration: completed
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        if (!unlocked) ...[
                          const SizedBox(height: 2),
                          Text(
                            game.getUnlockConditionText(lesson.id),
                            style: ludiFont(
                              fontSize: 11.5,
                              color: LudiColors.inkMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (completed)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: LudiColors.jade,
                      size: 20,
                    )
                  else if (unlocked)
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: LudiColors.inkMuted,
                      size: 20,
                    ),
                ],
              ),
            ),
          ),
        );
      }),
    ];
  }

  // ═══ Lesson Content View ═══
  Widget _buildLessonView(GameState game) {
    final lesson = game.currentLesson;
    if (lesson == null && !game.isReviewMode) return const SizedBox.shrink();

    final titleText = game.isReviewMode
        ? AppI18n.t('practice.weaknessReview')
        : lesson!.localizedTitle;

    // Find stage color for subtle top accent
    Color stageColor = LudiColors.jade;
    if (lesson != null) {
      try {
        final stage = game.stages.firstWhere((s) => s.id == lesson.stageId);
        stageColor = stage.color;
      } catch (_) {}
    }

    final isCelebration =
        game.quizFinished &&
        !game.isReviewMode &&
        game.correctAnswers >= (game.currentQuestions.length / 2);

    return Scaffold(
      backgroundColor: LudiColors.ivoryCanvas,
      appBar: isCelebration
          ? null
          : AppBar(
              backgroundColor: LudiColors.ivoryElevated,
              surfaceTintColor: Colors.transparent,
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(height: 1, color: LudiColors.warmBorder),
              ),
              leading: IconButton(
                icon: const Icon(Icons.close_rounded, color: LudiColors.ink),
                onPressed: () {
                  setState(_resetQuestionUiState);
                  if (game.isReviewMode) {
                    game.exitReview();
                  }
                  game.clearLesson();
                },
              ),
              title: Text(
                titleText,
                style: ludiFont(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: LudiColors.jadeDeep,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Center(
                    child: game.isReviewMode
                        ? LudiBadge(
                            label: _bi('Free Review', '免費複習'),
                            icon: Icons.replay_rounded,
                            backgroundColor: LudiColors.goldTint,
                            foregroundColor: LudiColors.goldText,
                            borderColor: LudiColors.goldBorder,
                            fontSize: 11.5,
                          )
                        : _buildHeartsIndicator(game),
                  ),
                ),
              ],
            ),
      body: GestureDetector(
        // Gary 2026-11-24 (P1): the whole lesson body advances the dialogue,
        // not just the narrow dialogue column on the left.
        behavior: HitTestBehavior.opaque,
        onTap: _canAdvanceDialogue(game) ? () => _advanceDialogue(game) : null,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(LudiColors.ivoryCanvas, stageColor, 0.04)!,
                LudiColors.ivoryCanvas,
              ],
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: game.quizFinished
                    ? _buildQuizResult(game)
                    : game.showFailure
                    ? _buildFailureView(game)
                    : game.dialogueIndex < game.dialogue.length
                    ? (_showLessonIntro
                          ? _buildLessonIntro(game)
                          : _buildDialogueArea(game))
                    : _buildQuizArea(game),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Animated hearts indicator for LearnScreen AppBars ──
  Widget _buildHeartsIndicator(GameState game, {VoidCallback? onTap}) {
    return _AnimatedHeartsPill(
      hearts: game.hearts,
      maxHearts: game.maxHearts,
      isPremium: game.isPremium,
      onTap: onTap,
    );
  }

  /// Shown when a non-Pro user with 0 hearts taps a lesson card.
  Future<void> _showOutOfHeartsSheet(GameState game) async {
    _audio.playWrong();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final hasMistakes = game.wrongAnswerCount > 0;
        return SafeArea(
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                decoration: BoxDecoration(
                  color: LudiColors.ivoryElevated,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: LudiColors.warmBorder, width: 1.5),
                  boxShadow: LudiShadows.elevated,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: LudiColors.coralTint,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: LudiColors.coralBorder,
                            width: 2.2,
                          ),
                        ),
                        child: const Icon(
                          Icons.heart_broken_rounded,
                          color: LudiColors.coral,
                          size: 38,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _bi('No Hearts Left', '愛心已用完'),
                        textAlign: TextAlign.center,
                        style: LudiText.heading(color: LudiColors.ink),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _bi(
                          'You need at least 1 heart to start a new lesson. Hearts refill daily, or review your mistakes for free!',
                          '開始新課程需要至少 1 顆愛心。愛心每日自動補充，你亦可免費複習錯題或升級 Pro 享無限愛心！',
                        ),
                        textAlign: TextAlign.center,
                        style: LudiText.subtitle(
                          color: LudiColors.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 22),
                      if (hasMistakes) ...[
                        Ludi3DButton(
                          label: _bi(
                            'Review Mistakes Free (${game.wrongAnswerCount})',
                            '免費複習錯題 (${game.wrongAnswerCount})',
                          ),
                          icon: Icons.replay_rounded,
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            setState(_resetQuestionUiState);
                            game.startWrongAnswerReview();
                          },
                        ),
                        const SizedBox(height: 10),
                      ],
                      Ludi3DButton.gold(
                        label: AppI18n.t('settings.upgradeToPro'),
                        icon: Icons.workspace_premium_rounded,
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PaywallScreen(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                        child: Text(
                          _bi('Maybe Later', '稍後再說'),
                          style: ludiFont(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: LudiColors.inkSecondary,
                          ),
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
    );
  }

  // ── Dialogue Area ──
  /// Opens a lesson and shows the intro card first (Gary 2026-11-24 D3a).
  /// Blocks starting when the learner has 0 hearts and is not Pro.
  void _openLesson(GameState game, String lessonId) {
    game.refreshDailyHearts();
    if (!game.canStartLesson) {
      _showOutOfHeartsSheet(game);
      return;
    }
    setState(() {
      _resetQuestionUiState();
      _showLessonIntro = true;
    });
    final started = game.loadLesson(lessonId);
    if (!started) {
      _showOutOfHeartsSheet(game);
      return;
    }
    _lessonStartedAt = DateTime.now();
    AnalyticsService.instance.log('lesson_start', {
      'lesson_id': lessonId,
      'stage_id': game.currentLesson?.stageId ?? '',
    });
  }

  /// True while the lesson is showing a dialogue step that can be advanced.
  bool _canAdvanceDialogue(GameState game) =>
      !_showLessonIntro &&
      !game.quizFinished &&
      !game.showFailure &&
      game.dialogueIndex < game.dialogue.length;

  void _advanceDialogue(GameState game) {
    if (game.quizFinished ||
        game.showFailure ||
        game.dialogueIndex >= game.dialogue.length) {
      return;
    }
    _audio.playTap();
    final advanced = game.advanceDialogue();
    if (!advanced) {
      game.startQuiz(game.currentQuestions);
    }
  }

  /// Mascot pose: keyword match wins, otherwise the poses rotate through the
  /// lesson so the teacher does not freeze on one face (Gary 2026-11-24 P2).
  MascotExpression _expressionFor(GameState game) {
    final text = game.dialogue[game.dialogueIndex].text.toLowerCase();
    final hasKeyword =
        text.contains('correct') ||
        text.contains('well done') ||
        text.contains('great') ||
        text.contains('excellent') ||
        text.contains('right') ||
        text.contains('good') ||
        text.contains('wrong') ||
        text.contains('try again') ||
        text.contains('not quite') ||
        text.contains('incorrect') ||
        text.contains('wow') ||
        text.contains('amazing') ||
        text.contains('think') ||
        text.contains('strategy') ||
        text.contains('proud') ||
        text.contains('congrat');
    if (hasKeyword) {
      return _getMascotExpression(game.dialogue[game.dialogueIndex].text);
    }
    const rotation = <MascotExpression>[
      MascotExpression.content,
      MascotExpression.thinking,
      MascotExpression.wink,
      MascotExpression.excited,
    ];
    return rotation[game.dialogueIndex % rotation.length];
  }

  /// Lesson intro card — shown before the dialogue so a lesson never starts
  /// by accident (Gary 2026-11-24 D3a).
  Widget _buildLessonIntro(GameState game) {
    final lesson = game.currentLesson;
    final title = lesson?.localizedTitle ?? '';
    final questionCount = game.currentQuestions.length;
    final lessonId = game.currentLessonId;
    final best = lessonId == null ? 0 : game.getLessonBestAccuracy(lessonId);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: LudiCard(
            bottomLip: true,
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
            borderRadius: 22,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MascotWidget(
                  size: MascotSize.medium.value,
                  expression: MascotExpression.content,
                  framed: true,
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: LudiText.heading(color: LudiColors.ink),
                ),
                const SizedBox(height: 8),
                LudiBadge(
                  label: _bi('$questionCount questions', '共 $questionCount 題'),
                  icon: Icons.quiz_outlined,
                  backgroundColor: LudiColors.ivorySurface,
                  foregroundColor: LudiColors.inkSecondary,
                  borderColor: LudiColors.warmBorder,
                ),
                if (best > 0) ...[
                  const SizedBox(height: 10),
                  LudiBadge(
                    label: _bi('Best so far: $best%', '最佳成績：$best%'),
                    icon: Icons.emoji_events_rounded,
                    backgroundColor: LudiColors.goldTint,
                    foregroundColor: LudiColors.goldText,
                    borderColor: LudiColors.goldBorder,
                  ),
                ],
                const SizedBox(height: 24),
                Ludi3DButton(
                  label: _bi('Start', '開始'),
                  icon: Icons.play_arrow_rounded,
                  onPressed: () => setState(() => _showLessonIntro = false),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    setState(() => _showLessonIntro = false);
                    game.startQuiz(game.currentQuestions);
                  },
                  child: Text(
                    _bi('Skip to Quiz', '略過導讀直接測驗'),
                    style: ludiFont(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: LudiColors.inkMuted,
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

  Widget _buildDialogueArea(GameState game) {
    final msg = game.dialogue[game.dialogueIndex];
    final isSpeaker = msg.speaker == 'mj';
    final expression = _expressionFor(game);
    final totalSteps = game.dialogue.length;
    final progress = totalSteps > 0
        ? ((game.dialogueIndex + 1) / totalSteps).clamp(0.0, 1.0)
        : 1.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              // Clean lesson dialogue progress bar
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 7,
                        backgroundColor: LudiColors.warmBorder,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          LudiColors.jade,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${game.dialogueIndex + 1} / $totalSteps',
                    style: ludiFont(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: LudiColors.inkSecondary,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              TweenAnimationBuilder<double>(
                key: ValueKey(game.dialogueIndex),
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) {
                  return Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, 20 * (1 - value)),
                      child: child,
                    ),
                  );
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSpeaker)
                      MascotWidget(
                        size: 108,
                        expression: expression,
                        framed: true,
                      )
                    else
                      Container(
                        width: 82,
                        height: 82,
                        decoration: BoxDecoration(
                          color: LudiColors.goldTint,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: LudiColors.goldBorder,
                            width: 2.5,
                          ),
                          boxShadow: LudiShadows.card,
                        ),
                        child: const Icon(
                          Icons.person_rounded,
                          color: LudiColors.goldText,
                          size: 40,
                        ),
                      ),
                    const SizedBox(height: 10),
                    LudiBadge(
                      label: isSpeaker
                          ? _bi('Ludi Sensei', 'Ludi 導師')
                          : AppI18n.t('room.you'),
                      backgroundColor: isSpeaker
                          ? LudiColors.jadeTint
                          : LudiColors.goldTint,
                      foregroundColor: isSpeaker
                          ? LudiColors.jadeDeep
                          : LudiColors.goldText,
                      borderColor: isSpeaker
                          ? LudiColors.jadeBorder
                          : LudiColors.goldBorder,
                    ),
                    const SizedBox(height: 12),
                    // Speech bubble pointer + elevated card
                    CustomPaint(
                      size: const Size(18, 9),
                      painter: _SpeechTailPainter(
                        fillColor: LudiColors.ivoryElevated,
                        borderColor: isSpeaker
                            ? LudiColors.jadeBorder
                            : LudiColors.goldBorder,
                      ),
                    ),
                    LudiCard(
                      bottomLip: true,
                      borderColor: isSpeaker
                          ? LudiColors.jadeBorder
                          : LudiColors.goldBorder,
                      lipColor: isSpeaker
                          ? LudiColors.jadeBorder
                          : LudiColors.goldBorder,
                      padding: const EdgeInsets.all(20),
                      borderRadius: 20,
                      child: _buildDialogueBubble(msg),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: LudiColors.ivoryElevated,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: LudiColors.warmBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _bi('Tap anywhere to continue', '輕觸畫面繼續'),
                      style: ludiFont(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: LudiColors.inkMuted,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.touch_app_rounded,
                      size: 14,
                      color: LudiColors.jade,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  /// Parse dialogue text, replacing {{tile_id}} markers with tile image widgets.
  List<InlineSpan> _parseDialogueText(String text) => parseTileMarkers(
    text,
    fontSize: 15.5,
    height: 1.55,
    color: LudiColors.ink,
    fontWeight: FontWeight.w600,
  );

  Widget _buildDialogueBubble(DialogueMessage msg) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(TextSpan(children: _parseDialogueText(msg.text))),
        if (msg.tileIds != null && msg.tileIds!.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: LudiColors.ivoryCanvas,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: LudiColors.warmBorder),
            ),
            child: Wrap(
              spacing: 4,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: msg.tileIds!
                  .map((id) => MahjongTile(tileId: id, size: 50))
                  .toList(),
            ),
          ),
        ],
      ],
    );
  }

  // ── Quiz Area ──
  /// Collects the answer state and callbacks every question widget needs.
  QuestionInputConfig _questionInputConfig(GameState game, QuizQuestion q) {
    return QuestionInputConfig(
      selected: _selectedOptions,
      orderingTiles: _shuffledOrderingTiles,
      answerText: _answerText,
      matches: _matches,
      feedbackActive: _feedbackActive,
      feedbackCorrect: _feedbackCorrect,
      pressedOption: _pressedOptionIndex,
      onOptionTap: (idx) => setState(() {
        if (q.type == QuizType.multiChoice) {
          if (!_selectedOptions.add(idx)) {
            _selectedOptions.remove(idx);
          }
        } else {
          _selectedOptions
            ..clear()
            ..add(idx);
        }
      }),
      onPressedOption: (idx) => setState(() => _pressedOptionIndex = idx),
      onReorder: (oldIndex, newIndex) => setState(() {
        final tile = _shuffledOrderingTiles.removeAt(oldIndex);
        _shuffledOrderingTiles.insert(newIndex, tile);
      }),
      onTextChanged: (value) => setState(() => _answerText = value),
      onMatch: (left, right) => setState(() => _matches[left] = right),
      onSubmit: () => _submitForType(game, q),
    );
  }

  /// Routes the submit to the handler that builds the right [QuizAnswer].
  void _submitForType(GameState game, QuizQuestion q) {
    switch (q.type) {
      case QuizType.tileOrdering:
        _submitTileOrdering(game, q);
        break;
      case QuizType.fillBlank:
        _submitFillBlank(game, q);
        break;
      case QuizType.matching:
        _submitMatching(game, q);
        break;
      case QuizType.singleChoice:
      case QuizType.multiChoice:
      case QuizType.tileSelection:
        _submitMultiChoice(game, q);
        break;
    }
  }

  Widget _buildQuestionTypeBadge(QuizType type) {
    final IconData icon;
    final String label;
    final Color bg;
    final Color fg;
    final Color border;

    switch (type) {
      case QuizType.fillBlank:
        icon = Icons.edit_note_rounded;
        label = _bi('Fill in the Blank', '填空題');
        bg = LudiColors.skyTint;
        fg = LudiColors.sky;
        border = LudiColors.sky.withAlpha(70);
      case QuizType.matching:
        icon = Icons.compare_arrows_rounded;
        label = _bi('Matching', '配對題');
        bg = LudiColors.goldTint;
        fg = LudiColors.goldText;
        border = LudiColors.goldBorder;
      case QuizType.singleChoice:
        icon = Icons.radio_button_checked_rounded;
        label = _bi('Single Choice', '單選題');
        bg = LudiColors.jadeTint;
        fg = LudiColors.jadeDeep;
        border = LudiColors.jadeBorder;
      case QuizType.multiChoice:
        icon = Icons.checklist_rounded;
        label = _bi('Multi-Select', '多選題');
        bg = LudiColors.plumTint;
        fg = LudiColors.plum;
        border = LudiColors.plum.withAlpha(70);
      case QuizType.tileSelection:
        icon = Icons.style_rounded;
        label = _bi('Tile Selection', '選牌題');
        bg = LudiColors.jadeTint;
        fg = LudiColors.jadeDeep;
        border = LudiColors.jadeBorder;
      case QuizType.tileOrdering:
        icon = Icons.swap_vert_rounded;
        label = _bi('Order Tiles', '排牌題');
        bg = LudiColors.emberTint;
        fg = LudiColors.ember;
        border = LudiColors.ember.withAlpha(70);
    }

    return LudiBadge(
      label: label,
      icon: icon,
      backgroundColor: bg,
      foregroundColor: fg,
      borderColor: border,
      fontSize: 11.5,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    );
  }

  MascotExpression _quizMascotExpression(GameState game) {
    if (_feedbackActive && _feedbackCorrect == true) {
      return game.consecutiveCorrect >= 3
          ? MascotExpression.excited
          : MascotExpression.happy;
    }
    if (_feedbackActive && _feedbackCorrect == false) {
      return MascotExpression.sad;
    }
    if (game.consecutiveCorrect >= 2) {
      return MascotExpression.wink;
    }
    return MascotExpression.thinking;
  }

  Widget _buildQuizArea(GameState game) {
    if (game.currentQuestions.isEmpty) return const SizedBox.shrink();

    final q = game.currentQuestions[game.currentQuestionIndex];
    final prompt = splitTrailingHand(q.question);
    final total = game.currentQuestions.length;
    final progress = total > 0
        ? ((game.currentQuestionIndex + 1) / total).clamp(0.0, 1.0)
        : 1.0;

    // Initialize shuffled tiles for ordering questions
    if (q.type == QuizType.tileOrdering &&
        _shuffledOrderingTiles.isEmpty &&
        !_orderingSubmitted) {
      final tiles = List<String>.from(q.tiles ?? []);
      tiles.shuffle(Random());
      _shuffledOrderingTiles = tiles;
    }

    final showStreakBadge = !game.isReviewMode && game.consecutiveCorrect >= 2;
    final isOutOfHeartsAfterWrong =
        _feedbackActive &&
        _feedbackCorrect == false &&
        !game.isPremium &&
        !game.isReviewMode &&
        game.hearts <= 0;

    return Column(
      children: [
        // Anchored top quiz progress bar + question counter + streak combo flame
        Container(
          width: double.infinity,
          color: LudiColors.ivoryCanvas,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                child: Row(
                  children: [
                    LudiBadge(
                      label: game.isReviewMode
                          ? _bi(
                              'Review ${game.currentQuestionIndex + 1} / $total',
                              '複習 ${game.currentQuestionIndex + 1} / $total',
                            )
                          : _bi(
                              'Question ${game.currentQuestionIndex + 1} / $total',
                              '第 ${game.currentQuestionIndex + 1} / $total 題',
                            ),
                      backgroundColor: LudiColors.jadeTint,
                      foregroundColor: LudiColors.jadeDeep,
                      borderColor: LudiColors.jadeBorder,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: progress),
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              height: 10,
                              color: LudiColors.warmBorder,
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: value.clamp(0.0, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    gradient: const LinearGradient(
                                      colors: [
                                        LudiColors.jadeBright,
                                        LudiColors.jade,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      transitionBuilder: (child, anim) => ScaleTransition(
                        scale: CurvedAnimation(
                          parent: anim,
                          curve: Curves.easeOutBack,
                        ),
                        child: FadeTransition(opacity: anim, child: child),
                      ),
                      child: showStreakBadge
                          ? Padding(
                              key: ValueKey('streak_${game.consecutiveCorrect}'),
                              padding: const EdgeInsets.only(left: 10),
                              child: LudiBadge(
                                key: const Key('quiz_streak_badge'),
                                label: '${game.consecutiveCorrect}x',
                                icon: Icons.local_fire_department_rounded,
                                backgroundColor: LudiColors.emberTint,
                                foregroundColor: LudiColors.ember,
                                borderColor: LudiColors.ember.withAlpha(90),
                                fontSize: 12,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Top-aligned scrollable question & input body (no blank top void)
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Full-width elevated prompt card with question-type badge & mascot
                    SizedBox(
                      width: double.infinity,
                      child: LudiCard(
                        key: const Key('quiz_prompt_card'),
                        bottomLip: true,
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                        borderRadius: 20,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                _buildQuestionTypeBadge(q.type),
                                const Spacer(),
                                MascotWidget(
                                  size: 36,
                                  expression: _quizMascotExpression(game),
                                  framed: true,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text.rich(
                              TextSpan(
                                children: parseTileMarkers(
                                  prompt.text,
                                  fontSize: 17.5,
                                  height: 1.45,
                                  fontWeight: FontWeight.w800,
                                  color: LudiColors.ink,
                                  tileSize: 34,
                                ),
                              ),
                            ),
                            if (prompt.handTiles.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: LudiColors.ivoryCanvas,
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: LudiColors.warmBorder,
                                  ),
                                ),
                                child: Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 3,
                                  runSpacing: 4,
                                  children: [
                                    for (final tile in prompt.handTiles)
                                      MahjongTile(tileId: tile, size: 36),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // ── Render by question type (one dispatch table, see
                    // buildQuestionInput) ──
                    buildQuestionInput(
                      question: q,
                      config: _questionInputConfig(game, q),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Tactile bottom answer feedback drawer with immediate -1 heart cue & Continue CTA
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) => SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.25),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
            child: FadeTransition(opacity: animation, child: child),
          ),
          child: _feedbackActive && _feedbackCorrect != null
              ? _AnswerFeedbackBar(
                  key: ValueKey(
                    'feedback_${game.currentQuestionIndex}_$_feedbackCorrect',
                  ),
                  isCorrect: _feedbackCorrect!,
                  explanation: q.explanation,
                  lostHeart: _feedbackLostHeart,
                  streak: _feedbackStreak,
                  isOutOfHearts: isOutOfHeartsAfterWrong,
                  onContinue: () => _continueAfterFeedback(game),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  /// Single submit path for every question type.
  ///
  /// Deducts hearts and persists immediately on wrong answers (no delay, no
  /// loophole on closing the lesson), while keeping the feedback drawer open so
  /// the learner can read the explanation and tap Continue.
  void _submitAnswer(GameState game, QuizQuestion q, QuizAnswer answer) {
    if (_feedbackActive || game.awaitingAdvance) return;

    final isOrdering = q.type == QuizType.tileOrdering;
    final heartsBefore = game.hearts;
    _unlockedStagesBeforeAnswer = game.stages
        .where((stage) => stage.isUnlocked)
        .map((stage) => stage.id)
        .toSet();

    final isCorrect = game.submitAnswer(answer, q, autoAdvance: false);
    final lostHeart =
        !isCorrect &&
        !game.isPremium &&
        !game.isReviewMode &&
        game.hearts < heartsBefore;

    setState(() {
      _feedbackActive = true;
      _feedbackCorrect = isCorrect;
      _feedbackLostHeart = lostHeart;
      _feedbackStreak = isCorrect ? game.consecutiveCorrect : 0;
      if (isOrdering) _orderingSubmitted = true;
    });

    if (isCorrect) {
      _audio.playCorrect();
      HapticFeedback.lightImpact();
    } else {
      _audio.playWrong();
      HapticFeedback.heavyImpact();
    }

    AnalyticsService.instance.log('quiz_answer', {
      'lesson_id': game.currentLessonId ?? '',
      'question_index': game.currentQuestionIndex,
      'question_type': q.type.name,
      'correct': isCorrect,
    });
  }

  void _continueAfterFeedback(GameState game) {
    if (!_feedbackActive) return;
    _audio.playTap();

    final unlockedBefore = _unlockedStagesBeforeAnswer;
    game.advanceAfterAnswer();

    if (game.quizFinished) {
      final started = _lessonStartedAt;
      final elapsed = started == null
          ? 0
          : DateTime.now().difference(started).inSeconds;
      final total = game.currentQuestions.length;
      final correct = game.correctAnswers;
      AnalyticsService.instance.log('lesson_complete', {
        'lesson_id': game.currentLessonId ?? '',
        'stage_id': game.currentLesson?.stageId ?? '',
        'correct': correct,
        'total': total,
        'accuracy': total == 0 ? 0 : ((correct / total) * 100).round(),
        'duration_sec': elapsed,
        'streak': game.streak,
      });
      for (final stage in game.stages) {
        if (stage.isUnlocked && !unlockedBefore.contains(stage.id)) {
          AnalyticsService.instance.log('stage_unlock', {
            'stage_id': stage.id,
            'stage_title': stage.title,
          });
        }
      }
      AnalyticsService.instance.setUserProperties(
        isPro: game.isPremium,
        stage: game.currentLesson?.stageId ?? '',
        streak: game.streak,
      );
    }

    setState(_resetQuestionUiState);
  }

  void _submitMultiChoice(GameState game, QuizQuestion q) {
    final selected = _selectedOptions.toList();
    _submitAnswer(game, q, QuizAnswer.choice(selected));
  }

  void _submitTileOrdering(GameState game, QuizQuestion q) {
    _submitAnswer(
      game,
      q,
      QuizAnswer.ordering(List<String>.from(_shuffledOrderingTiles)),
    );
  }

  void _submitFillBlank(GameState game, QuizQuestion q) {
    _submitAnswer(game, q, QuizAnswer.text(_answerText));
  }

  void _submitMatching(GameState game, QuizQuestion q) {
    _submitAnswer(
      game,
      q,
      QuizAnswer.matching(Map<String, String>.from(_matches)),
    );
  }

  // ── Quiz Result ──
  Widget _buildQuizResult(GameState game) {
    final totalQuestions = game.isReviewMode
        ? game.reviewQuestions.length
        : game.currentQuestions.length;
    final correct = game.correctAnswers;
    final wrong = totalQuestions - correct;
    final accuracy = totalQuestions > 0
        ? ((correct / totalQuestions) * 100).toInt()
        : 0;
    final passed = correct >= totalQuestions / 2;

    if (passed && !game.isReviewMode) {
      return _buildCelebrationView(game, correct, totalQuestions, accuracy);
    }

    return _buildClassicResultView(
      game,
      correct,
      wrong,
      totalQuestions,
      accuracy,
      passed,
    );
  }

  // ═══ Celebration View ═══
  Widget _buildCelebrationView(
    GameState game,
    int correct,
    int total,
    int accuracy,
  ) {
    final elapsed = game.lessonElapsedSeconds;
    final mins = (elapsed ~/ 60).toString().padLeft(2, '0');
    final secs = (elapsed % 60).toString().padLeft(2, '0');
    final timeStr = '$mins:$secs';

    int stars = 1;
    if (accuracy >= 90) {
      stars = 3;
    } else if (accuracy >= 70) {
      stars = 2;
    }

    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [LudiColors.jadeBright, LudiColors.jade, LudiColors.jadeDeep],
            ),
          ),
        ),
        ..._buildConfetti(),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 12),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.82, end: 1.0),
                      duration: const Duration(milliseconds: 550),
                      curve: Curves.elasticOut,
                      builder: (context, scale, child) {
                        return Transform.scale(scale: scale, child: child);
                      },
                      child: const MascotWidget(
                        expression: MascotExpression.excited,
                        size: 136,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      AppI18n.t('lessonComplete.title'),
                      textAlign: TextAlign.center,
                      style: ludiFont(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 24),
                    LudiCard(
                      bottomLip: true,
                      lipColor: LudiColors.jadeDeep.withAlpha(110),
                      padding: const EdgeInsets.symmetric(
                        vertical: 22,
                        horizontal: 20,
                      ),
                      borderRadius: 22,
                      child: Column(
                        children: [
                          _celebrationStatRow(
                            Icons.bolt_rounded,
                            '+20 XP',
                            LudiColors.gold,
                          ),
                          const SizedBox(height: 14),
                          _celebrationStarsRow(stars),
                          const SizedBox(height: 14),
                          _celebrationStatRow(
                            Icons.timer_rounded,
                            timeStr,
                            LudiColors.sky,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Ludi3DButton(
                      label: AppI18n.t('lessonComplete.continue'),
                      backgroundColor: LudiColors.ivoryElevated,
                      lipColor: const Color(0xFFD5E3DA),
                      foregroundColor: LudiColors.jadeDeep,
                      onPressed: () {
                        _audio.playStageComplete();
                        setState(() {
                          _selectedOptions.clear();
                          _shuffledOrderingTiles = [];
                          _orderingSubmitted = false;
                        });
                        final nextId = game.getNextLessonId();
                        if (nextId != null) {
                          _openLesson(game, nextId);
                        } else {
                          game.clearLesson();
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        onPressed: () {
                          _audio.playTap();
                          setState(() {
                            _selectedOptions.clear();
                            _shuffledOrderingTiles = [];
                            _orderingSubmitted = false;
                          });
                          game.clearLesson();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withAlpha(200),
                            width: 1.8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: Text(
                          AppI18n.t('lessonComplete.backToMap'),
                          style: ludiFont(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _celebrationStatRow(IconData icon, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(width: 8),
        Text(
          value,
          style: ludiFont(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: LudiColors.ink,
          ),
        ),
      ],
    );
  }

  Widget _celebrationStarsRow(int stars) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        final filled = i < stars;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Icon(
            filled ? Icons.star_rounded : Icons.star_outline_rounded,
            color: filled ? LudiColors.gold : LudiColors.warmBorderStrong,
            size: 38,
          ),
        );
      }),
    );
  }

  List<Widget> _buildConfetti() {
    final rng = Random(42);
    const colors = [
      LudiColors.goldBright,
      LudiColors.gold,
      Colors.white,
      LudiColors.jadeBorder,
      Color(0xFFFFAB91),
    ];
    return List.generate(18, (i) {
      final left = rng.nextDouble() * 340;
      final top = rng.nextDouble() * 140;
      final size = 6.0 + rng.nextDouble() * 7;
      final color = colors[i % colors.length];
      final isCircle = i % 3 == 0;
      return Positioned(
        left: left,
        top: top,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color.withAlpha(110),
            shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: isCircle ? null : BorderRadius.circular(2),
          ),
        ),
      );
    });
  }

  // ═══ Classic Result View (for review mode or not-passed) ═══
  Widget _buildClassicResultView(
    GameState game,
    int correct,
    int wrong,
    int totalQuestions,
    int accuracy,
    bool passed,
  ) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _PulseScoreCircle(
                correct: correct,
                totalQuestions: totalQuestions,
                passed: passed,
              ),
              const SizedBox(height: 16),

              Text(
                game.isReviewMode
                    ? AppI18n.t('practice.reviewComplete')
                    : passed
                    ? _bi('Great Job!', '做得好！')
                    : AppI18n.t('lessonComplete.keepTrying'),
                style: LudiText.heading(
                  color: passed ? LudiColors.jadeDeep : LudiColors.goldText,
                ),
              ),
              const SizedBox(height: 14),

              // Stats cards
              Row(
                children: [
                  _buildStatCard(
                    _bi('Accuracy', '準確度'),
                    '$accuracy%',
                    passed ? LudiColors.jade : LudiColors.goldText,
                  ),
                  const SizedBox(width: 10),
                  _buildStatCard(
                    _bi('Correct', '答對'),
                    '$correct',
                    LudiColors.jade,
                  ),
                  const SizedBox(width: 10),
                  _buildStatCard(
                    _bi('Wrong', '答錯'),
                    '$wrong',
                    wrong > 0 ? LudiColors.coral : LudiColors.inkMuted,
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // XP info (only in normal mode)
              if (!game.isReviewMode) ...[
                LudiBadge(
                  label: '+${passed ? 20 : 5} XP',
                  icon: Icons.bolt_rounded,
                  backgroundColor: LudiColors.goldTint,
                  foregroundColor: LudiColors.goldText,
                  borderColor: LudiColors.goldBorder,
                  fontSize: 13,
                ),
                const SizedBox(height: 10),
              ],

              // Wrong answer explanations
              if (wrong > 0) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: LudiColors.goldTint,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: LudiColors.goldBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.lightbulb_rounded,
                            color: LudiColors.gold,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AppI18n.t('practice.reviewMistakes'),
                            style: ludiFont(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: LudiColors.goldText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...List.generate(wrong > 3 ? 3 : wrong, (i) {
                        final waList = game.wrongAnswers;
                        if (i < waList.length) {
                          final wa = waList[waList.length - 1 - i];
                          return _buildWrongAnswerItem(game, wa);
                        }
                        return const SizedBox.shrink();
                      }),
                      if (wrong > 3)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            _bi('...and ${wrong - 3} more', '⋯⋯還有 ${wrong - 3} 題'),
                            style: ludiFont(
                              fontSize: 12,
                              color: LudiColors.inkMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 22),

              // Action buttons
              if (game.isReviewMode) ...[
                Ludi3DButton(
                  label: AppI18n.t('common.done'),
                  onPressed: () {
                    game.exitReview();
                    game.clearLesson();
                  },
                ),
                const SizedBox(height: 12),
                Ludi3DButton.outlined(
                  label: _bi('Retry Review', '重新複習'),
                  foregroundColor: LudiColors.jadeDeep,
                  borderColor: LudiColors.jadeBorder,
                  lipColor: LudiColors.jadeBorder,
                  onPressed: () {
                    game.exitReview();
                    game.startWrongAnswerReview();
                  },
                ),
              ] else ...[
                Ludi3DButton(
                  label: AppI18n.t('lessonComplete.retry'),
                  onPressed: () => game.retryQuiz(),
                ),
                const SizedBox(height: 12),

                if (wrong > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Ludi3DButton.outlined(
                      label: '${AppI18n.t('lessonComplete.reviewWrong')} ($wrong)',
                      icon: Icons.replay_rounded,
                      foregroundColor: LudiColors.goldText,
                      borderColor: LudiColors.goldBorder,
                      lipColor: LudiColors.goldBorder,
                      onPressed: () {
                        game.startWrongAnswerReview();
                        setState(() {
                          _selectedOptions.clear();
                          _shuffledOrderingTiles = [];
                          _orderingSubmitted = false;
                        });
                      },
                    ),
                  ),

                TextButton(
                  onPressed: () {
                    setState(_resetQuestionUiState);
                    final nextId = game.getNextLessonId();
                    if (nextId != null) {
                      _openLesson(game, nextId);
                    } else {
                      game.clearLesson();
                    }
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _bi('Next Lesson', '下一課'),
                        style: ludiFont(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: game.canStartLesson
                              ? LudiColors.jade
                              : LudiColors.inkMuted,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: game.canStartLesson
                            ? LudiColors.jade
                            : LudiColors.inkMuted,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color valueColor) {
    return Expanded(
      child: LudiCard(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        borderRadius: 14,
        child: Column(
          children: [
            Text(
              value,
              style: ludiFont(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: valueColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: ludiFont(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: LudiColors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWrongAnswerItem(GameState game, WrongAnswer wa) {
    Lesson? lesson;
    try {
      lesson = game.allLessons.firstWhere((l) => l.id == wa.lessonId);
    } catch (_) {
      return const SizedBox.shrink();
    }

    if (wa.questionIndex < 0 || wa.questionIndex >= lesson.questions.length) {
      return const SizedBox.shrink();
    }

    final q = lesson.localizedQuestions[wa.questionIndex];

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: LudiColors.ivoryElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: LudiColors.warmBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                children: parseTileMarkers(
                  q.question,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: LudiColors.ink,
                  tileSize: 22,
                ),
              ),
            ),
            const SizedBox(height: 6),
            if (q.type != QuizType.tileOrdering &&
                q.correctIndex >= 0 &&
                q.correctIndex < q.options.length) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: LudiColors.jade,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: _bi('Correct: ', '正確答案：'),
                            style: ludiFont(
                              fontSize: 12,
                              color: LudiColors.jadeDeep,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          ...parseTileMarkers(
                            q.options[q.correctIndex],
                            fontSize: 12,
                            color: LudiColors.jadeDeep,
                            fontWeight: FontWeight.w700,
                            tileSize: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (q.explanation != null && q.explanation!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text.rich(
                TextSpan(
                  children: parseTileMarkers(
                    q.explanation!,
                    fontSize: 11.5,
                    color: LudiColors.inkSecondary,
                    fontStyle: FontStyle.italic,
                    tileSize: 20,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Failure View ──
  Widget _buildFailureView(GameState game) {
    final hasMistakes = game.wrongAnswerCount > 0;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: LudiCard(
            key: const Key('out_of_hearts_failure_view'),
            bottomLip: true,
            padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
            borderRadius: 22,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    color: LudiColors.coralTint,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: LudiColors.coralBorder,
                      width: 2.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.heart_broken_rounded,
                    color: LudiColors.coral,
                    size: 42,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  _bi('Out of Hearts!', '愛心已用完！'),
                  style: LudiText.heading(color: LudiColors.ink),
                ),
                const SizedBox(height: 8),
                Text(
                  _bi(
                    'Hearts refill daily, or go Pro for unlimited lives!',
                    '愛心每日自動補充，或升級 Pro 享無限生命！',
                  ),
                  textAlign: TextAlign.center,
                  style: LudiText.subtitle(color: LudiColors.inkSecondary),
                ),
                const SizedBox(height: 24),
                if (hasMistakes) ...[
                  Ludi3DButton(
                    label: _bi(
                      'Review Mistakes Free (${game.wrongAnswerCount})',
                      '免費複習錯題 (${game.wrongAnswerCount})',
                    ),
                    icon: Icons.replay_rounded,
                    onPressed: () {
                      setState(_resetQuestionUiState);
                      game.startWrongAnswerReview();
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                Ludi3DButton.gold(
                  label: AppI18n.t('settings.upgradeToPro'),
                  icon: Icons.workspace_premium_rounded,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PaywallScreen()),
                    );
                  },
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () {
                    setState(_resetQuestionUiState);
                    game.clearLesson();
                  },
                  child: Text(
                    AppI18n.t('lessonComplete.backToMap'),
                    style: ludiFont(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: LudiColors.inkSecondary,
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
}

class _AnimatedHeartsPill extends StatefulWidget {
  const _AnimatedHeartsPill({
    required this.hearts,
    required this.maxHearts,
    required this.isPremium,
    this.onTap,
  });

  final int hearts;
  final int maxHearts;
  final bool isPremium;
  final VoidCallback? onTap;

  @override
  State<_AnimatedHeartsPill> createState() => _AnimatedHeartsPillState();
}

class _AnimatedHeartsPillState extends State<_AnimatedHeartsPill>
    with TickerProviderStateMixin {
  late final AnimationController _shakeController;
  late final AnimationController _floatController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didUpdateWidget(covariant _AnimatedHeartsPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isPremium && widget.hearts < oldWidget.hearts) {
      _shakeController.forward(from: 0);
      _floatController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isPremium) {
      return Container(
        key: const Key('hearts_indicator_pro'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: LudiColors.goldTint,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: LudiColors.goldBorder, width: 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.favorite_rounded,
              color: LudiColors.goldText,
              size: 16,
            ),
            const SizedBox(width: 4),
            Text(
              '∞',
              style: ludiFont(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: LudiColors.goldText,
              ),
            ),
          ],
        ),
      );
    }

    final hearts = widget.hearts;
    final maxHearts = widget.maxHearts;
    final isDanger = hearts <= 1;

    final pill = AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final t = _shakeController.value;
        final dx = sin(t * pi * 4) * (1 - t) * 5.5;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: AnimatedContainer(
        key: const Key('hearts_indicator'),
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: isDanger ? LudiColors.coralTint : LudiColors.ivorySurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDanger ? LudiColors.coralBorder : LudiColors.warmBorder,
            width: isDanger ? 1.4 : 1.1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(maxHearts, (i) {
            final filled = i < hearts;
            return Padding(
              padding: EdgeInsets.only(left: i > 0 ? 3 : 0),
              child: AnimatedScale(
                scale: filled ? 1.0 : 0.88,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                child: Icon(
                  filled
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 16,
                  color: filled ? LudiColors.coral : LudiColors.warmBorderStrong,
                ),
              ),
            );
          }),
        ),
      ),
    );

    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _floatController,
          builder: (context, child) {
            if (!_floatController.isAnimating && _floatController.value == 0) {
              return const SizedBox.shrink();
            }
            if (_floatController.isCompleted) {
              return const SizedBox.shrink();
            }
            final v = _floatController.value;
            final opacity = v < 0.2
                ? (v / 0.2)
                : v > 0.7
                ? ((1 - v) / 0.3).clamp(0.0, 1.0)
                : 1.0;
            final dy = -6.0 * v;
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Opacity(
                opacity: opacity,
                child: Transform.translate(offset: Offset(0, dy), child: child),
              ),
            );
          },
          child: Container(
            key: const Key('heart_loss_floater'),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: LudiColors.coral,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '-1 ❤️',
              style: ludiFont(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
        pill,
      ],
    );

    if (widget.onTap == null) return row;
    return GestureDetector(onTap: widget.onTap, child: row);
  }
}

class _AnswerFeedbackBar extends StatelessWidget {
  const _AnswerFeedbackBar({
    super.key,
    required this.isCorrect,
    this.explanation,
    this.lostHeart = false,
    this.streak = 0,
    this.isOutOfHearts = false,
    required this.onContinue,
  });

  final bool isCorrect;
  final String? explanation;
  final bool lostHeart;
  final int streak;
  final bool isOutOfHearts;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final bg = isCorrect ? LudiColors.jadeTint : LudiColors.coralTint;
    final border = isCorrect ? LudiColors.jadeBorder : LudiColors.coralBorder;
    final fg = isCorrect ? LudiColors.jadeDeep : LudiColors.coralText;
    final iconColor = isCorrect ? LudiColors.jade : LudiColors.coral;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: bg,
        border: Border(top: BorderSide(color: border, width: 1.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(14),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isCorrect
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        color: iconColor,
                        size: 26,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  isCorrect
                                      ? _bi('Correct!', '答對了！')
                                      : _bi('Not quite!', '差一點！'),
                                  style: ludiFont(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: fg,
                                  ),
                                ),
                                if (lostHeart)
                                  Container(
                                    key: const Key('feedback_heart_loss_badge'),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: LudiColors.coral,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '-1 ❤️',
                                      style: ludiFont(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                if (isCorrect && streak >= 2)
                                  LudiBadge(
                                    label: _bi(
                                      '$streak in a row!',
                                      '連對 $streak 題！',
                                    ),
                                    icon: Icons.local_fire_department_rounded,
                                    backgroundColor: LudiColors.emberTint,
                                    foregroundColor: LudiColors.ember,
                                    borderColor: LudiColors.ember.withAlpha(90),
                                    fontSize: 11.5,
                                  ),
                              ],
                            ),
                            if (explanation != null &&
                                explanation!.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text.rich(
                                TextSpan(
                                  children: parseTileMarkers(
                                    explanation!,
                                    fontSize: 13.5,
                                    height: 1.45,
                                    fontWeight: FontWeight.w600,
                                    color: fg.withAlpha(235),
                                    tileSize: 22,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Ludi3DButton(
                    key: const Key('quiz_continue_button'),
                    label: isOutOfHearts
                        ? _bi('Out of Hearts — Continue', '愛心已用完・繼續')
                        : _bi('Continue', '繼續'),
                    backgroundColor: isCorrect
                        ? LudiColors.jadeBright
                        : LudiColors.coral,
                    lipColor: isCorrect
                        ? LudiColors.jadeLip
                        : LudiColors.coralLip,
                    height: 48,
                    fontSize: 15.5,
                    borderRadius: 14,
                    onPressed: onContinue,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpeechTailPainter extends CustomPainter {
  const _SpeechTailPainter({
    required this.fillColor,
    required this.borderColor,
  });

  final Color fillColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = fillColor);

    final stroke = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height);
    canvas.drawPath(
      stroke,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(_SpeechTailPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.borderColor != borderColor;
}

class _PulseScoreCircle extends StatefulWidget {
  final int correct;
  final int totalQuestions;
  final bool passed;

  const _PulseScoreCircle({
    required this.correct,
    required this.totalQuestions,
    required this.passed,
  });

  @override
  State<_PulseScoreCircle> createState() => _PulseScoreCircleState();
}

class _PulseScoreCircleState extends State<_PulseScoreCircle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _animation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.04), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.04, end: 1.0), weight: 50),
    ]).animate(_controller);
    _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final passed = widget.passed;
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Transform.scale(scale: _animation.value, child: child);
      },
      child: Container(
        width: 120,
        height: 120,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: passed
                ? const [LudiColors.jadeBright, LudiColors.jade]
                : const [LudiColors.goldBright, LudiColors.gold],
          ),
          boxShadow: [
            BoxShadow(
              color: (passed ? LudiColors.jade : LudiColors.gold).withAlpha(55),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${widget.correct}',
                style: ludiFont(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  height: 1,
                ),
              ),
              Text(
                '/ ${widget.totalQuestions}',
                style: ludiFont(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withAlpha(200),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
