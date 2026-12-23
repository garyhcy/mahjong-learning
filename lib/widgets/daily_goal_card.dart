import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../providers/game_state.dart';
import '../services/app_i18n.dart';
import '../services/audio_service.dart';
import '../theme/ludi_theme.dart';

/// Compact "today" quest card for Home: streak flame emblem, circular daily
/// completion pill, glossy emerald progress bars, tactile 3D gold XP claim
/// buttons, and a single full-width start CTA.
class DailyGoalCard extends StatelessWidget {
  const DailyGoalCard({
    super.key,
    required this.game,
    required this.onStartLesson,
  });

  final GameState game;
  final VoidCallback onStartLesson;

  @override
  Widget build(BuildContext context) {
    final tasks = <_GoalTask>[
      _GoalTask(
        id: 'complete_lesson',
        icon: Icons.menu_book_rounded,
        label: AppI18n.t('social.taskCompleteLesson'),
        progress: game.lessonCompletedToday.clamp(0, 1),
        target: 1,
        reward: 5,
        claimed: game.dailyTasks['complete_lesson_claimed'] == 1,
      ),
      _GoalTask(
        id: 'streak_3',
        icon: Icons.bolt_rounded,
        label: AppI18n.t('social.taskStreak3'),
        progress: game.consecutiveCorrect.clamp(0, 3),
        target: 3,
        reward: 10,
        claimed: game.dailyTasks['streak_3_claimed'] == 1,
      ),
      _GoalTask(
        id: 'earn_50xp',
        icon: Icons.stars_rounded,
        label: AppI18n.t('social.taskEarn50xp'),
        progress: game.dailyXpEarned.clamp(0, 50),
        target: 50,
        reward: 15,
        claimed: game.dailyTasks['earn_50xp_claimed'] == 1,
      ),
    ];
    final doneCount = tasks.where((task) => task.done).length;
    final allDone = doneCount == tasks.length;
    final overallFraction = tasks.isEmpty ? 0.0 : doneCount / tasks.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: LudiCard(
            bottomLip: true,
            borderRadius: 20,
            borderColor: allDone ? LudiColors.jadeBorder : LudiColors.warmBorder,
            lipColor: allDone
                ? LudiColors.jadeBorder
                : LudiColors.warmBorderStrong,
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFFF4E6), LudiColors.emberTint],
                        ),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: LudiColors.ember.withAlpha(70),
                          width: 1.25,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: LudiColors.ember.withAlpha(28),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.local_fire_department_rounded,
                        color: LudiColors.ember,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppI18n.t(
                              'home.dayStreak',
                            ).replaceAll('{n}', '${game.streak}'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ludiFont(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: LudiColors.ink,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppI18n.t('home.todayGoal'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ludiFont(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: LudiColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _CircularGoalPill(
                      doneCount: doneCount,
                      totalCount: tasks.length,
                      fraction: overallFraction,
                      allDone: allDone,
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        LudiColors.divider.withAlpha(40),
                        LudiColors.divider,
                        LudiColors.divider.withAlpha(40),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                ...tasks.map((task) => _taskRow(context, task)),
                const SizedBox(height: 12),
                Ludi3DButton(
                  label: AppI18n.t('home.startLesson'),
                  icon: Icons.play_arrow_rounded,
                  height: 46,
                  lipHeight: 4,
                  borderRadius: 14,
                  fontSize: 15,
                  onPressed: onStartLesson,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _taskRow(BuildContext context, _GoalTask task) {
    final fraction = (task.progress / task.target).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: task.done ? LudiColors.jadeTint : LudiColors.ivorySurface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: task.done
                    ? LudiColors.jadeBorder
                    : LudiColors.warmBorder,
                width: 1,
              ),
            ),
            child: Icon(
              task.icon,
              size: 17,
              color: task.done ? LudiColors.jade : LudiColors.inkMuted,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.label,
                  style: ludiFont(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: LudiColors.ink,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                RepaintBoundary(
                  child: _GlossyEmeraldBar(
                    fraction: fraction,
                    completed: task.done,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 78,
            child: Align(
              alignment: Alignment.centerRight,
              child: task.claimed
                  ? Container(
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(
                        color: LudiColors.jadeTint,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: LudiColors.jade,
                        size: 17,
                      ),
                    )
                  : task.done
                  ? _GoldClaimButton(
                      reward: task.reward,
                      onClaim: () {
                        AudioService().playCorrect();
                        game.claimDailyTaskReward(task.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '+${task.reward} XP',
                              style: ludiFont(
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            duration: const Duration(seconds: 2),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: LudiColors.jadeDeep,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        );
                      },
                    )
                  : Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: LudiColors.ivorySurface,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${task.progress}/${task.target}',
                        style: ludiFont(
                          fontSize: 11.5,
                          color: LudiColors.inkSecondary,
                          fontWeight: FontWeight.w800,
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

/// Sleek circular progress ring pill in the DailyGoalCard header.
class _CircularGoalPill extends StatelessWidget {
  const _CircularGoalPill({
    required this.doneCount,
    required this.totalCount,
    required this.fraction,
    required this.allDone,
  });

  final int doneCount;
  final int totalCount;
  final double fraction;
  final bool allDone;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: allDone ? LudiColors.jadeTint : LudiColors.ivorySurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: allDone ? LudiColors.jadeBorder : LudiColors.warmBorder,
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 17,
              height: 17,
              child: CustomPaint(
                painter: _MiniRingPainter(
                  fraction: fraction,
                  trackColor: allDone
                      ? LudiColors.jadeBorder
                      : LudiColors.warmBorderStrong,
                  progressColor: allDone ? LudiColors.jade : LudiColors.gold,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$doneCount / $totalCount',
              style: ludiFont(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: allDone ? LudiColors.jadeDeep : LudiColors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniRingPainter extends CustomPainter {
  const _MiniRingPainter({
    required this.fraction,
    required this.trackColor,
    required this.progressColor,
  });

  final double fraction;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - 3) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );

    if (fraction > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * fraction.clamp(0.0, 1.0),
        false,
        Paint()
          ..color = progressColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_MiniRingPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor;
}

/// 10px thick rounded progress bar with an emerald gradient and crisp top sheen.
class _GlossyEmeraldBar extends StatelessWidget {
  const _GlossyEmeraldBar({required this.fraction, required this.completed});

  final double fraction;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final clamped = fraction.clamp(0.0, 1.0);
    return Container(
      height: 10,
      decoration: BoxDecoration(
        color: LudiColors.ivorySurface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: LudiColors.warmBorder, width: 0.9),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final fillWidth = clamped <= 0
              ? 0.0
              : (constraints.maxWidth * clamped).clamp(
                  10.0,
                  constraints.maxWidth,
                );
          return Align(
            alignment: Alignment.centerLeft,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              width: fillWidth,
              height: 10,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                gradient: LinearGradient(
                  colors: completed
                      ? const [LudiColors.jade, LudiColors.jadeGlow]
                      : const [LudiColors.jadeBright, LudiColors.jadeGlow],
                ),
              ),
              child: fillWidth > 6
                  ? Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        height: 3,
                        margin: const EdgeInsets.fromLTRB(3, 1.5, 3, 0),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(88),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}

/// Tactile 3D gleaming gold XP reward claim pill button.
class _GoldClaimButton extends StatefulWidget {
  const _GoldClaimButton({required this.reward, required this.onClaim});

  final int reward;
  final VoidCallback onClaim;

  @override
  State<_GoldClaimButton> createState() => _GoldClaimButtonState();
}

class _GoldClaimButtonState extends State<_GoldClaimButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onClaim,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 65),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(top: _pressed ? 2.5 : 0),
        child: Container(
          decoration: BoxDecoration(
            color: LudiColors.goldLip,
            borderRadius: BorderRadius.circular(11),
            boxShadow: [
              BoxShadow(
                color: LudiColors.gold.withAlpha(70),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: EdgeInsets.only(bottom: _pressed ? 0 : 2.5),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [LudiColors.goldGlow, LudiColors.gold],
              ),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: Colors.white.withAlpha(90),
                width: 0.9,
              ),
            ),
            child: Text(
              '+${widget.reward} XP',
              style: ludiFont(
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GoalTask {
  const _GoalTask({
    required this.id,
    required this.icon,
    required this.label,
    required this.progress,
    required this.target,
    required this.reward,
    required this.claimed,
  });

  final String id;
  final IconData icon;
  final String label;
  final int progress;
  final int target;
  final int reward;
  final bool claimed;

  bool get done => progress >= target;
}
