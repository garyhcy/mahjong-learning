import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/mahjong_data.dart';
import '../services/app_i18n.dart';
import '../theme/ludi_theme.dart';
import 'mascot_widget.dart';

/// The learning path, drawn as sculpted 3D jewel-like Mahjong tiles laid along
/// a winding Warm Jade & Ivory roadmap divided into curriculum chapters.
///
/// Each stage node is a carved 3D tile: luminous ivory when available, jewel-
/// tinted with a radial completion progress arc and breathing emerald halo when
/// active, gleaming imperial gold with a crown when cleared, and matte carved
/// stone when locked.
class StageMap extends StatefulWidget {
  final List<LearningStage> stages;
  final int currentIndex;
  final void Function(LearningStage stage) onStageTap;
  final void Function(LearningStage stage) onLockedTap;
  final int numberOffset;

  const StageMap({
    super.key,
    required this.stages,
    required this.currentIndex,
    required this.onStageTap,
    required this.onLockedTap,
    this.numberOffset = 0,
  });

  @override
  State<StageMap> createState() => _StageMapState();
}

class _StageMapState extends State<StageMap> with TickerProviderStateMixin {
  static const double _pitch = 160;
  static const double _bannerHeight = 68;
  static const double _bannerGapAfter = 14;
  static const double _bannerGapBefore = 18;
  static const double _firstBannerTopPad = 6;
  static const double _tileW = StageMapGeometry.tileW;
  static const double _tileH = StageMapGeometry.tileH;
  static const double _topPad = 12;

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 780),
  );

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  late final Animation<double> _pulseCurve = CurvedAnimation(
    parent: _pulse,
    curve: Curves.easeInOutSine,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _intro.value = 1;
      } else {
        _intro.forward();
        _pulse.repeat(reverse: true);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disabled) {
      if (_pulse.isAnimating) _pulse.stop();
      _pulse.value = 0;
    } else if (_intro.status == AnimationStatus.completed &&
        !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _pulse.dispose();
    super.dispose();
  }

  double _offsetFor(int i, double width) {
    const pattern = [0.0, 0.48, 0.74, 0.48, 0.0, -0.48, -0.74, -0.48];
    final scale = math.min(width * 0.165, 94.0);
    return pattern[i % pattern.length] * scale;
  }

  static int _chapterIndexForStageNum(int stageNum) {
    if (stageNum <= 4) return 0;
    if (stageNum <= 7) return 1;
    if (stageNum <= 10) return 2;
    return 3;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.stages.isEmpty) return const SizedBox.shrink();

    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = math.min(constraints.maxWidth, 600.0);
          final bannerPlacements = <_ChapterBannerPlacement>[];
          final nodeTops = <double>[];
          final centers = <Offset>[];
          final chapterIds = <int>[];

          var y = 0.0;
          int? activeChapter;
          for (var i = 0; i < widget.stages.length; i++) {
            final stageNum = i + 1 + widget.numberOffset;
            final chapter = _chapterIndexForStageNum(stageNum);
            chapterIds.add(chapter);

            if (activeChapter != chapter) {
              y += (i == 0) ? _firstBannerTopPad : _bannerGapBefore;
              bannerPlacements.add(
                _ChapterBannerPlacement(
                  chapterIndex: chapter,
                  top: y,
                  startStageIdx: i,
                ),
              );
              y += _bannerHeight + _bannerGapAfter;
              activeChapter = chapter;
            }

            nodeTops.add(y);
            centers.add(
              Offset(
                width / 2 + _offsetFor(i, width),
                y + _topPad + _tileH / 2,
              ),
            );
            y += _pitch;
          }

          final totalHeight = y + 28;

          // Compute per-chapter completion stats from visible stages.
          final chapterDone = <int, int>{};
          final chapterTotal = <int, int>{};
          for (var i = 0; i < widget.stages.length; i++) {
            final c = chapterIds[i];
            chapterTotal[c] = (chapterTotal[c] ?? 0) + 1;
            if (widget.stages[i].progress >= 1.0) {
              chapterDone[c] = (chapterDone[c] ?? 0) + 1;
            }
          }

          return Center(
            child: SizedBox(
              width: width,
              height: totalHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _TrailPainter(
                          stages: widget.stages,
                          centers: centers,
                          chapterIds: chapterIds,
                        ),
                      ),
                    ),
                  ),
                  for (final placement in bannerPlacements)
                    Positioned(
                      left: 14,
                      right: 14,
                      top: placement.top,
                      height: _bannerHeight,
                      child: _ChapterHeaderBanner(
                        chapterIndex: placement.chapterIndex,
                        completedCount:
                            chapterDone[placement.chapterIndex] ?? 0,
                        totalCount: chapterTotal[placement.chapterIndex] ?? 1,
                      ),
                    ),
                  for (var i = 0; i < widget.stages.length; i++)
                    _node(i, width, nodeTops[i], centers[i]),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _node(int i, double width, double nodeTop, Offset center) {
    final stage = widget.stages[i];
    final n = widget.stages.length;
    final start = (i / (n + 3)).clamp(0.0, 0.8);
    final end = (start + 0.4).clamp(0.0, 1.0);
    final curve = CurvedAnimation(
      parent: _intro,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    final completed = stage.progress >= 1.0;
    final locked = !stage.isUnlocked;
    final current = i == widget.currentIndex;

    final labelWidth = math.min(220.0, width - 16);
    final labelLeft = (center.dx - labelWidth / 2).clamp(
      8.0,
      width - labelWidth - 8,
    );

    // Position the companion panda on the roomier side of the S-curve so it
    // never clips on 390px phones or desktop screens.
    final bool placeCompanionLeft = center.dx > width * 0.54;
    const double companionBoxW = 128.0;
    final double companionLeft = placeCompanionLeft
        ? (center.dx - _tileW / 2 - companionBoxW - 8).clamp(
            8.0,
            math.max(8.0, width - companionBoxW - 8),
          )
        : (center.dx + _tileW / 2 + 8).clamp(
            8.0,
            math.max(8.0, width - companionBoxW - 8),
          );

    return Positioned(
      left: 0,
      right: 0,
      top: nodeTop,
      child: AnimatedBuilder(
        animation: curve,
        builder: (context, child) => Opacity(
          opacity: curve.value,
          child: Transform.translate(
            offset: Offset(0, 12 * (1 - curve.value)),
            child: child,
          ),
        ),
        child: SizedBox(
          height: _pitch,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (current)
                Positioned(
                  left: center.dx - _tileW / 2 - 14,
                  top: _topPad - 12,
                  width: _tileW + 28,
                  height: _tileH + 24,
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _pulseCurve,
                        builder: (context, _) {
                          final glow = _pulseCurve.value;
                          return Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: stage.color.withAlpha(
                                    (42 + glow * 44).round(),
                                  ),
                                  blurRadius: 18 + glow * 10,
                                  spreadRadius: 1 + glow * 3,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: center.dx - _tileW / 2,
                top: _topPad,
                child: _StageTile(
                  stage: stage,
                  number: i + 1 + widget.numberOffset,
                  completed: completed,
                  locked: locked,
                  current: current,
                  onTap: () => locked
                      ? widget.onLockedTap(stage)
                      : widget.onStageTap(stage),
                ),
              ),
              if (current)
                Positioned(
                  left: companionLeft,
                  top: _topPad + 6,
                  width: companionBoxW,
                  child: IgnorePointer(
                    child: _PandaCompanionCallout(
                      alignLeft: placeCompanionLeft,
                      hasStarted: stage.completedLessons > 0,
                    ),
                  ),
                ),
              Positioned(
                left: labelLeft,
                top: _topPad + _tileH + 8,
                width: labelWidth,
                child: _StageLabel(
                  stage: stage,
                  completed: completed,
                  locked: locked,
                  current: current,
                  showUnlockHint: i == widget.currentIndex + 1,
                  previousTitle: i > 0
                      ? widget.stages[i - 1].localizedTitle
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChapterBannerPlacement {
  const _ChapterBannerPlacement({
    required this.chapterIndex,
    required this.top,
    required this.startStageIdx,
  });

  final int chapterIndex;
  final double top;
  final int startStageIdx;
}

class _ChapterMeta {
  const _ChapterMeta({
    required this.badgeEn,
    required this.badgeZh,
    required this.titleEn,
    required this.titleZh,
    required this.subtitleEn,
    required this.subtitleZh,
    required this.color,
    required this.deepColor,
    required this.icon,
  });

  final String badgeEn;
  final String badgeZh;
  final String titleEn;
  final String titleZh;
  final String subtitleEn;
  final String subtitleZh;
  final Color color;
  final Color deepColor;
  final IconData icon;
}

const List<_ChapterMeta> _kChapters = [
  _ChapterMeta(
    badgeEn: 'CHAPTER 1',
    badgeZh: '第一章',
    titleEn: 'Foundation',
    titleZh: '入門基礎',
    subtitleEn: 'Tiles, melds & winning hands',
    subtitleZh: '牌面、組合與食糊條件',
    color: LudiColors.jade,
    deepColor: LudiColors.jadeDeep,
    icon: Icons.auto_stories_rounded,
  ),
  _ChapterMeta(
    badgeEn: 'CHAPTER 2',
    badgeZh: '第二章',
    titleEn: 'Scoring & Specials',
    titleZh: '番數進階',
    subtitleEn: 'Special hands, flowers & faan',
    subtitleZh: '特殊牌型、花牌與計番',
    color: LudiColors.gold,
    deepColor: LudiColors.goldLip,
    icon: Icons.workspace_premium_rounded,
  ),
  _ChapterMeta(
    badgeEn: 'CHAPTER 3',
    badgeZh: '第三章',
    titleEn: 'Strategy & Tactics',
    titleZh: '實戰戰術',
    subtitleEn: 'Discard reading & defense',
    subtitleZh: '讀牌防守與風險判斷',
    color: LudiColors.sky,
    deepColor: Color(0xFF1B5A87),
    icon: Icons.explore_rounded,
  ),
  _ChapterMeta(
    badgeEn: 'CHAPTER 4',
    badgeZh: '第四章',
    titleEn: 'Mastery & Table Sense',
    titleZh: '雀神精通',
    subtitleEn: 'Limit hands & table simulation',
    subtitleZh: '滿貫牌型與實戰牌感',
    color: LudiColors.plum,
    deepColor: Color(0xFF4F2F78),
    icon: Icons.emoji_events_rounded,
  ),
];

class _ChapterHeaderBanner extends StatelessWidget {
  const _ChapterHeaderBanner({
    required this.chapterIndex,
    required this.completedCount,
    required this.totalCount,
  });

  final int chapterIndex;
  final int completedCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final meta = _kChapters[chapterIndex.clamp(0, _kChapters.length - 1)];
    final isZh = AppI18n.current == DisplayLang.zh;

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: meta.deepColor,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: meta.color.withAlpha(46),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.only(bottom: 3.5),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(meta.color, Colors.white, 0.08)!,
                meta.deepColor,
              ],
            ),
            border: Border.all(
              color: Colors.white.withAlpha(42),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(32),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withAlpha(55),
                    width: 1,
                  ),
                ),
                child: Icon(meta.icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Text(
                          isZh ? meta.badgeZh : meta.badgeEn,
                          style: ludiFont(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Colors.white.withAlpha(215),
                            letterSpacing: 0.9,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            isZh ? meta.titleZh : meta.titleEn,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ludiFont(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              height: 1.15,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isZh ? meta.subtitleZh : meta.subtitleEn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ludiFont(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withAlpha(215),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(40),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withAlpha(42),
                    width: 1,
                  ),
                ),
                child: Text(
                  '$completedCount/$totalCount',
                  style: ludiFont(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PandaCompanionCallout extends StatelessWidget {
  const _PandaCompanionCallout({
    required this.alignLeft,
    required this.hasStarted,
  });

  final bool alignLeft;
  final bool hasStarted;

  @override
  Widget build(BuildContext context) {
    final isZh = AppI18n.current == DisplayLang.zh;
    final bubbleText = hasStarted
        ? (isZh ? '繼續加油！' : 'Keep going!')
        : (isZh ? '由此開始！' : "Let's begin!");

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignLeft
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: LudiColors.ivoryElevated,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: LudiColors.jadeBorder, width: 1.25),
            boxShadow: LudiShadows.soft,
          ),
          child: Text(
            bubbleText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ludiFont(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: LudiColors.jadeDeep,
            ),
          ),
        ),
        const SizedBox(height: 5),
        const MascotWidget(
          expression: MascotExpression.wink,
          size: 52,
          framed: true,
          backdropColor: LudiColors.jadeTint,
          ringColor: LudiColors.jadeBorder,
        ),
      ],
    );
  }
}

class _StageTile extends StatefulWidget {
  final LearningStage stage;
  final int number;
  final bool completed;
  final bool locked;
  final bool current;
  final VoidCallback onTap;

  const _StageTile({
    required this.stage,
    required this.number,
    required this.completed,
    required this.locked,
    required this.current,
    required this.onTap,
  });

  @override
  State<_StageTile> createState() => _StageTileState();
}

class _StageTileState extends State<_StageTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final stage = widget.stage;
    const double lipDepth = 6.0;

    final Color faceTop = widget.completed
        ? const Color(0xFFFFFBF0)
        : widget.current
        ? Color.lerp(stage.color, Colors.white, 0.14)!
        : widget.locked
        ? const Color(0xFFECE6D8)
        : LudiColors.tileIvoryTop;

    final Color faceBottom = widget.completed
        ? LudiColors.goldTint
        : widget.current
        ? Color.lerp(stage.color, LudiColors.jadeDeep, 0.18)!
        : widget.locked
        ? const Color(0xFFE1D9C8)
        : LudiColors.tileIvoryBottom;

    final Color border = widget.completed
        ? LudiColors.gold
        : widget.locked
        ? const Color(0xFFD2C9B6)
        : widget.current
        ? Colors.white.withAlpha(110)
        : stage.color.withAlpha(170);

    final Color lipColor = widget.completed
        ? LudiColors.goldLip
        : widget.locked
        ? const Color(0xFFC5BCAE)
        : widget.current
        ? Color.lerp(stage.color, Colors.black, 0.34)!
        : LudiColors.jadeBack;

    final Color fg = widget.current
        ? Colors.white
        : widget.locked
        ? const Color(0xFF9C9381)
        : stage.color;

    final bool depressed = _pressed;

    return RepaintBoundary(
      child: Semantics(
        button: true,
        enabled: !widget.locked,
        label: '${widget.number}. ${stage.localizedTitle}',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          onTap: widget.onTap,
          child: SizedBox(
            width: StageMapGeometry.tileW,
            height: StageMapGeometry.tileH,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Radial perimeter completion arc around the active stage tile
                if (widget.current)
                  Positioned(
                    left: -6,
                    top: -6 + (depressed ? lipDepth : 0),
                    right: -6,
                    bottom: -6 - (depressed ? lipDepth : 0),
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _TileRadialProgressPainter(
                          progress: stage.progress.clamp(0.0, 1.0),
                          trackColor: stage.color.withAlpha(42),
                          progressColor: LudiColors.goldBright,
                        ),
                      ),
                    ),
                  ),
                AnimatedPadding(
                  duration: const Duration(milliseconds: 75),
                  curve: Curves.easeOut,
                  padding: EdgeInsets.only(top: depressed ? lipDepth : 0),
                  child: Container(
                    width: StageMapGeometry.tileW,
                    height: StageMapGeometry.tileH - (depressed ? lipDepth : 0),
                    decoration: BoxDecoration(
                      color: lipColor,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: widget.locked
                              ? const Color(0xFF23382B).withAlpha(18)
                              : (widget.completed
                                    ? LudiColors.gold
                                    : stage.color)
                                .withAlpha(widget.current ? 105 : 48),
                          blurRadius: widget.current ? 18 : 10,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    padding: EdgeInsets.only(bottom: depressed ? 0 : lipDepth),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [faceTop, faceBottom],
                        ),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: border,
                          width: widget.current ? 2.0 : 2.2,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Stack(
                          children: [
                            if (widget.locked)
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _FaceDownPainter(
                                    color: const Color(0xFFD5CCB9),
                                  ),
                                ),
                              ),
                            if (!widget.locked)
                              Positioned(
                                top: 0,
                                left: 0,
                                right: 0,
                                height: 28,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.white.withAlpha(
                                          widget.current ? 65 : 95,
                                        ),
                                        Colors.white.withAlpha(0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            Center(
                              child: widget.completed
                                  ? Image.asset(
                                      'assets/images/crown.png',
                                      width: 38,
                                      height: 38,
                                      fit: BoxFit.contain,
                                      filterQuality: FilterQuality.medium,
                                    )
                                  : Icon(
                                      widget.locked
                                          ? Icons.lock_rounded
                                          : stage.icon,
                                      size: widget.locked ? 26 : 33,
                                      color: fg,
                                    ),
                            ),
                            if (widget.current)
                              Positioned(
                                left: 11,
                                right: 11,
                                bottom: 8,
                                child: _TileProgress(progress: stage.progress),
                              ),
                            if (widget.completed)
                              Positioned(
                                right: 5,
                                bottom: 5,
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  decoration: const BoxDecoration(
                                    color: LudiColors.gold,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Number medallion badge
                Positioned(
                  left: -8,
                  top: -8 + (depressed ? lipDepth : 0),
                  child: Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: widget.completed
                            ? const [LudiColors.goldGlow, LudiColors.gold]
                            : widget.locked
                            ? const [Color(0xFFBDB4A3), Color(0xFFA39B8B)]
                            : [
                                Color.lerp(stage.color, Colors.white, 0.15)!,
                                stage.color,
                              ],
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: LudiColors.ivoryTop,
                        width: 2.3,
                      ),
                      boxShadow: LudiShadows.soft,
                    ),
                    child: Text(
                      '${widget.number}',
                      style: ludiFont(
                        fontSize: 10.5,
                        height: 1,
                        fontWeight: FontWeight.w900,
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
    );
  }
}

class _TileRadialProgressPainter extends CustomPainter {
  const _TileRadialProgressPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(2),
      const Radius.circular(20),
    );
    final trackPath = Path()..addRRect(rrect);

    canvas.drawPath(
      trackPath,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );

    final effectiveProgress = progress > 0 ? progress : 0.12;
    for (final metric in trackPath.computeMetrics()) {
      final segment = metric.extractPath(
        0,
        metric.length * effectiveProgress.clamp(0.0, 1.0),
      );
      canvas.drawPath(
        segment,
        Paint()
          ..color = progressColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_TileRadialProgressPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor;
}

class _TileProgress extends StatelessWidget {
  final double progress;

  const _TileProgress({required this.progress});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: LinearProgressIndicator(
        value: progress.clamp(0.0, 1.0),
        minHeight: 4.5,
        backgroundColor: Colors.white.withAlpha(70),
        valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
      ),
    );
  }
}

class _StageLabel extends StatelessWidget {
  final LearningStage stage;
  final bool completed;
  final bool locked;
  final bool current;
  final bool showUnlockHint;
  final String? previousTitle;

  const _StageLabel({
    required this.stage,
    required this.completed,
    required this.locked,
    required this.current,
    required this.showUnlockHint,
    required this.previousTitle,
  });

  @override
  Widget build(BuildContext context) {
    final isZh = AppI18n.current == DisplayLang.zh;
    final titleColor = locked ? const Color(0xFF9C9381) : LudiColors.ink;
    final String status;
    if (completed) {
      status = isZh ? '已通關' : 'Cleared';
    } else if (locked) {
      status = showUnlockHint && previousTitle != null
          ? (isZh ? '先完成「$previousTitle」' : 'Clear $previousTitle first')
          : (isZh ? '未解鎖' : 'Locked');
    } else {
      status = isZh
          ? '${stage.completedLessons} / ${stage.lessonCount} 課'
          : '${stage.completedLessons} / ${stage.lessonCount} lessons';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          stage.localizedTitle,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: ludiFont(
            fontSize: 14,
            height: 1.15,
            fontWeight: FontWeight.w900,
            color: titleColor,
          ),
        ),
        const SizedBox(height: 3),
        Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (completed) ...[
              const Icon(
                Icons.workspace_premium_rounded,
                size: 13.5,
                color: LudiColors.gold,
              ),
              const SizedBox(width: 3),
            ],
            if (current) ...[
              Container(
                width: 6.5,
                height: 6.5,
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: stage.color,
                  shape: BoxShape.circle,
                ),
              ),
            ],
            Flexible(
              child: Text(
                status,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ludiFont(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: locked
                      ? const Color(0xFFA9A08E)
                      : completed
                      ? LudiColors.goldText
                      : current
                      ? stage.color
                      : LudiColors.inkSecondary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Winding S-curve cubic Bezier trail connecting nodes within each chapter:
/// layered jade road for completed segments and warm parchment dashes for
/// upcoming/locked segments.
class _TrailPainter extends CustomPainter {
  final List<LearningStage> stages;
  final List<Offset> centers;
  final List<int> chapterIds;

  _TrailPainter({
    required this.stages,
    required this.centers,
    required this.chapterIds,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (centers.length < 2) return;

    for (var i = 0; i < centers.length - 1; i++) {
      // Break cleanly at chapter banners so the path never cuts through banners.
      if (chapterIds[i] != chapterIds[i + 1]) continue;

      final a = centers[i];
      final b = centers[i + 1];
      final midY = (a.dy + b.dy) / 2;
      final path = Path()
        ..moveTo(a.dx, a.dy + StageMapGeometry.tileH / 2 - 4)
        ..cubicTo(
          a.dx,
          midY,
          b.dx,
          midY,
          b.dx,
          b.dy - StageMapGeometry.tileH / 2 + 4,
        );

      final cleared = stages[i].progress >= 1.0;

      // Soft road outer bevel
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 22
          ..strokeCap = StrokeCap.round
          ..color = cleared
              ? LudiColors.jadeTint
              : const Color(0xFFEDE6D5),
      );

      if (cleared) {
        // Rich layered jade ribbon
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6.0
            ..strokeCap = StrokeCap.round
            ..color = LudiColors.jade,
        );
        // Subtle gleaming gold centerline stitch
        final dashPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..color = LudiColors.goldGlow.withAlpha(200);
        for (final metric in path.computeMetrics()) {
          var distance = 8.0;
          while (distance < metric.length - 8) {
            final next = math.min(distance + 7, metric.length - 6);
            canvas.drawPath(metric.extractPath(distance, next), dashPaint);
            distance += 18;
          }
        }
      } else {
        // Warm parchment dashed trail for upcoming & locked segments
        final dashPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFC5BCAA);
        for (final metric in path.computeMetrics()) {
          var distance = 0.0;
          while (distance < metric.length) {
            final next = math.min(distance + 8.5, metric.length);
            canvas.drawPath(metric.extractPath(distance, next), dashPaint);
            distance += 16;
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_TrailPainter oldDelegate) =>
      oldDelegate.centers != centers ||
      oldDelegate.stages != stages ||
      oldDelegate.chapterIds != chapterIds;
}

class _FaceDownPainter extends CustomPainter {
  final Color color;

  _FaceDownPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;
    for (var i = -2; i < 8; i++) {
      final x = i * 14.0;
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_FaceDownPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Shared geometry so the canvas and the widgets agree on tile size.
class StageMapGeometry {
  static const double tileW = 78;
  static const double tileH = 104;
}
