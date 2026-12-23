import 'package:flutter/material.dart';

import '../game/hand_coach.dart';
import '../services/app_i18n.dart';
import '../theme/ludi_theme.dart';
import 'mahjong_tile.dart';

/// Interactive bilingual post-hand coaching debrief card displaying the
/// player's grade, verdict, and tile-illustrated Hong Kong Mahjong tips.
class TableCoachCard extends StatefulWidget {
  const TableCoachCard({
    super.key,
    required this.report,
    this.initiallyExpanded = true,
    this.compact = false,
  });

  final HandCoachReport report;
  final bool initiallyExpanded;
  final bool compact;

  @override
  State<TableCoachCard> createState() => _TableCoachCardState();
}

class _TableCoachCardState extends State<TableCoachCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final zh = AppI18n.current == DisplayLang.zh;
    final report = widget.report;
    final compact = widget.compact;

    return LudiCard(
      bottomLip: true,
      borderRadius: 20,
      borderColor: LudiColors.jadeBorder,
      lipColor: LudiColors.warmBorderStrong,
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header with Grade Medallion & Headline ──
          InkWell(
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(19),
              bottom: Radius.circular(_expanded ? 0 : 19),
            ),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Container(
              padding: EdgeInsets.fromLTRB(
                compact ? 12 : 16,
                compact ? 12 : 14,
                compact ? 12 : 16,
                compact ? 12 : 14,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    LudiColors.jadeTint.withAlpha(190),
                    LudiColors.ivoryElevated,
                  ],
                ),
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(19),
                  bottom: Radius.circular(_expanded ? 0 : 19),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _GradeMedallion(grade: report.grade, compact: compact),
                  SizedBox(width: compact ? 10 : 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  size: compact ? 13 : 14,
                                  color: LudiColors.jade,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  zh ? '牌局教練覆盤' : 'AI Hand Coach',
                                  style: ludiFont(
                                    fontSize: compact ? 10.5 : 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: LudiColors.jade,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
                            ),
                            if (report.totalTurns > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: LudiColors.ivoryElevated,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: LudiColors.warmBorder,
                                  ),
                                ),
                                child: Text(
                                  zh
                                      ? '${report.totalTurns} 巡'
                                      : '${report.totalTurns} ${report.totalTurns == 1 ? 'turn' : 'turns'}',
                                  style: ludiFont(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: LudiColors.inkSecondary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          report.headline(zh: zh),
                          style: ludiFont(
                            fontSize: compact ? 15 : 17,
                            fontWeight: FontWeight.w900,
                            color: LudiColors.jadeDeep,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          report.summary(zh: zh),
                          style: ludiFont(
                            fontSize: compact ? 11.5 : 12.5,
                            fontWeight: FontWeight.w600,
                            color: LudiColors.inkSecondary,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: LudiColors.inkSecondary,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),

          // ── Coaching Insights List ──
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: _expanded
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: EdgeInsets.fromLTRB(
                compact ? 10 : 14,
                compact ? 8 : 10,
                compact ? 10 : 14,
                compact ? 12 : 14,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < report.tips.length; i++) ...[
                    if (i > 0) SizedBox(height: compact ? 8 : 10),
                    _CoachTipItem(
                      tip: report.tips[i],
                      zh: zh,
                      compact: compact,
                    ),
                  ],
                ],
              ),
            ),
            secondChild: const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _GradeMedallion extends StatelessWidget {
  const _GradeMedallion({required this.grade, required this.compact});

  final String grade;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (top, bottom, border) = switch (grade) {
      'S' => (
          LudiColors.goldBright,
          LudiColors.gold,
          LudiColors.goldLip,
        ),
      'A' => (
          LudiColors.jadeBright,
          LudiColors.jade,
          LudiColors.jadeDeep,
        ),
      'B' => (
          LudiColors.sky,
          const Color(0xFF1F6696),
          const Color(0xFF184F75),
        ),
      _ => (
          LudiColors.coral,
          LudiColors.coralLip,
          const Color(0xFF8C251D),
        ),
    };

    final dim = compact ? 46.0 : 54.0;
    return Container(
      width: dim,
      height: dim,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [top, bottom],
        ),
        border: Border.all(color: border, width: 2.2),
        boxShadow: [
          BoxShadow(
            color: bottom.withAlpha(65),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        grade,
        style: ludiFont(
          fontSize: compact ? 22 : 26,
          fontWeight: FontWeight.w900,
          color: Colors.white,
          height: 1.0,
        ),
      ),
    );
  }
}

class _CoachTipItem extends StatelessWidget {
  const _CoachTipItem({
    required this.tip,
    required this.zh,
    required this.compact,
  });

  final CoachTip tip;
  final bool zh;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (bg, border, pillBg, pillFg, icon, label) = switch (tip.severity) {
      CoachSeverity.mistake => (
          LudiColors.coralTint,
          LudiColors.coralBorder,
          LudiColors.coral.withAlpha(28),
          LudiColors.coralText,
          Icons.error_outline_rounded,
          zh ? '關鍵失誤' : 'Key Fix',
        ),
      CoachSeverity.suggestion => (
          LudiColors.goldTint,
          LudiColors.goldBorder,
          LudiColors.gold.withAlpha(34),
          LudiColors.goldText,
          Icons.lightbulb_outline_rounded,
          zh ? '策略建議' : 'Pro Tip',
        ),
      CoachSeverity.praise => (
          LudiColors.jadeTint,
          LudiColors.jadeBorder,
          LudiColors.jade.withAlpha(28),
          LudiColors.jadeDeep,
          Icons.verified_rounded,
          zh ? '操作亮點' : 'Nice Play',
        ),
    };

    final hasVisualTiles =
        tip.playedTile != null || tip.suggestedTile != null;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 10 : 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: 1.15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 13, color: pillFg),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ludiFont(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: pillFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (tip.turn != null)
                Text(
                  zh ? '第 ${tip.turn} 巡' : 'Turn ${tip.turn}',
                  style: ludiFont(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: LudiColors.inkMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            tip.title(zh: zh),
            style: ludiFont(
              fontSize: compact ? 13 : 14,
              fontWeight: FontWeight.w900,
              color: LudiColors.ink,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            tip.body(zh: zh),
            style: ludiFont(
              fontSize: compact ? 11.5 : 12.5,
              fontWeight: FontWeight.w600,
              color: LudiColors.inkSecondary,
              height: 1.4,
            ),
          ),
          if (hasVisualTiles) ...[
            const SizedBox(height: 8),
            _TileComparisonStrip(
              playedTile: tip.playedTile,
              suggestedTile: tip.suggestedTile,
              severity: tip.severity,
              zh: zh,
              compact: compact,
            ),
          ],
        ],
      ),
    );
  }
}

class _TileComparisonStrip extends StatelessWidget {
  const _TileComparisonStrip({
    required this.playedTile,
    required this.suggestedTile,
    required this.severity,
    required this.zh,
    required this.compact,
  });

  final String? playedTile;
  final String? suggestedTile;
  final CoachSeverity severity;
  final bool zh;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tileSize = compact ? 24.0 : 28.0;
    final both = playedTile != null && suggestedTile != null;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: LudiColors.ivoryElevated,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: LudiColors.warmBorder),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: compact ? 6 : 10,
        runSpacing: 6,
        children: [
          if (playedTile != null)
            _LabeledTileChip(
              label: zh ? '打出' : 'Played',
              labelColor: LudiColors.coralText,
              tileId: playedTile!,
              tileName: HandCoach.tileName(playedTile!, zh: zh),
              tileSize: tileSize,
              highlighted: false,
            ),
          if (both)
            Icon(
              Icons.arrow_forward_rounded,
              size: compact ? 16 : 18,
              color: LudiColors.inkMuted,
            ),
          if (suggestedTile != null)
            _LabeledTileChip(
              label: both
                  ? (zh ? '建議改打' : 'Better Play')
                  : severity == CoachSeverity.praise
                  ? (zh ? '關鍵牌' : 'Key Tile')
                  : (zh ? '建議操作' : 'Recommended'),
              labelColor: LudiColors.jadeDeep,
              tileId: suggestedTile!,
              tileName: HandCoach.tileName(suggestedTile!, zh: zh),
              tileSize: tileSize,
              highlighted: true,
            ),
        ],
      ),
    );
  }
}

class _LabeledTileChip extends StatelessWidget {
  const _LabeledTileChip({
    required this.label,
    required this.labelColor,
    required this.tileId,
    required this.tileName,
    required this.tileSize,
    required this.highlighted,
  });

  final String label;
  final Color labelColor;
  final String tileId;
  final String tileName;
  final double tileSize;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MahjongTile(
          tileId: tileId,
          size: tileSize,
          highlighted: highlighted,
        ),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: ludiFont(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: labelColor,
              ),
            ),
            Text(
              tileName,
              style: ludiFont(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: LudiColors.ink,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
