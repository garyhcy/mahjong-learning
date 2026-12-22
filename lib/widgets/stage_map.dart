import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/mahjong_data.dart';
import '../services/app_i18n.dart';
import '../theme/ludi_theme.dart';
import 'mascot_widget.dart';

/// The learning path, drawn as tactile 3D mahjong tiles laid along a winding
/// Warm Jade & Ivory table trail.
///
/// Each stage is a carved mahjong tile: ivory when available, stage-coloured
/// when it is the active stage, imperial gold when cleared, and face-down stone
/// when still locked. The route between tiles is a soft ivory ribbon, solid
/// jade once travelled and dashed stone while it waits.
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

class _StageMapState extends State<StageMap>
    with SingleTickerProviderStateMixin {
  static const double _pitch = 154;
  static const double _tileW = StageMapGeometry.tileW;
  static const double _tileH = StageMapGeometry.tileH;
  static const double _topPad = 12;

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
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
      }
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  double _offsetFor(int i, double width) {
    const pattern = [0.0, 0.45, 0.7, 0.45, 0.0, -0.45, -0.7, -0.45];
    final scale = math.min(width * 0.16, 96.0);
    return pattern[i % pattern.length] * scale;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.stages.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(constraints.maxWidth, 620.0);
        final height = widget.stages.length * _pitch + 56;
        final centers = <Offset>[
          for (var i = 0; i < widget.stages.length; i++)
            Offset(
              width / 2 + _offsetFor(i, width),
              i * _pitch + _topPad + _tileH / 2,
            ),
        ];

        return Center(
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _TrailPainter(
                      stages: widget.stages,
                      centers: centers,
                    ),
                  ),
                ),
                for (var i = 0; i < widget.stages.length; i++)
                  _node(i, width, centers[i]),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _node(int i, double width, Offset center) {
    final stage = widget.stages[i];
    final n = widget.stages.length;
    final start = (i / (n + 3)).clamp(0.0, 0.85);
    final end = (start + 0.4).clamp(0.0, 1.0);
    final curve = CurvedAnimation(
      parent: _intro,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    final completed = stage.progress >= 1.0;
    final locked = !stage.isUnlocked;
    final current = i == widget.currentIndex;

    final labelWidth = math.min(216.0, width - 16);
    final labelLeft = (center.dx - labelWidth / 2).clamp(
      8.0,
      width - labelWidth - 8,
    );

    return Positioned(
      left: 0,
      right: 0,
      top: i * _pitch,
      child: AnimatedBuilder(
        animation: curve,
        builder: (context, child) => Opacity(
          opacity: curve.value,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - curve.value)),
            child: child,
          ),
        ),
        child: SizedBox(
          height: _pitch,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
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
                  left: center.dx + 40,
                  top: _topPad - 10,
                  child: const IgnorePointer(
                    child: MascotWidget(
                      expression: MascotExpression.wink,
                      size: 46,
                    ),
                  ),
                ),
              Positioned(
                left: labelLeft,
                top: _topPad + _tileH + 9,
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
    const double lipDepth = 5.0;

    final Color face = widget.completed
        ? LudiColors.goldTint
        : widget.current
        ? stage.color
        : widget.locked
        ? const Color(0xFFECE7DB)
        : LudiColors.ivoryElevated;

    final Color border = widget.completed
        ? LudiColors.gold
        : widget.locked
        ? const Color(0xFFD5CEBE)
        : widget.current
        ? Color.lerp(stage.color, Colors.black, 0.14)!
        : stage.color.withAlpha(185);

    final Color lipColor = widget.completed
        ? LudiColors.goldLip
        : widget.locked
        ? const Color(0xFFCBC3B1)
        : widget.current
        ? Color.lerp(stage.color, Colors.black, 0.30)!
        : Color.lerp(stage.color, const Color(0xFF8C8472), 0.45)!;

    final Color fg = widget.current
        ? Colors.white
        : widget.locked
        ? const Color(0xFFA39B8B)
        : stage.color;

    final bool depressed = _pressed;

    return Semantics(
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
              AnimatedPadding(
                duration: const Duration(milliseconds: 80),
                curve: Curves.easeOut,
                padding: EdgeInsets.only(top: depressed ? lipDepth : 0),
                child: Container(
                  width: StageMapGeometry.tileW,
                  height: StageMapGeometry.tileH - (depressed ? lipDepth : 0),
                  decoration: BoxDecoration(
                    color: lipColor,
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: [
                      BoxShadow(
                        color: widget.locked
                            ? Colors.black.withAlpha(12)
                            : (widget.completed
                                  ? LudiColors.gold
                                  : stage.color)
                              .withAlpha(widget.current ? 85 : 42),
                        blurRadius: widget.current ? 18 : 10,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  padding: EdgeInsets.only(bottom: depressed ? 0 : lipDepth),
                  child: Container(
                    decoration: BoxDecoration(
                      color: face,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: border, width: 2.2),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Stack(
                        children: [
                          if (widget.locked)
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _FaceDownPainter(
                                  color: const Color(0xFFDAD2C2),
                                ),
                              ),
                            ),
                          if (widget.current)
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              height: 22,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.white.withAlpha(42),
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
                                    width: 34,
                                    height: 34,
                                    fit: BoxFit.contain,
                                    filterQuality: FilterQuality.medium,
                                  )
                                : Icon(
                                    widget.locked
                                        ? Icons.lock_rounded
                                        : stage.icon,
                                    size: widget.locked ? 24 : 30,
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
                              child: Icon(
                                Icons.check_circle_rounded,
                                size: 15,
                                color: LudiColors.gold.withAlpha(235),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: -7,
                top: -7 + (depressed ? lipDepth : 0),
                child: Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: widget.completed
                        ? LudiColors.gold
                        : widget.locked
                        ? const Color(0xFFB3AB9A)
                        : stage.color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: LudiColors.ivoryCanvas,
                      width: 2.2,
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
    );
  }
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
        backgroundColor: Colors.white.withAlpha(75),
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
    final titleColor = locked ? const Color(0xFFA39B8B) : LudiColors.ink;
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
            height: 1.18,
            fontWeight: FontWeight.w800,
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
                width: 6,
                height: 6,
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
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: locked
                      ? const Color(0xFFB0A897)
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

/// Trail ribbon behind the tiles: a wide warm-stone ribbon, then a solid jade
/// or dashed stone centre guide.
class _TrailPainter extends CustomPainter {
  final List<LearningStage> stages;
  final List<Offset> centers;

  _TrailPainter({required this.stages, required this.centers});

  @override
  void paint(Canvas canvas, Size size) {
    if (centers.length < 2) return;

    for (var i = 0; i < centers.length - 1; i++) {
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

      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 20
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFEDE6D5),
      );

      final cleared = stages[i].progress >= 1.0;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..color = cleared ? LudiColors.jade : const Color(0xFFC8C0AE);

      if (cleared) {
        canvas.drawPath(path, paint);
      } else {
        for (final metric in path.computeMetrics()) {
          var distance = 0.0;
          while (distance < metric.length) {
            final next = math.min(distance + 9, metric.length);
            canvas.drawPath(metric.extractPath(distance, next), paint);
            distance += 16;
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_TrailPainter oldDelegate) =>
      oldDelegate.centers != centers || oldDelegate.stages != stages;
}

class _FaceDownPainter extends CustomPainter {
  final Color color;

  _FaceDownPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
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
  static const double tileW = 70;
  static const double tileH = 96;
}
