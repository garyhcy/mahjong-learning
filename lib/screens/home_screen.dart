import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/mahjong_data.dart';
import '../providers/game_state.dart';
import '../screens/learn_screen.dart';
import '../services/app_i18n.dart';
import '../services/audio_service.dart';
import '../theme/ludi_theme.dart';
import '../widgets/daily_goal_card.dart';
import '../widgets/mascot_widget.dart';
import '../widgets/stage_map.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();

    return Scaffold(
      backgroundColor: LudiColors.ivoryTop,
      body: Stack(
        children: [
          // Crisp luminous Warm Ivory & subtle HK tile-lattice backdrop
          const LudiIvoryBackdrop(),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _StickyTopHud(game: game),
                Expanded(child: _buildScrollBody(context, game)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Scrollable Learning Hub ───
  Widget _buildScrollBody(BuildContext context, GameState game) {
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
    final heroStageIndex = currentIndex >= startIndex
        ? currentIndex
        : startIndex;

    return ListView(
      padding: const EdgeInsets.only(top: 10, bottom: 48),
      children: [
        _buildUnitBanner(context, game, heroStageIndex),
        const SizedBox(height: 6),
        DailyGoalCard(
          game: game,
          onStartLesson: () => _openStage(context, game, goalStage),
        ),
        if (startIndex > 0)
          _earlierStagesHeader(context, game, stages.sublist(0, startIndex)),
        const SizedBox(height: 8),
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

  // ─── Current Stage Hero Banner ───
  Widget _buildUnitBanner(
    BuildContext context,
    GameState game,
    int stageIndex,
  ) {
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
    final bannerTop = Color.lerp(stageColor, LudiColors.jadeDeep, 0.12)!;
    final bannerBottom = Color.lerp(stageColor, LudiColors.jadeDeep, 0.38)!;
    final bannerLip = Color.lerp(stageColor, Colors.black, 0.40)!;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 592),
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
                    color: stageColor.withAlpha(62),
                    blurRadius: 18,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              padding: const EdgeInsets.only(bottom: 4.5),
              child: Container(
                height: 124,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: LinearGradient(
                    colors: [bannerTop, bannerBottom],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: Colors.white.withAlpha(42),
                    width: 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(21),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        top: -24,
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
                        bottom: -30,
                        left: 24,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withAlpha(12),
                          ),
                        ),
                      ),
                      const Positioned(
                        right: 8,
                        bottom: -2,
                        child: MascotWidget(
                          expression: MascotExpression.wink,
                          size: 102,
                        ),
                      ),
                      Positioned(
                        left: 16,
                        top: 0,
                        bottom: 0,
                        right: 98,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withAlpha(38),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${AppI18n.t('home.stage')} $stageNum',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ludiFont(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: LudiColors.gold.withAlpha(78),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: LudiColors.goldBright.withAlpha(
                                        155,
                                      ),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Image.asset(
                                        'assets/images/crown.png',
                                        width: 13,
                                        height: 13,
                                        fit: BoxFit.contain,
                                        filterQuality: FilterQuality.medium,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        '$crownsEarned/$crownsTotal',
                                        style: ludiFont(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              title,
                              style: ludiFont(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                height: 1.15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: SizedBox(
                                      height: 8.5,
                                      child: Row(
                                        children: [
                                          if (stageProgress > 0)
                                            Flexible(
                                              flex: stageProgress,
                                              child: Container(
                                                decoration: const BoxDecoration(
                                                  gradient: LinearGradient(
                                                    colors: [
                                                      LudiColors.goldGlow,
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
                                                color: Colors.white.withAlpha(
                                                  52,
                                                ),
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

  Widget _earlierStagesHeader(
    BuildContext context,
    GameState game,
    List<LearningStage> earlier,
  ) {
    final cleared = earlier.where((stage) => stage.progress >= 1.0).length;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 592),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: LudiCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            borderRadius: 15,
            child: Row(
              children: [
                const Icon(
                  Icons.history_rounded,
                  size: 16,
                  color: LudiColors.inkSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AppI18n.t('home.earlierStages'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ludiFont(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: LudiColors.inkSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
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

/// Crisp frosted sticky top HUD displaying Ludi crest + rank pill on the left
/// and Flame Streak, Gold XP gem, and Live Hearts / Gold PRO badge on the right.
class _StickyTopHud extends StatelessWidget {
  const _StickyTopHud({required this.game});

  final GameState game;

  String _rankLabel(int xp) {
    final isZh = AppI18n.current == DisplayLang.zh;
    if (xp >= 2500) return isZh ? '雀神' : 'Master';
    if (xp >= 500) return isZh ? '好手' : 'Scholar';
    return isZh ? '雀仔' : 'Sparrow';
  }

  @override
  Widget build(BuildContext context) {
    final rank = _rankLabel(game.xp);
    final isMaster = game.xp >= 2500;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: LudiColors.ivoryTop.withAlpha(232),
            border: const Border(
              bottom: BorderSide(color: LudiColors.warmBorder, width: 1),
            ),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final showRank = constraints.maxWidth >= 340;
                    return Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: LudiColors.ivoryElevated,
                                  border: Border.all(
                                    color: LudiColors.jade,
                                    width: 2,
                                  ),
                                  boxShadow: LudiShadows.soft,
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    'assets/images/logo.png',
                                    width: 34,
                                    height: 34,
                                    fit: BoxFit.cover,
                                    filterQuality: FilterQuality.medium,
                                  ),
                                ),
                              ),
                              if (showRank) ...[
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isMaster
                                          ? LudiColors.goldTint
                                          : LudiColors.jadeTint,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: isMaster
                                            ? LudiColors.goldBorder
                                            : LudiColors.jadeBorder,
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          isMaster
                                              ? Icons.workspace_premium_rounded
                                              : Icons.spa_rounded,
                                          size: 13,
                                          color: isMaster
                                              ? LudiColors.goldText
                                              : LudiColors.jade,
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            rank,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: ludiFont(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: isMaster
                                                  ? LudiColors.goldText
                                                  : LudiColors.jadeDeep,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        _HudStatPill(
                          icon: Icons.local_fire_department_rounded,
                          value: '${game.streak}',
                          iconColor: LudiColors.ember,
                          iconBg: LudiColors.emberTint,
                        ),
                        const SizedBox(width: 6),
                        _HudStatPill(
                          icon: Icons.bolt_rounded,
                          value: '${game.xp}',
                          iconColor: LudiColors.gold,
                          iconBg: LudiColors.goldTint,
                        ),
                        const SizedBox(width: 6),
                        if (game.isPremium)
                          const _ProInfinityBadge()
                        else
                          _HeartsHudPill(hearts: game.hearts),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HudStatPill extends StatelessWidget {
  const _HudStatPill({
    required this.icon,
    required this.value,
    required this.iconColor,
    required this.iconBg,
  });

  final IconData icon;
  final String value;
  final Color iconColor;
  final Color iconBg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 4, 9, 4),
      decoration: BoxDecoration(
        color: LudiColors.ivoryElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LudiColors.warmBorder, width: 1.15),
        boxShadow: LudiShadows.soft,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 14),
          ),
          const SizedBox(width: 4),
          Text(
            value,
            style: ludiFont(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: LudiColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProInfinityBadge extends StatelessWidget {
  const _ProInfinityBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [LudiColors.goldGlow, LudiColors.gold],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(110), width: 1),
        boxShadow: [
          BoxShadow(
            color: LudiColors.gold.withAlpha(75),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '∞',
            style: ludiFont(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              height: 1,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            'PRO',
            style: ludiFont(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeartsHudPill extends StatefulWidget {
  const _HeartsHudPill({required this.hearts});

  final int hearts;

  @override
  State<_HeartsHudPill> createState() => _HeartsHudPillState();
}

class _HeartsHudPillState extends State<_HeartsHudPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _alertPulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  bool get _isLow => widget.hearts <= 1;

  void _syncPulse() {
    final disabled = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_isLow && !disabled) {
      if (!_alertPulse.isAnimating) {
        _alertPulse.repeat(reverse: true);
      }
    } else {
      if (_alertPulse.isAnimating) {
        _alertPulse.stop();
      }
      _alertPulse.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant _HeartsHudPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hearts != widget.hearts) {
      _syncPulse();
    }
  }

  @override
  void dispose() {
    _alertPulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _alertPulse,
        builder: (context, child) {
          final t = _isLow ? _alertPulse.value : 0.0;
          return Container(
            padding: const EdgeInsets.fromLTRB(5, 4, 9, 4),
            decoration: BoxDecoration(
              color: _isLow
                  ? Color.lerp(
                      LudiColors.ivoryElevated,
                      LudiColors.coralTint,
                      0.4 + t * 0.5,
                    )
                  : LudiColors.ivoryElevated,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isLow ? LudiColors.coral : LudiColors.warmBorder,
                width: _isLow ? 1.4 : 1.15,
              ),
              boxShadow: _isLow
                  ? [
                      BoxShadow(
                        color: LudiColors.coral.withAlpha(
                          (36 + t * 68).round(),
                        ),
                        blurRadius: 8 + t * 5,
                        spreadRadius: t * 1.2,
                      ),
                    ]
                  : LudiShadows.soft,
            ),
            child: child,
          );
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: LudiColors.coralTint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.favorite_rounded,
                color: LudiColors.coral,
                size: 14,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '${widget.hearts}',
              style: ludiFont(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: _isLow ? LudiColors.coralText : LudiColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
