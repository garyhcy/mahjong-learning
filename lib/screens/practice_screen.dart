import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/game_state.dart';
import '../providers/practice_state.dart';
import '../services/app_i18n.dart';
import '../theme/ludi_theme.dart';
import '../widgets/mahjong_tile.dart';
import 'learn_screen.dart';
import 'paywall_screen.dart';
import 'practice/rules_quiz_screen.dart';
import 'practice/sequence_sorting_screen.dart';
import 'practice/speed_challenge_screen.dart';
import 'practice/tile_matching_screen.dart';
import 'practice/tile_recognition_screen.dart';
import 'table_screen.dart';
import 'wrong_answers_screen.dart';

class PracticeScreen extends StatelessWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) {
        final game = context.read<GameState>();
        final state = PracticeState();
        state.load(isPremium: game.isPremium);
        return state;
      },
      child: const _PracticeContent(),
    );
  }
}

class _PracticeContent extends StatelessWidget {
  const _PracticeContent();

  Widget _constrainedSliver(Widget child) {
    return SliverToBoxAdapter(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final practiceState = context.watch<PracticeState>();
    final game = context.watch<GameState>();

    // Keep PracticeState's premium flag in sync with GameState so that a
    // subscription purchased mid-session immediately unlocks unlimited practice.
    if (practiceState.isLoaded &&
        practiceState.isPremiumFlag != game.isPremium) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        practiceState.updatePremium(game.isPremium);
      });
    }

    if (!practiceState.isLoaded) {
      return const Scaffold(
        backgroundColor: LudiColors.ivoryTop,
        body: Center(child: CircularProgressIndicator(color: LudiColors.jade)),
      );
    }

    return Scaffold(
      backgroundColor: LudiColors.ivoryTop,
      body: Stack(
        children: [
          const LudiIvoryBackdrop(),
          SafeArea(
            bottom: false,
            child: CustomScrollView(
              slivers: [
                // Header
                _constrainedSliver(
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppI18n.t('practice.title'),
                          style: LudiText.display(color: LudiColors.ink),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppI18n.t('practice.subtitle'),
                          style: LudiText.subtitle(
                            color: LudiColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Flagship Live 4-Player HK Mahjong Practice Table Hero Card
                _constrainedSliver(
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                    child: _TablePracticeCard(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const TableScreen()),
                      ),
                    ),
                  ),
                ),

                // Daily attempts card
                _constrainedSliver(
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                    child: _DailyAttemptsCard(
                      attemptsRemaining: practiceState.attemptsRemaining,
                      isPremium: game.isPremium,
                    ),
                  ),
                ),

                // Weakness recommendation
                if (practiceState.results.isNotEmpty)
                  _constrainedSliver(
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                      child: _WeaknessCard(practiceState: practiceState),
                    ),
                  ),

                // Wrong-answer review practice (from GameState)
                if (game.wrongAnswerCount > 0)
                  _constrainedSliver(
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                      child: _WrongAnswerPracticeCard(
                        count: game.wrongAnswerCount,
                        onTap: () {
                          game.startWrongAnswerReview();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LearnScreen(),
                            ),
                          );
                        },
                        onViewAll: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const WrongAnswersScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                // Practice modes header
                _constrainedSliver(
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 12),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 18,
                          decoration: BoxDecoration(
                            color: LudiColors.jade,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          AppI18n.t('practice.modes'),
                          style: LudiText.title(color: LudiColors.ink),
                        ),
                      ],
                    ),
                  ),
                ),

                // Practice mode cards (adaptive 2-column grid on wide screens,
                // clean full-width cards on compact phones)
                _constrainedSliver(
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 520;
                        final drills = [
                          _DrillSpec(
                            title: AppI18n.t('practice.tileRecognition'),
                            subtitle: AppI18n.t('practice.tileRecognitionDesc'),
                            icon: Icons.visibility_rounded,
                            color: LudiColors.jade,
                            accuracy: practiceState.getAccuracy('recognition'),
                            onTap: () => _startPractice(
                              context,
                              const TileRecognitionScreen(),
                              practiceState,
                            ),
                          ),
                          _DrillSpec(
                            title: AppI18n.t('practice.tileMatching'),
                            subtitle: AppI18n.t('practice.tileMatchingDesc'),
                            icon: Icons.category_rounded,
                            color: LudiColors.sky,
                            accuracy: practiceState.getAccuracy('matching'),
                            onTap: () => _startPractice(
                              context,
                              const TileMatchingScreen(),
                              practiceState,
                            ),
                          ),
                          _DrillSpec(
                            title: AppI18n.t('practice.sequenceSorting'),
                            subtitle: AppI18n.t('practice.sequenceSortingDesc'),
                            icon: Icons.sort_rounded,
                            color: LudiColors.gold,
                            accuracy: practiceState.getAccuracy('sorting'),
                            onTap: () => _startPractice(
                              context,
                              const SequenceSortingScreen(),
                              practiceState,
                            ),
                          ),
                          _DrillSpec(
                            title: AppI18n.t('practice.rulesQuiz'),
                            subtitle: AppI18n.t('practice.rulesQuizDesc'),
                            icon: Icons.quiz_rounded,
                            color: LudiColors.plum,
                            accuracy: practiceState.getAccuracy('rules'),
                            onTap: () => _startPractice(
                              context,
                              const RulesQuizScreen(),
                              practiceState,
                            ),
                          ),
                        ];

                        final speedCard = _PracticeModeCard(
                          title: AppI18n.t('practice.speedChallenge'),
                          subtitle: AppI18n.t('practice.speedChallengeDesc'),
                          icon: Icons.bolt_rounded,
                          color: LudiColors.ember,
                          accuracy: null,
                          speedBest: practiceState.speedBest,
                          canPlay: practiceState.canPractice,
                          onTap: () => _startPractice(
                            context,
                            const SpeedChallengeScreen(),
                            practiceState,
                          ),
                        );

                        if (!isWide) {
                          return Column(
                            children: [
                              for (final d in drills) ...[
                                _PracticeModeCard(
                                  title: d.title,
                                  subtitle: d.subtitle,
                                  icon: d.icon,
                                  color: d.color,
                                  accuracy: d.accuracy,
                                  canPlay: practiceState.canPractice,
                                  onTap: d.onTap,
                                ),
                                const SizedBox(height: 11),
                              ],
                              speedCard,
                            ],
                          );
                        }

                        return Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _PracticeGridTile(
                                    spec: drills[0],
                                    canPlay: practiceState.canPractice,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _PracticeGridTile(
                                    spec: drills[1],
                                    canPlay: practiceState.canPractice,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _PracticeGridTile(
                                    spec: drills[2],
                                    canPlay: practiceState.canPractice,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _PracticeGridTile(
                                    spec: drills[3],
                                    canPlay: practiceState.canPractice,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            speedCard,
                          ],
                        );
                      },
                    ),
                  ),
                ),

                // Recent activity
                if (practiceState.results.isNotEmpty) ...[
                  _constrainedSliver(
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 24, 18, 12),
                      child: Row(
                        children: [
                          Container(
                            width: 4,
                            height: 18,
                            decoration: BoxDecoration(
                              color: LudiColors.gold,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            AppI18n.t('practice.recentActivity'),
                            style: LudiText.title(color: LudiColors.ink),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _constrainedSliver(
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: _RecentActivityList(
                        results: practiceState.results.reversed.take(5).toList(),
                      ),
                    ),
                  ),
                ],

                // Bottom padding
                const SliverToBoxAdapter(child: SizedBox(height: 80)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static void _startPractice(
    BuildContext context,
    Widget screen,
    PracticeState practiceState,
  ) {
    if (!practiceState.canPractice) {
      _showUpgradeDialog(context);
      return;
    }
    if (!practiceState.useAttempt()) {
      _showUpgradeDialog(context);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: practiceState,
          child: screen,
        ),
      ),
    );
  }

  static void _showUpgradeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: LudiColors.ivoryElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: LudiColors.goldTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.lock_rounded,
                color: LudiColors.gold,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                AppI18n.t('practice.dailyLimitReached'),
                style: ludiFont(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: LudiColors.ink,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          AppI18n.t('practice.dailyLimitDesc').replaceAll(
            '{n}',
            PracticeState.freeAttemptsPerDay.toString(),
          ),
          style: LudiText.subtitle(color: LudiColors.inkSecondary),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(
              AppI18n.t('practice.maybeLater'),
              style: ludiFont(
                color: LudiColors.inkMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Ludi3DButton.gold(
            label: AppI18n.t('settings.upgradeToPro'),
            expand: false,
            height: 44,
            lipHeight: 3,
            fontSize: 14,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            onPressed: () {
              Navigator.pop(dialogCtx);
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PaywallScreen()),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DrillSpec {
  const _DrillSpec({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.accuracy,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final double? accuracy;
  final VoidCallback onTap;
}

class _PracticeGridTile extends StatelessWidget {
  const _PracticeGridTile({required this.spec, required this.canPlay});

  final _DrillSpec spec;
  final bool canPlay;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: spec.onTap,
      child: LudiCard(
        bottomLip: true,
        padding: const EdgeInsets.all(15),
        borderRadius: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: spec.color.withAlpha(24),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: spec.color.withAlpha(65),
                      width: 1.2,
                    ),
                  ),
                  child: Icon(spec.icon, color: spec.color, size: 23),
                ),
                const Spacer(),
                if (spec.accuracy != null && spec.accuracy! > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: spec.color.withAlpha(20),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: spec.color.withAlpha(55)),
                    ),
                    child: Text(
                      '${(spec.accuracy! * 100).round()}%',
                      style: ludiFont(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: spec.color,
                      ),
                    ),
                  )
                else
                  Icon(
                    canPlay
                        ? Icons.chevron_right_rounded
                        : Icons.lock_outline_rounded,
                    color: canPlay
                        ? LudiColors.inkMuted
                        : LudiColors.warmBorderStrong,
                    size: 21,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              spec.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ludiFont(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: LudiColors.ink,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              spec.subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ludiFont(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: LudiColors.inkSecondary,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyAttemptsCard extends StatelessWidget {
  final int attemptsRemaining;
  final bool isPremium;

  const _DailyAttemptsCard({
    required this.attemptsRemaining,
    required this.isPremium,
  });

  @override
  Widget build(BuildContext context) {
    final lipColor = isPremium ? LudiColors.goldLip : LudiColors.jadeLip;
    return Container(
      decoration: BoxDecoration(
        color: lipColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: LudiShadows.card,
      ),
      padding: const EdgeInsets.only(bottom: 3.5),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: isPremium
              ? const LinearGradient(
                  colors: [LudiColors.gold, LudiColors.goldBright],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : const LinearGradient(
                  colors: [LudiColors.jade, LudiColors.jadeBright],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withAlpha(35), width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(40),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                isPremium
                    ? Icons.all_inclusive_rounded
                    : Icons.local_fire_department_rounded,
                color: Colors.white,
                size: 23,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isPremium
                        ? AppI18n.t('practice.unlimitedPractice')
                        : AppI18n.t('practice.dailyPractice'),
                    style: ludiFont(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    isPremium
                        ? AppI18n.t('practice.proUnlimitedDesc')
                        : AppI18n.t('practice.sessionsRemaining')
                              .replaceAll(
                                '{remaining}',
                                attemptsRemaining.toString(),
                              )
                              .replaceAll(
                                '{total}',
                                PracticeState.freeAttemptsPerDay.toString(),
                              ),
                    style: ludiFont(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withAlpha(225),
                    ),
                  ),
                ],
              ),
            ),
            if (!isPremium)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(PracticeState.freeAttemptsPerDay, (i) {
                  final available = i < attemptsRemaining;
                  return Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.only(left: 5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: available
                          ? Colors.white
                          : Colors.white.withAlpha(60),
                      border: Border.all(
                        color: Colors.white.withAlpha(185),
                        width: 1.5,
                      ),
                    ),
                  );
                }),
              ),
          ],
        ),
      ),
    );
  }
}

class _WeaknessCard extends StatelessWidget {
  final PracticeState practiceState;

  const _WeaknessCard({required this.practiceState});

  @override
  Widget build(BuildContext context) {
    final report = practiceState.weaknessReport;
    if (report.weakestTiles.isEmpty && report.weakestCategories.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LudiColors.goldTint,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LudiColors.goldBorder, width: 1.25),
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
              const SizedBox(width: 8),
              Text(
                AppI18n.t('practice.recommended'),
                style: ludiFont(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: LudiColors.goldText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (report.weakestTiles.isNotEmpty)
            Row(
              children: [
                Text(
                  AppI18n.t('practice.weakTiles'),
                  style: ludiFont(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: LudiColors.inkSecondary,
                  ),
                ),
                const SizedBox(width: 4),
                ...report.weakestTiles
                    .take(3)
                    .map((tile) => MahjongTile(tileId: tile, size: 28)),
              ],
            ),
          if (report.weakestCategories.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              AppI18n.t('practice.focusOn').replaceAll(
                '{categories}',
                report.weakestCategories.take(2).join(', '),
              ),
              style: ludiFont(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: LudiColors.inkSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Flagship emerald baize hero card for the 4-Player HK Mahjong Practice Table
/// with sculpted 3D tile preview and AI Coach Review badge.
class _TablePracticeCard extends StatelessWidget {
  const _TablePracticeCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isZh = AppI18n.current == DisplayLang.zh;

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: LudiColors.tableRim,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: LudiColors.tableFeltDark.withAlpha(78),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.only(bottom: 5),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(22),
            child: Ink(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    LudiColors.tableFeltLight,
                    LudiColors.tableFelt,
                    LudiColors.tableFeltDark,
                  ],
                  stops: [0.0, 0.55, 1.0],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: LudiColors.goldBright.withAlpha(125),
                  width: 1.4,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(21),
                child: Stack(
                  children: [
                    // Subtle ambient baize spotlight
                    Positioned(
                      right: -24,
                      top: -28,
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withAlpha(14),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top badges: HK 4-Player Felt Preview + AI Coach Review Included
                          Wrap(
                            spacing: 7,
                            runSpacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withAlpha(55),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withAlpha(55),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.table_restaurant_rounded,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        isZh ? '香港四人牌桌' : '4-Player HK Table',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ludiFont(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      LudiColors.goldGlow,
                                      LudiColors.gold,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withAlpha(90),
                                    width: 0.9,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        isZh
                                            ? '附 AI 教練復盤'
                                            : 'AI Coach Review Included',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ludiFont(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 13),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppI18n.t('table.play'),
                                      style: ludiFont(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                        height: 1.15,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      AppI18n.t('table.playDesc'),
                                      style: ludiFont(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white.withAlpha(220),
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              // Mini fanned 3D HK Mahjong tiles preview
                              SizedBox(
                                width: 78,
                                height: 48,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  alignment: Alignment.center,
                                  children: [
                                    Positioned(
                                      left: 0,
                                      top: 5,
                                      child: Transform.rotate(
                                        angle: -0.16,
                                        child: const MahjongTile(
                                          tileId: 'm1',
                                          size: 27,
                                        ),
                                      ),
                                    ),
                                    const Positioned(
                                      left: 22,
                                      top: 1,
                                      child: MahjongTile(
                                        tileId: 'p5',
                                        size: 28,
                                      ),
                                    ),
                                    Positioned(
                                      left: 44,
                                      top: 5,
                                      child: Transform.rotate(
                                        angle: 0.16,
                                        child: const MahjongTile(
                                          tileId: 'red',
                                          size: 27,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: Colors.white.withAlpha(32),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withAlpha(65),
                                    width: 1,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Colors.white,
                                  size: 19,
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
    );
  }
}

class _PracticeModeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final double? accuracy;
  final int? speedBest;
  final bool canPlay;
  final VoidCallback onTap;

  const _PracticeModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.accuracy,
    this.speedBest,
    required this.canPlay,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: LudiCard(
        bottomLip: true,
        padding: const EdgeInsets.all(15),
        borderRadius: 18,
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withAlpha(24),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: color.withAlpha(65), width: 1.25),
              ),
              child: Icon(icon, color: color, size: 25),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: ludiFont(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: LudiColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: ludiFont(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: LudiColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (accuracy != null && accuracy! > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: color.withAlpha(22),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withAlpha(55)),
                ),
                child: Text(
                  '${(accuracy! * 100).round()}%',
                  style: ludiFont(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
            ] else if (speedBest != null && speedBest! > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: color.withAlpha(22),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withAlpha(55)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.emoji_events_rounded, size: 14, color: color),
                    const SizedBox(width: 4),
                    Text(
                      '$speedBest',
                      style: ludiFont(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(width: 8),
            Icon(
              canPlay ? Icons.chevron_right_rounded : Icons.lock_outline_rounded,
              color: canPlay ? LudiColors.inkMuted : LudiColors.warmBorderStrong,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentActivityList extends StatelessWidget {
  final List<dynamic> results;

  const _RecentActivityList({required this.results});

  String _drillLabel(String type) {
    switch (type) {
      case 'recognition':
        return AppI18n.t('practice.tileRecognition');
      case 'matching':
        return AppI18n.t('practice.tileMatching');
      case 'sorting':
        return AppI18n.t('practice.sequenceSorting');
      case 'rules':
        return AppI18n.t('practice.rulesQuiz');
      case 'speed':
        return AppI18n.t('practice.speedChallenge');
      default:
        return type;
    }
  }

  IconData _drillIcon(String type) {
    switch (type) {
      case 'recognition':
        return Icons.visibility_rounded;
      case 'matching':
        return Icons.category_rounded;
      case 'sorting':
        return Icons.sort_rounded;
      case 'rules':
        return Icons.quiz_rounded;
      case 'speed':
        return Icons.bolt_rounded;
      default:
        return Icons.play_arrow_rounded;
    }
  }

  Color _drillColor(String type) {
    switch (type) {
      case 'recognition':
        return LudiColors.jade;
      case 'matching':
        return LudiColors.sky;
      case 'sorting':
        return LudiColors.gold;
      case 'rules':
        return LudiColors.plum;
      case 'speed':
        return LudiColors.ember;
      default:
        return LudiColors.inkSecondary;
    }
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return AppI18n.t('practice.justNow');
    if (diff.inMinutes < 60) {
      return AppI18n.t(
        'practice.minutesAgo',
      ).replaceAll('{n}', diff.inMinutes.toString());
    }
    if (diff.inHours < 24) {
      return AppI18n.t(
        'practice.hoursAgo',
      ).replaceAll('{n}', diff.inHours.toString());
    }
    return AppI18n.t(
      'practice.daysAgo',
    ).replaceAll('{n}', diff.inDays.toString());
  }

  @override
  Widget build(BuildContext context) {
    return LudiCard(
      padding: EdgeInsets.zero,
      borderRadius: 18,
      child: Column(
        children: results.asMap().entries.map((entry) {
          final index = entry.key;
          final r = entry.value;
          final isLast = index == results.length - 1;
          final color = _drillColor(r.drillType);
          final percentage = (r.accuracy * 100).round();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: color.withAlpha(22),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        _drillIcon(r.drillType),
                        color: color,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _drillLabel(r.drillType),
                            style: ludiFont(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: LudiColors.ink,
                            ),
                          ),
                          Text(
                            _timeAgo(r.timestamp),
                            style: ludiFont(
                              fontSize: 11.5,
                              color: LudiColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      r.drillType == 'speed'
                          ? AppI18n.t('practice.tilesCount').replaceAll(
                              '{count}',
                              r.correctAnswers.toString(),
                            )
                          : '$percentage%',
                      style: ludiFont(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isLast)
                const Divider(
                  height: 1,
                  indent: 66,
                  endIndent: 16,
                  color: LudiColors.divider,
                ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

// ── Wrong Answer Practice Card ──
class _WrongAnswerPracticeCard extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  final VoidCallback onViewAll;

  const _WrongAnswerPracticeCard({
    required this.count,
    required this.onTap,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: LudiColors.coralTint,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: LudiColors.coralBorder, width: 1.25),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: LudiColors.coral.withAlpha(24),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                color: LudiColors.coralText,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppI18n.t('practice.reviewMistakes'),
                    style: ludiFont(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: LudiColors.coralText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppI18n.t('practice.reviewMistakesDesc').replaceAll(
                      '{count}',
                      count.toString(),
                    ),
                    style: ludiFont(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: LudiColors.coral,
                    ),
                  ),
                  GestureDetector(
                    onTap: onViewAll,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${AppI18n.t('community.viewAll')} ($count)',
                        style: ludiFont(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: LudiColors.coralText,
                          decoration: TextDecoration.underline,
                          decorationColor: LudiColors.coralText,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: LudiColors.coralText,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}
