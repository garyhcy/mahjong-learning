import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/game_state.dart';
import '../screens/learn_screen.dart';
import '../services/audio_service.dart';
import '../services/app_i18n.dart';
import '../models/mahjong_data.dart';
import '../theme/ludi_theme.dart';
import '../widgets/mascot_widget.dart';
import '../widgets/daily_goal_card.dart';
import '../widgets/stage_map.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();
    final totalLessons = game.stages.fold(0, (sum, s) => sum + s.lessonCount);
    final unitProgress = totalLessons > 0
        ? (game.completedLessons / totalLessons * 7).round().clamp(0, 7)
        : 3;

    return Scaffold(
      backgroundColor: LudiColors.ivoryCanvas,
      body: SafeArea(
        child: Stack(
          children: [
            // Subtle warm ivory watercolor backdrop
            const _BackgroundTrees(),
            Column(
              children: [
                _buildTopBar(game),
                _buildUnitBanner(context, game, unitProgress),
                const SizedBox(height: 6),
                Expanded(child: _buildLearningPath(context, game)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Top Stats Bar ───
  Widget _buildTopBar(GameState game) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 652),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: LudiColors.ivoryElevated,
                  border: Border.all(color: LudiColors.jade, width: 2.2),
                  boxShadow: LudiShadows.soft,
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
              const Spacer(),
              _buildStatPill(
                icon: Icons.local_fire_department_rounded,
                value: '${game.streak}',
                color: LudiColors.ember,
                bg: LudiColors.emberTint,
              ),
              const SizedBox(width: 8),
              _buildStatPill(
                icon: Icons.diamond_rounded,
                value: '${game.xp}',
                color: LudiColors.sky,
                bg: LudiColors.skyTint,
              ),
              const SizedBox(width: 8),
              _buildStatPill(
                icon: Icons.favorite_rounded,
                value: game.isPremium ? '∞' : '${game.hearts}',
                color: LudiColors.coral,
                bg: LudiColors.coralTint,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatPill({
    required IconData icon,
    required String value,
    required Color color,
    required Color bg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: LudiColors.ivoryElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LudiColors.warmBorder, width: 1.2),
        boxShadow: LudiShadows.soft,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 14),
          ),
          const SizedBox(width: 5),
          Text(
            value,
            style: ludiFont(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: LudiColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Current Stage Hero Banner ───
  Widget _buildUnitBanner(
    BuildContext context,
    GameState game,
    int unitProgress,
  ) {
    final currentStageIndex = game.stages.indexWhere(
      (s) => s.isUnlocked && s.progress < 1.0,
    );
    final startIndex = game.placementStartStage.clamp(
      0,
      game.stages.isEmpty ? 0 : game.stages.length - 1,
    );
    final stageIndex = currentStageIndex >= startIndex
        ? currentStageIndex
        : startIndex;
    final stage = game.stages.isNotEmpty ? game.stages[stageIndex] : null;
    final title = stage?.localizedTitle ?? AppI18n.t('home.mahjongBasics');
    final stageNum = stageIndex + 1;
    final stageProgress = stage != null && stage.lessonCount > 0
        ? stage.completedLessons
        : 0;
    final stageTotal = stage?.lessonCount ?? 7;
    final crownsEarned = game.stages.where((s) => s.progress >= 1.0).length;
    final crownsTotal = game.stages.length;

    final stageColor = stage?.color ?? LudiColors.jade;
    final bannerTop = Color.lerp(stageColor, LudiColors.jadeDeep, 0.10)!;
    final bannerBottom = Color.lerp(stageColor, LudiColors.jadeDeep, 0.34)!;
    final bannerLip = Color.lerp(stageColor, Colors.black, 0.38)!;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 652),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GestureDetector(
            onTap: stage != null ? () => _openStage(context, game, stage) : null,
            child: Container(
              decoration: BoxDecoration(
                color: bannerLip,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: stageColor.withAlpha(65),
                    blurRadius: 18,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              padding: const EdgeInsets.only(bottom: 4),
              child: Container(
                height: 132,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: LinearGradient(
                    colors: [bannerTop, bannerBottom],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: Colors.white.withAlpha(35),
                    width: 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(21),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        top: -22,
                        right: 68,
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withAlpha(18),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -28,
                        left: 24,
                        child: Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withAlpha(12),
                          ),
                        ),
                      ),
                      const Positioned(
                        right: 8,
                        bottom: 0,
                        child: MascotWidget(
                          expression: MascotExpression.wink,
                          size: 108,
                        ),
                      ),
                      Positioned(
                        left: 18,
                        top: 0,
                        bottom: 0,
                        right: 112,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withAlpha(38),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '${AppI18n.t('home.stage')} $stageNum',
                                    style: ludiFont(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: LudiColors.gold.withAlpha(78),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: LudiColors.goldBright.withAlpha(150),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Image.asset(
                                        'assets/images/crown.png',
                                        width: 15,
                                        height: 15,
                                        fit: BoxFit.contain,
                                        filterQuality: FilterQuality.medium,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$crownsEarned / $crownsTotal',
                                        style: ludiFont(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            Text(
                              title,
                              style: ludiFont(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                                height: 1.15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 11),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: SizedBox(
                                      height: 8,
                                      child: Row(
                                        children: [
                                          if (stageProgress > 0)
                                            Flexible(
                                              flex: stageProgress,
                                              child: Container(
                                                decoration: const BoxDecoration(
                                                  gradient: LinearGradient(
                                                    colors: [
                                                      LudiColors.goldBright,
                                                      LudiColors.gold,
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          if (stageTotal - stageProgress > 0)
                                            Flexible(
                                              flex: stageTotal - stageProgress,
                                              child: Container(
                                                color: Colors.white.withAlpha(50),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '$stageProgress / $stageTotal',
                                  style: ludiFont(
                                    color: Colors.white.withAlpha(235),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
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
        ),
      ),
    );
  }

  // ─── Learning Path (Mahjong Tile Trail) ───
  Widget _buildLearningPath(BuildContext context, GameState game) {
    final stages = game.stages;
    if (stages.isEmpty) {
      return Center(
        child: Text(
          AppI18n.t('home.noStages'),
          style: LudiText.subtitle(color: LudiColors.inkMuted),
        ),
      );
    }

    final currentIndex = stages.indexWhere(
      (s) => s.isUnlocked && s.progress < 1.0,
    );

    final startIndex = game.placementStartStage.clamp(0, stages.length - 1);
    final visibleStages = startIndex > 0 ? stages.sublist(startIndex) : stages;
    final visibleCurrent = currentIndex < startIndex
        ? 0
        : (currentIndex - startIndex).clamp(0, visibleStages.length - 1);
    final goalStage = currentIndex >= startIndex
        ? stages[currentIndex]
        : stages[startIndex];

    return ListView(
      padding: const EdgeInsets.only(top: 6, bottom: 44),
      children: [
        DailyGoalCard(
          game: game,
          onStartLesson: () => _openStage(context, game, goalStage),
        ),
        if (startIndex > 0)
          _earlierStagesHeader(context, game, stages.sublist(0, startIndex)),
        const SizedBox(height: 4),
        StageMap(
          stages: visibleStages,
          currentIndex: visibleCurrent,
          numberOffset: startIndex,
          onStageTap: (stage) => _openStage(context, game, stage),
          onLockedTap: (stage) => _showLockedStage(context, stage),
        ),
      ],
    );
  }

  Widget _earlierStagesHeader(
    BuildContext context,
    GameState game,
    List<LearningStage> earlier,
  ) {
    final cleared = earlier.where((stage) => stage.progress >= 1.0).length;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: LudiCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            borderRadius: 14,
            child: Row(
              children: [
                const Icon(
                  Icons.history_rounded,
                  size: 16,
                  color: LudiColors.inkSecondary,
                ),
                const SizedBox(width: 8),
                Text(
                  AppI18n.t('home.earlierStages'),
                  style: ludiFont(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: LudiColors.inkSecondary,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => _showEarlierStages(context, game, earlier),
                  style: TextButton.styleFrom(
                    backgroundColor: LudiColors.jadeTint,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    AppI18n.t('home.review')
                        .replaceAll('{done}', '$cleared')
                        .replaceAll('{total}', '${earlier.length}'),
                    style: ludiFont(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: LudiColors.jadeDeep,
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

  void _showEarlierStages(
    BuildContext context,
    GameState game,
    List<LearningStage> earlier,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: LudiColors.ivoryCanvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: LudiColors.warmBorderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              AppI18n.t('home.earlierStages'),
              style: LudiText.title(color: LudiColors.ink),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < earlier.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _openStage(context, game, earlier[i]);
                  },
                  child: LudiCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    borderRadius: 14,
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: earlier[i].color.withAlpha(24),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            earlier[i].progress >= 1.0
                                ? Icons.workspace_premium_rounded
                                : Icons.menu_book_rounded,
                            color: earlier[i].color,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${game.placementStartStage - earlier.length + i + 1}. '
                                '${earlier[i].localizedTitle}',
                                style: ludiFont(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: LudiColors.ink,
                                ),
                              ),
                              Text(
                                '${(earlier[i].progress * 100).round()}%',
                                style: ludiFont(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: LudiColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: LudiColors.inkMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openStage(BuildContext context, GameState game, LearningStage stage) {
    AudioService().playTileClick();
    game.navigateToStage(stage.id);
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const LearnScreen()));
  }

  void _showLockedStage(BuildContext context, LearningStage stage) {
    AudioService().playTap();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppI18n.t('home.lockedStage'),
          style: ludiFont(fontWeight: FontWeight.w700, color: Colors.white),
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: LudiColors.jadeDeep,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _BackgroundTrees extends StatelessWidget {
  const _BackgroundTrees();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Opacity(
          opacity: 0.72,
          child: Image.asset(
            'assets/images/background.png',
            fit: BoxFit.fitWidth,
            alignment: Alignment.topCenter,
            repeat: ImageRepeat.repeatY,
          ),
        ),
      ),
    );
  }
}
