import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/community/achievement_display.dart';
import '../models/community/avatar_option.dart';
import '../models/community/leaderboard_entry.dart';
import '../models/community/league_tier.dart';
import '../providers/game_state.dart';
import '../services/app_i18n.dart';
import '../services/firebase_service.dart';
import '../services/leaderboard_merge.dart';
import '../theme/ludi_theme.dart';
import '../widgets/mascot_widget.dart';
import 'community/all_achievements_page.dart';
import 'community/all_leaderboard_page.dart';
import 'community/avatar_selection_page.dart';
import 'community/league_detail_page.dart';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();
    final userXp = game.xp;
    final userStreak = game.streak;
    final completedCount = game.completedLessons;
    final nickname = game.nickname;
    final league = getLeague(userXp);

    return Scaffold(
      backgroundColor: LudiColors.ivoryTop,
      body: Stack(
        children: [
          const LudiIvoryBackdrop(),
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 40),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProfileHeader(context, nickname, league, game),
                      const SizedBox(height: 16),
                      _buildLeagueCard(context, league, userXp),
                      const SizedBox(height: 14),
                      _buildStatsRow(userXp, userStreak, completedCount),
                      const SizedBox(height: 22),
                      _buildAchievementsSection(context),
                      const SizedBox(height: 22),
                      _buildLeaderboardSection(context, userXp, nickname, game),
                      const SizedBox(height: 22),
                      _buildFriendsSection(context, game),
                      const SizedBox(height: 24),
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

  // ─── Profile Header ───
  Widget _buildProfileHeader(
    BuildContext context,
    String nickname,
    LeagueTier league,
    GameState game,
  ) {
    final avatar = getAvatarOption(game.avatarId);
    return LudiCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 20,
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AvatarSelectionPage()),
              );
            },
            child: MascotWidget(
              expression: avatar.expression,
              size: 58,
              framed: true,
              backdropColor: LudiColors.jadeTint,
              ringColor: avatar.frameColor,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => _showNicknameDialog(context, game),
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          nickname,
                          style: ludiFont(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: LudiColors.ink,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: LudiColors.jadeTint,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: LudiColors.jadeBorder),
                        ),
                        child: const Icon(
                          Icons.edit_rounded,
                          size: 14,
                          color: LudiColors.jade,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 5,
                  children: [
                    _miniMetaPill(
                      text: '${league.emoji} ${AppI18n.t(league.name)}',
                      bg: league.color.withAlpha(24),
                      fg: Color.lerp(league.color, LudiColors.ink, 0.35)!,
                      border: league.color.withAlpha(70),
                    ),
                    _miniMetaPill(
                      text: game.playerId ?? 'LD----',
                      bg: LudiColors.ivorySurface,
                      fg: LudiColors.inkSecondary,
                      border: LudiColors.warmBorder,
                    ),
                    _miniMetaPill(
                      text:
                          '${AppI18n.t('community.skill')} ${game.skillRating}',
                      bg: LudiColors.jadeTint,
                      fg: LudiColors.jadeDeep,
                      border: LudiColors.jadeBorder,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniMetaPill({
    required String text,
    required Color bg,
    required Color fg,
    required Color border,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border, width: 1),
      ),
      child: Text(
        text,
        style: ludiFont(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }

  // ─── Nickname Edit Dialog ───
  void _showNicknameDialog(BuildContext context, GameState game) {
    final controller = TextEditingController(text: game.nickname);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: LudiColors.ivoryElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppI18n.t('settings.editNickname'),
          style: ludiFont(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: LudiColors.ink,
          ),
        ),
        content: TextField(
          controller: controller,
          maxLength: 16,
          decoration: InputDecoration(
            hintText: AppI18n.t('settings.enterNickname'),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: LudiColors.jade, width: 2),
            ),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              AppI18n.t('common.cancel'),
              style: ludiFont(
                color: LudiColors.inkMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                game.setNickname(name);
              }
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: LudiColors.jade,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              AppI18n.t('common.save'),
              style: ludiFont(color: Colors.white, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  // ─── League Card (dynamic, tappable) ───
  Widget _buildLeagueCard(BuildContext context, LeagueTier league, int xp) {
    final span = (league.maxXp - league.minXp).clamp(1, 1000000);
    final progress = ((xp - league.minXp) / span).clamp(0.0, 1.0);
    final remaining = (league.maxXp - xp).clamp(0, league.maxXp);

    return GestureDetector(
      onTap: () {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const LeagueDetailPage()));
      },
      child: LudiCard(
        bottomLip: true,
        borderRadius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        league.color.withAlpha(42),
                        league.color.withAlpha(18),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: league.color.withAlpha(85),
                      width: 1.25,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      league.emoji,
                      style: const TextStyle(fontSize: 25),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppI18n.t(league.name),
                        style: ludiFont(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                          color: LudiColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        remaining > 0
                            ? '$xp / ${league.maxXp} XP'
                            : AppI18n.t('community.keepLearning'),
                        style: ludiFont(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: LudiColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: LudiColors.inkMuted,
                  size: 22,
                ),
              ],
            ),
            const SizedBox(height: 13),
            Container(
              height: 9,
              decoration: BoxDecoration(
                color: LudiColors.ivorySurface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: LudiColors.warmBorder, width: 0.9),
              ),
              clipBehavior: Clip.antiAlias,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final fillW = progress <= 0
                      ? 0.0
                      : (constraints.maxWidth * progress).clamp(
                          9.0,
                          constraints.maxWidth,
                        );
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      width: fillW,
                      height: 9,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        gradient: LinearGradient(
                          colors: [
                            league.color,
                            Color.lerp(league.color, Colors.white, 0.22)!,
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$xp XP',
                  style: ludiFont(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: LudiColors.inkMuted,
                  ),
                ),
                Text(
                  '${league.maxXp} XP',
                  style: ludiFont(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: LudiColors.inkMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Stats Row ───
  Widget _buildStatsRow(int xp, int streak, int completedCount) {
    return LudiCard(
      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
      borderRadius: 18,
      child: Row(
        children: [
          Expanded(
            child: _statItem(
              icon: Icons.bolt_rounded,
              iconColor: LudiColors.gold,
              iconBg: LudiColors.goldTint,
              label: AppI18n.t('community.totalXp'),
              value: '$xp',
            ),
          ),
          _statDivider(),
          Expanded(
            child: _statItem(
              icon: Icons.local_fire_department_rounded,
              iconColor: LudiColors.ember,
              iconBg: LudiColors.emberTint,
              label: AppI18n.t('community.streak'),
              value: '$streak',
            ),
          ),
          _statDivider(),
          Expanded(
            child: _statItem(
              icon: Icons.check_circle_rounded,
              iconColor: LudiColors.jade,
              iconBg: LudiColors.jadeTint,
              label: AppI18n.t('community.completed'),
              value: '$completedCount',
            ),
          ),
        ],
      ),
    );
  }

  Widget _statItem({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String label,
    required String value,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
          child: Icon(icon, color: iconColor, size: 19),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: ludiFont(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: LudiColors.ink,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ludiFont(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: LudiColors.inkMuted,
          ),
        ),
      ],
    );
  }

  Widget _statDivider() {
    return Container(width: 1, height: 42, color: LudiColors.divider);
  }

  Widget _sectionHeader({
    required String title,
    Color accentColor = LudiColors.jade,
    Widget? badge,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: accentColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LudiText.title(color: LudiColors.ink),
                ),
              ),
              if (badge != null) ...[const SizedBox(width: 8), badge],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing],
      ],
    );
  }

  // ─── Achievements Section ───
  Widget _buildAchievementsSection(BuildContext context) {
    final game = context.watch<GameState>();
    final unlocked = allAchievements
        .where((a) => game.unlockedAchievements.contains(a.id))
        .toList();
    final showcase = (unlocked.isNotEmpty ? unlocked : allAchievements)
        .take(3)
        .toList();
    final unlockedCount = unlocked.length;
    final total = allAchievements.length;

    return Column(
      children: [
        _sectionHeader(
          title: AppI18n.t('community.achievements'),
          accentColor: LudiColors.gold,
          badge: LudiBadge(
            label: '$unlockedCount/$total',
            fontSize: 11,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          ),
          trailing: GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AllAchievementsPage()),
              );
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppI18n.t('community.viewAll'),
                  style: ludiFont(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: LudiColors.jade,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: LudiColors.jade,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 11),
        LudiCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          borderRadius: 18,
          child: Row(
            children: showcase
                .map(
                  (a) => Expanded(
                    child: _achievementBadge(
                      a,
                      game.unlockedAchievements.contains(a.id),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _achievementBadge(AchievementDisplay achievement, bool isUnlocked) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: isUnlocked
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFFFBF0), LudiColors.goldTint],
                    )
                  : null,
              color: isUnlocked ? null : LudiColors.ivorySurface,
              shape: BoxShape.circle,
              border: Border.all(
                color: isUnlocked
                    ? LudiColors.goldBright
                    : LudiColors.warmBorder,
                width: 2,
              ),
              boxShadow: isUnlocked ? LudiShadows.soft : null,
            ),
            child: Center(
              child: Text(
                achievement.emoji,
                style: const TextStyle(fontSize: 24),
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            AppI18n.t(achievement.title),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ludiFont(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: LudiColors.ink,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 1),
          Text(
            AppI18n.t(achievement.subtitle),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ludiFont(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: LudiColors.inkMuted,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ─── Leaderboard Section (with Top-3 Podium) ───
  Widget _buildLeaderboardSection(
    BuildContext context,
    int userXp,
    String nickname,
    GameState game,
  ) {
    final uid = FirebaseService.authenticatedUid;
    final region = game.region;
    final myPlayerId = game.playerId ?? '';

    return Column(
      children: [
        _sectionHeader(
          title: AppI18n.t('community.regionLeaderboard'),
          accentColor: LudiColors.jade,
          trailing: GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AllLeaderboardPage(
                    userXp: userXp,
                    nickname: nickname,
                    avatarEmoji: game.avatarEmoji,
                    uid: uid,
                    region: region,
                    myPlayerId: myPlayerId,
                  ),
                ),
              );
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppI18n.t('community.viewAll'),
                  style: ludiFont(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: LudiColors.jade,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: LudiColors.jade,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 11),
        LudiCard(
          bottomLip: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          borderRadius: 20,
          child: uid == null
              ? _leaderboardLoadingPlaceholder()
              : StreamBuilder<QuerySnapshot>(
                  stream: FirebaseService.getRegionLeaderboard(region),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return _leaderboardLoadingPlaceholder();
                    }
                    if (snapshot.hasError) {
                      return _leaderboardErrorPlaceholder(
                        snapshot.error.toString(),
                      );
                    }
                    final docs = snapshot.data?.docs ?? [];
                    final realDocs = docs
                        .where((d) => !d.id.startsWith('fake_'))
                        .toList();
                    final merged = generateAndMergeLeaderboard(
                      region: region,
                      realDocs: realDocs,
                      uid: uid,
                      nickname: nickname,
                      avatarEmoji: game.avatarEmoji,
                      userXp: userXp,
                      myPlayerId: myPlayerId,
                    );
                    if (merged.isEmpty) {
                      return _leaderboardEmptyPlaceholder();
                    }
                    final entries = merged;
                    final topEntries = entries.take(3).toList();
                    int myRank = 0;
                    for (int i = 0; i < entries.length; i++) {
                      if (entries[i].isCurrentUser) {
                        myRank = i + 1;
                        break;
                      }
                    }

                    if (topEntries.length == 3) {
                      return Column(
                        children: [
                          _buildTopThreePodium(topEntries),
                          if (myRank > 3) ...[
                            const Padding(
                              padding: EdgeInsets.fromLTRB(16, 12, 16, 6),
                              child: Divider(
                                height: 1,
                                color: LudiColors.divider,
                              ),
                            ),
                            _leaderboardRow(entries[myRank - 1]),
                          ],
                        ],
                      );
                    }

                    return Column(
                      children: [
                        ...topEntries.map((e) => _leaderboardRow(e)),
                        if (myRank > 3) _leaderboardRow(entries[myRank - 1]),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildTopThreePodium(List<LeaderboardEntry> top3) {
    final first = top3[0];
    final second = top3[1];
    final third = top3[2];

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: _podiumColumn(
              entry: second,
              rank: 2,
              podiumHeight: 54,
              medalColor: const Color(0xFF9EA7B3),
              podiumBg: const Color(0xFFF1F3F6),
              podiumBorder: const Color(0xFFD5DCE4),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _podiumColumn(
              entry: first,
              rank: 1,
              podiumHeight: 74,
              medalColor: LudiColors.gold,
              podiumBg: LudiColors.goldTint,
              podiumBorder: LudiColors.goldBorder,
              isChampion: true,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _podiumColumn(
              entry: third,
              rank: 3,
              podiumHeight: 42,
              medalColor: const Color(0xFFC07A45),
              podiumBg: const Color(0xFFFAF0E6),
              podiumBorder: const Color(0xFFE5C8AF),
            ),
          ),
        ],
      ),
    );
  }

  Widget _podiumColumn({
    required LeaderboardEntry entry,
    required int rank,
    required double podiumHeight,
    required Color medalColor,
    required Color podiumBg,
    required Color podiumBorder,
    bool isChampion = false,
  }) {
    final isUser = entry.isCurrentUser;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isChampion)
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Image.asset(
              'assets/images/crown.png',
              width: 24,
              height: 24,
              cacheWidth: 64,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
        Container(
          width: isChampion ? 54 : 46,
          height: isChampion ? 54 : 46,
          decoration: BoxDecoration(
            color: isUser ? LudiColors.jadeTint : LudiColors.ivorySurface,
            shape: BoxShape.circle,
            border: Border.all(
              color: isUser ? LudiColors.jade : medalColor,
              width: isChampion ? 2.8 : 2.2,
            ),
            boxShadow: LudiShadows.soft,
          ),
          child: Center(
            child: Text(
              entry.avatar,
              style: TextStyle(fontSize: isChampion ? 24 : 20),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          entry.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: ludiFont(
            fontSize: 12.5,
            fontWeight: isUser || isChampion
                ? FontWeight.w900
                : FontWeight.w700,
            color: isUser ? LudiColors.jadeDeep : LudiColors.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${entry.xp} XP',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ludiFont(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: isChampion ? LudiColors.goldText : LudiColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 7),
        Container(
          height: podiumHeight,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isUser ? LudiColors.jadeTint : podiumBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
            border: Border.all(
              color: isUser ? LudiColors.jadeBorder : podiumBorder,
              width: 1.25,
            ),
          ),
          child: Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: medalColor,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$rank',
              style: ludiFont(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _leaderboardLoadingPlaceholder() => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: CircularProgressIndicator(
        color: LudiColors.jade.withAlpha(140),
        strokeWidth: 2.2,
      ),
    ),
  );

  Widget _leaderboardErrorPlaceholder(String err) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
    child: Text(
      'Load failed: $err',
      style: ludiFont(fontSize: 12, color: LudiColors.coralText),
      textAlign: TextAlign.center,
    ),
  );

  Widget _leaderboardEmptyPlaceholder() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Text(
      AppI18n.t('community.noRegionPlayers'),
      style: ludiFont(fontSize: 13, color: LudiColors.inkMuted),
      textAlign: TextAlign.center,
    ),
  );

  // ─── Friends Section (real data) ───
  Widget _buildFriendsSection(BuildContext context, GameState game) {
    final uid = FirebaseService.authenticatedUid;
    if (uid == null) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          title: AppI18n.t('community.friends'),
          accentColor: LudiColors.sky,
          badge: StreamBuilder<QuerySnapshot>(
            stream: FirebaseService.getFriendRequests(uid),
            builder: (context, snap) {
              final count = snap.data?.docs.length ?? 0;
              if (count == 0) return const SizedBox.shrink();
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: LudiColors.coral,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: ludiFont(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              );
            },
          ),
          trailing: GestureDetector(
            onTap: () => _showAddFriendDialog(context, uid),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5.5),
              decoration: BoxDecoration(
                color: LudiColors.jadeTint,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: LudiColors.jadeBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.person_add_rounded,
                    size: 14,
                    color: LudiColors.jade,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    AppI18n.t('community.addAll'),
                    style: ludiFont(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: LudiColors.jadeDeep,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 11),
        // Pending requests
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseService.getFriendRequests(uid),
          builder: (context, snap) {
            final docs = snap.data?.docs ?? [];
            if (docs.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: LudiCard(
                padding: const EdgeInsets.symmetric(vertical: 8),
                borderRadius: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      child: Text(
                        AppI18n.t('community.friendRequests'),
                        style: ludiFont(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: LudiColors.inkSecondary,
                        ),
                      ),
                    ),
                    ...docs.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final fromUid = data['from'] as String? ?? '';
                      return FutureBuilder<Map<String, dynamic>?>(
                        future: FirebaseService.getUserProfile(fromUid),
                        builder: (context, psnap) {
                          final p = psnap.data;
                          return _friendRequestRow(
                            context,
                            requestId: doc.id,
                            name: (p?['nickname'] as String?) ?? 'Player',
                            avatar: (p?['avatarEmoji'] as String?) ?? '🐼',
                          );
                        },
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        ),
        // Friends list
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseService.getFriends(uid),
          builder: (context, snap) {
            final docs = snap.data?.docs ?? [];
            if (docs.isEmpty) {
              return LudiCard(
                padding: const EdgeInsets.symmetric(
                  vertical: 22,
                  horizontal: 16,
                ),
                borderRadius: 18,
                child: Center(
                  child: Text(
                    AppI18n.t('community.noFriends'),
                    style: ludiFont(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: LudiColors.inkMuted,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            return LudiCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              borderRadius: 18,
              child: Column(
                children: docs.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final doc = entry.value;
                  final data = doc.data() as Map<String, dynamic>;
                  final friendUid = data['friendUid'] as String? ?? doc.id;
                  return Column(
                    children: [
                      FutureBuilder<Map<String, dynamic>?>(
                        future: FirebaseService.getUserProfile(friendUid),
                        builder: (context, psnap) {
                          final p = psnap.data;
                          return _friendRow(
                            name: (p?['nickname'] as String?) ?? 'Player',
                            avatar: (p?['avatarEmoji'] as String?) ?? '🐼',
                            xp: (p?['xp'] as num?)?.toInt() ?? 0,
                            playerId: (p?['playerId'] as String?) ?? '',
                          );
                        },
                      ),
                      if (idx < docs.length - 1)
                        const Divider(
                          height: 1,
                          indent: 62,
                          endIndent: 14,
                          color: LudiColors.divider,
                        ),
                    ],
                  );
                }).toList(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _friendRequestRow(
    BuildContext context, {
    required String requestId,
    required String name,
    required String avatar,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: LudiColors.ivorySurface,
              shape: BoxShape.circle,
              border: Border.all(color: LudiColors.warmBorder),
            ),
            child: Center(
              child: Text(avatar, style: const TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: ludiFont(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: LudiColors.ink,
              ),
            ),
          ),
          GestureDetector(
            onTap: () async {
              try {
                await FirebaseService.acceptFriendRequest(requestId);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(AppI18n.t('community.accept')),
                      backgroundColor: LudiColors.jadeDeep,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: LudiColors.coral,
                    ),
                  );
                }
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: LudiColors.jade,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                AppI18n.t('community.accept'),
                style: ludiFont(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () async {
              try {
                await FirebaseService.rejectFriendRequest(requestId);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: LudiColors.coral,
                    ),
                  );
                }
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: LudiColors.ivorySurface,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: LudiColors.warmBorder),
              ),
              child: Text(
                AppI18n.t('community.reject'),
                style: ludiFont(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: LudiColors.inkSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _friendRow({
    required String name,
    required String avatar,
    required int xp,
    required String playerId,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: LudiColors.ivorySurface,
              shape: BoxShape.circle,
              border: Border.all(color: LudiColors.warmBorder),
            ),
            child: Center(
              child: Text(avatar, style: const TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: ludiFont(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: LudiColors.ink,
                  ),
                ),
                if (playerId.isNotEmpty)
                  Text(
                    playerId,
                    style: ludiFont(fontSize: 10.5, color: LudiColors.inkMuted),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: LudiColors.goldTint,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: LudiColors.goldBorder),
            ),
            child: Text(
              '$xp XP',
              style: ludiFont(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: LudiColors.goldText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddFriendDialog(BuildContext context, String? uid) {
    final controller = TextEditingController();
    final foundPlayer = ValueNotifier<Map<String, dynamic>?>(null);
    final searching = ValueNotifier<bool>(false);
    final errorMsg = ValueNotifier<String?>(null);
    Timer? debounce;

    void lookup(String code) {
      final trimmed = code.trim();
      if (trimmed.isEmpty) {
        foundPlayer.value = null;
        errorMsg.value = null;
        return;
      }
      debounce?.cancel();
      debounce = Timer(const Duration(milliseconds: 400), () async {
        searching.value = true;
        errorMsg.value = null;
        try {
          final player = await FirebaseService.getUserByPlayerId(trimmed);
          foundPlayer.value = player;
          if (player == null) {
            errorMsg.value = AppI18n.t('community.playerNotFound');
          }
        } catch (e) {
          errorMsg.value = 'Error: $e';
        } finally {
          searching.value = false;
        }
      });
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: LudiColors.ivoryElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            AppI18n.t('community.addFriend'),
            style: ludiFont(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: LudiColors.ink,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppI18n.t('community.addFriendDesc'),
                style: ludiFont(fontSize: 13, color: LudiColors.inkSecondary),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                decoration: InputDecoration(
                  hintText: AppI18n.t('community.playerNumberHint'),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: LudiColors.inkMuted,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: LudiColors.jade,
                      width: 2,
                    ),
                  ),
                ),
                onChanged: lookup,
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder<bool>(
                valueListenable: searching,
                builder: (_, loading, _) => loading
                    ? const Padding(
                        padding: EdgeInsets.all(8),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: LudiColors.jade,
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              ValueListenableBuilder<Map<String, dynamic>?>(
                valueListenable: foundPlayer,
                builder: (_, player, _) {
                  if (player != null) {
                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: LudiColors.jadeTint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: LudiColors.jadeBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                (player['avatarEmoji'] as String?) ?? '🐼',
                                style: const TextStyle(fontSize: 18),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (player['nickname'] as String?) ?? 'Player',
                                  style: ludiFont(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: LudiColors.ink,
                                  ),
                                ),
                                Text(
                                  (player['playerId'] as String?) ?? '',
                                  style: ludiFont(
                                    fontSize: 11,
                                    color: LudiColors.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return ValueListenableBuilder<String?>(
                    valueListenable: errorMsg,
                    builder: (_, err, _) => err != null
                        ? Text(
                            err,
                            style: ludiFont(
                              fontSize: 13,
                              color: LudiColors.coralText,
                            ),
                          )
                        : const SizedBox.shrink(),
                  );
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                debounce?.cancel();
                Navigator.pop(ctx);
              },
              child: Text(
                AppI18n.t('common.cancel'),
                style: ludiFont(
                  color: LudiColors.inkMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ValueListenableBuilder<Map<String, dynamic>?>(
              valueListenable: foundPlayer,
              builder: (_, player, _) => ElevatedButton.icon(
                onPressed: (player == null || uid == null)
                    ? null
                    : () async {
                        final targetUid = player['uid'] as String?;
                        if (targetUid == null) return;
                        try {
                          await FirebaseService.sendFriendRequest(
                            uid,
                            player['playerId'] as String,
                          );
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppI18n.t('community.friendRequestSent'),
                                  style: ludiFont(color: Colors.white),
                                ),
                                backgroundColor: LudiColors.jadeDeep,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                          }
                        } catch (e) {
                          String msg = 'Error: $e';
                          if (e.toString().contains('cannot_add_self')) {
                            msg = 'You cannot add yourself.';
                          } else if (e.toString().contains(
                            'request_already_sent',
                          )) {
                            msg = 'A request is already pending.';
                          }
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(msg),
                                backgroundColor: LudiColors.coral,
                              ),
                            );
                          }
                        }
                      },
                icon: const Icon(Icons.send_rounded, size: 16),
                label: Text(
                  AppI18n.t('community.send'),
                  style: ludiFont(fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: LudiColors.jade,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _leaderboardRow(LeaderboardEntry entry) {
    final isUser = entry.isCurrentUser;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: isUser ? LudiColors.jadeTint : Colors.transparent,
        borderRadius: BorderRadius.circular(13),
        border: isUser ? Border.all(color: LudiColors.jadeBorder) : null,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Text(
              '${entry.rank}',
              style: ludiFont(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: isUser ? LudiColors.jadeDeep : LudiColors.inkSecondary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isUser ? Colors.white : LudiColors.ivorySurface,
              shape: BoxShape.circle,
              border: Border.all(
                color: isUser ? LudiColors.jadeBorder : LudiColors.warmBorder,
              ),
            ),
            child: Center(
              child: Text(entry.avatar, style: const TextStyle(fontSize: 18)),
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
                        entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ludiFont(
                          fontSize: 14,
                          fontWeight: isUser
                              ? FontWeight.w800
                              : FontWeight.w700,
                          color: LudiColors.ink,
                        ),
                      ),
                    ),
                    if (entry.playerId.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: LudiColors.ivorySurface,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          entry.playerId,
                          style: ludiFont(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: LudiColors.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      '${entry.skillRating}',
                      style: ludiFont(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: LudiColors.inkSecondary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      AppI18n.t('community.skill'),
                      style: ludiFont(fontSize: 10.5, color: LudiColors.inkMuted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Text(
            '${entry.xp} XP',
            style: ludiFont(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: isUser ? LudiColors.jadeDeep : LudiColors.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
