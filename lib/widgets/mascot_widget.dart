import 'dart:math';
import 'package:flutter/material.dart';

import '../theme/ludi_theme.dart';

enum MascotExpression { happy, wink, excited, thinking, sad, content }

enum MascotSize { small, medium, large }

extension MascotSizeValue on MascotSize {
  double get value {
    switch (this) {
      case MascotSize.small:
        return 60;
      case MascotSize.medium:
        return 100;
      case MascotSize.large:
        return 150;
    }
  }
}

class MascotWidget extends StatefulWidget {
  final MascotExpression expression;
  final double size;

  /// When true, renders the mascot inside a soft Warm Jade & Ivory circular
  /// medallion so it sits gracefully on ivory canvases with zero harsh edges.
  final bool framed;
  final Color? backdropColor;
  final Color? ringColor;

  const MascotWidget({
    super.key,
    this.expression = MascotExpression.happy,
    this.size = 100.0,
    this.framed = false,
    this.backdropColor,
    this.ringColor,
  });

  @override
  State<MascotWidget> createState() => _MascotWidgetState();
}

class _MascotWidgetState extends State<MascotWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breathController;
  late final Animation<double> _breathScale;

  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _breathScale = Tween<double>(begin: 1.0, end: 1.02).animate(
      CurvedAnimation(parent: _breathController, curve: Curves.easeInOutSine),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      if (_breathController.isAnimating) {
        _breathController.stop();
      }
      _breathController.value = 0;
    } else if (!_breathController.isAnimating) {
      _breathController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breathController.dispose();
    super.dispose();
  }

  String get _assetName => 'assets/images/mascot_${widget.expression.name}.png';

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final imgSize = widget.framed ? widget.size * 0.84 : widget.size;
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    final decodedWidth = (imgSize * dpr).round().clamp(48, 360);

    final image = Image.asset(
      _assetName,
      width: imgSize,
      height: imgSize,
      cacheWidth: decodedWidth,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (context, error, stackTrace) {
        return CustomPaint(
          size: Size.square(imgSize),
          painter: _MascotPainter(expression: widget.expression),
        );
      },
    );

    final Widget mascotContent = widget.framed
        ? Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.2, -0.25),
                colors: [
                  widget.backdropColor ?? LudiColors.ivoryElevated,
                  Color.lerp(
                    widget.backdropColor ?? LudiColors.jadeTint,
                    LudiColors.ivorySurface,
                    0.32,
                  )!,
                ],
                radius: 0.9,
              ),
              border: Border.all(
                color: widget.ringColor ?? LudiColors.jadeBorder,
                width: 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: (widget.ringColor ?? LudiColors.jadeDeep).withAlpha(
                    26,
                  ),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: Padding(
                padding: EdgeInsets.all(widget.size * 0.08),
                child: image,
              ),
            ),
          )
        : SizedBox(
            width: widget.size,
            height: widget.size,
            child: image,
          );

    if (disableAnimations) {
      return RepaintBoundary(child: mascotContent);
    }

    return RepaintBoundary(
      child: ScaleTransition(scale: _breathScale, child: mascotContent),
    );
  }
}

class _MascotPainter extends CustomPainter {
  final MascotExpression expression;

  _MascotPainter({required this.expression});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final r = min(w, h) * 0.42;

    final bodyPaint = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(cx, cy), r, bodyPaint);

    final outlinePaint = Paint()
      ..color = const Color(0xFF333333)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(Offset(cx, cy), r, outlinePaint);

    final earR = r * 0.38;
    final earPaint = Paint()..color = const Color(0xFF333333);
    canvas.drawCircle(Offset(cx - r * 0.65, cy - r * 0.8), earR, earPaint);
    canvas.drawCircle(Offset(cx + r * 0.65, cy - r * 0.8), earR, earPaint);

    final patchW = r * 0.5;
    final patchH = r * 0.32;
    final patchPaint = Paint()..color = const Color(0xFF333333);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx - r * 0.32, cy - r * 0.12),
            width: patchW,
            height: patchH),
        patchPaint);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx + r * 0.32, cy - r * 0.12),
            width: patchW,
            height: patchH),
        patchPaint);

    final eyeWhitePaint = Paint()..color = Colors.white;
    final pupilPaint = Paint()..color = const Color(0xFF111111);
    final eyeR = r * 0.12;

    switch (expression) {
      case MascotExpression.happy:
        _drawArchedEyes(canvas, cx, cy, r);
        break;

      case MascotExpression.wink:
        _drawArchedEyes(canvas, cx, cy, r);
        break;

      case MascotExpression.excited:
        canvas.drawCircle(
            Offset(cx - r * 0.32, cy - r * 0.12), eyeR * 1.5, eyeWhitePaint);
        canvas.drawCircle(
            Offset(cx + r * 0.32, cy - r * 0.12), eyeR * 1.5, eyeWhitePaint);
        canvas.drawCircle(
            Offset(cx - r * 0.32, cy - r * 0.12), eyeR * 0.6, pupilPaint);
        canvas.drawCircle(
            Offset(cx + r * 0.32, cy - r * 0.12), eyeR * 0.6, pupilPaint);
        final mouthPaint = Paint()
          ..color = const Color(0xFF333333)
          ..style = PaintingStyle.fill;
        final mouthPath = Path()
          ..addOval(Rect.fromCenter(
              center: Offset(cx, cy + r * 0.38),
              width: r * 0.3,
              height: r * 0.22));
        canvas.drawPath(mouthPath, mouthPaint);
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(cx, cy + r * 0.44),
                width: r * 0.18,
                height: r * 0.1),
            Paint()..color = const Color(0xFFFF6B6B));
        return;

      case MascotExpression.thinking:
        canvas.drawCircle(
            Offset(cx - r * 0.32, cy - r * 0.1), eyeR, eyeWhitePaint);
        canvas.drawCircle(
            Offset(cx + r * 0.32, cy - r * 0.1), eyeR, eyeWhitePaint);
        canvas.drawCircle(
            Offset(cx - r * 0.28, cy - r * 0.1), eyeR * 0.55, pupilPaint);
        canvas.drawCircle(
            Offset(cx + r * 0.28, cy - r * 0.1), eyeR * 0.55, pupilPaint);
        final handPaint = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill;
        canvas.drawCircle(
            Offset(cx + r * 0.7, cy + r * 0.45), r * 0.2, handPaint);
        canvas.drawCircle(
            Offset(cx + r * 0.7, cy + r * 0.45), r * 0.2, outlinePaint);
        final thinkMouthPath = Path()
          ..moveTo(cx - r * 0.08, cy + r * 0.28)
          ..quadraticBezierTo(
              cx + r * 0.05, cy + r * 0.35, cx + r * 0.12, cy + r * 0.28);
        canvas.drawPath(
            thinkMouthPath,
            Paint()
              ..color = const Color(0xFF333333)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5);
        return;

      case MascotExpression.sad:
        canvas.drawCircle(
            Offset(cx - r * 0.32, cy - r * 0.08), eyeR * 0.8, eyeWhitePaint);
        canvas.drawCircle(
            Offset(cx + r * 0.32, cy - r * 0.08), eyeR * 0.8, eyeWhitePaint);
        canvas.drawCircle(
            Offset(cx - r * 0.32, cy - r * 0.05), eyeR * 0.4, pupilPaint);
        canvas.drawCircle(
            Offset(cx + r * 0.32, cy - r * 0.05), eyeR * 0.4, pupilPaint);
        final sadMouthPath = Path()
          ..moveTo(cx - r * 0.15, cy + r * 0.35)
          ..quadraticBezierTo(cx, cy + r * 0.2, cx + r * 0.15, cy + r * 0.35);
        canvas.drawPath(
            sadMouthPath,
            Paint()
              ..color = const Color(0xFF333333)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.8);
        return;

      case MascotExpression.content:
        _drawArchedEyes(canvas, cx, cy, r);
        break;
    }

    if (expression != MascotExpression.excited &&
        expression != MascotExpression.thinking &&
        expression != MascotExpression.sad) {
      final nosePaint = Paint()..color = const Color(0xFF333333);
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(cx, cy + r * 0.08),
              width: r * 0.14,
              height: r * 0.08),
          nosePaint);

      final mouthPath = Path()
        ..moveTo(cx - r * 0.1, cy + r * 0.25)
        ..quadraticBezierTo(cx, cy + r * 0.35, cx + r * 0.1, cy + r * 0.25);
      canvas.drawPath(
          mouthPath,
          Paint()
            ..color = const Color(0xFF333333)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
    }
  }

  void _drawArchedEyes(Canvas canvas, double cx, double cy, double r) {
    final paint = Paint()
      ..color = const Color(0xFF333333)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    final leftPath = Path()
      ..moveTo(cx - r * 0.42, cy - r * 0.08)
      ..quadraticBezierTo(
          cx - r * 0.32, cy - r * 0.22, cx - r * 0.22, cy - r * 0.08);
    canvas.drawPath(leftPath, paint);
    final rightPath = Path()
      ..moveTo(cx + r * 0.22, cy - r * 0.08)
      ..quadraticBezierTo(
          cx + r * 0.32, cy - r * 0.22, cx + r * 0.42, cy - r * 0.08);
    canvas.drawPath(rightPath, paint);
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) {
    return oldDelegate.expression != expression;
  }
}
