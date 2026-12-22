import 'package:flutter/material.dart';

import '../providers/game_state.dart';
import '../services/app_i18n.dart';
import '../theme/ludi_theme.dart';

/// Compact "today" card for Home: streak, the three daily tasks and a single
/// start button. Mirrors the claim rules used on the Community tab; the game
/// state stays the single owner of progress and rewards.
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: LudiCard(
            bottomLip: true,
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: LudiColors.emberTint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: LudiColors.ember.withAlpha(55),
                        ),
                      ),
                      child: const Icon(
                        Icons.local_fire_department_rounded,
                        color: LudiColors.ember,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppI18n.t(
                              'home.dayStreak',
                            ).replaceAll('{n}', '${game.streak}'),
                            style: ludiFont(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                              color: LudiColors.ink,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            AppI18n.t('home.todayGoal'),
                            style: ludiFont(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: LudiColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    LudiBadge(
                      label: '$doneCount / ${tasks.length}',
                      backgroundColor: allDone
                          ? LudiColors.jadeTint
                          : LudiColors.ivorySurface,
                      foregroundColor: allDone
                          ? LudiColors.jadeDeep
                          : LudiColors.inkSecondary,
                      borderColor: allDone
                          ? LudiColors.jadeBorder
                          : LudiColors.warmBorder,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  height: 1,
                  color: LudiColors.divider,
                ),
                const SizedBox(height: 8),
                ...tasks.map((task) => _taskRow(context, task)),
                const SizedBox(height: 10),
                Ludi3DButton(
                  label: AppI18n.t('home.startLesson'),
                  icon: Icons.play_arrow_rounded,
                  height: 44,
                  lipHeight: 3.5,
                  borderRadius: 13,
                  fontSize: 14,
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
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: task.done ? LudiColors.jadeTint : LudiColors.ivorySurface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              task.icon,
              size: 16,
              color: task.done ? LudiColors.jade : LudiColors.inkMuted,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.label,
                  style: ludiFont(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: LudiColors.ink,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 5,
                    backgroundColor: LudiColors.ivorySurface,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      task.done ? LudiColors.jade : LudiColors.jadeBright,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 72,
            child: Align(
              alignment: Alignment.centerRight,
              child: task.claimed
                  ? const Icon(
                      Icons.check_circle_rounded,
                      color: LudiColors.jade,
                      size: 21,
                    )
                  : task.done
                  ? _claimChip(context, task)
                  : Text(
                      '${task.progress}/${task.target}',
                      style: ludiFont(
                        fontSize: 11.5,
                        color: LudiColors.inkMuted,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _claimChip(BuildContext context, _GoalTask task) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        game.claimDailyTaskReward(task.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '+${task.reward} XP',
              style: ludiFont(fontWeight: FontWeight.w800, color: Colors.white),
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
      child: Container(
        decoration: BoxDecoration(
          color: LudiColors.goldLip,
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.only(bottom: 2),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: LudiColors.gold,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '+${task.reward} XP',
            style: ludiFont(
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              color: Colors.white,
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
