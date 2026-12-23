import 'package:flutter/material.dart';

import '../theme/ludi_theme.dart';

/// Sculpted 3D Hong Kong Mahjong tile widget with an emerald-jade backing
/// bevel, warm carved ivory face, tactile bottom depth edge, and smooth
/// animated lift + glow when [highlighted].
///
/// Always renders strictly inside `size x (size * 4/3)` layout bounds so
/// micro-sized tiles (`15px`–`24px`) on compact tables never overflow.
class MahjongTile extends StatelessWidget {
  final String tileId;
  final double size;
  final bool highlighted;
  final bool? isCorrect;
  final bool isDragging;

  const MahjongTile({
    super.key,
    required this.tileId,
    this.size = 64,
    this.highlighted = false,
    this.isCorrect,
    this.isDragging = false,
  });

  Color get _rimColor {
    if (isCorrect == true) return LudiColors.jade;
    if (isCorrect == false) return LudiColors.coral;
    if (highlighted) return LudiColors.gold;
    return const Color(0xFFE3DAC7);
  }

  List<Color> get _backGradient {
    if (isCorrect == true) {
      return const [LudiColors.jadeBright, LudiColors.jadeDeep];
    }
    if (isCorrect == false) {
      return const [LudiColors.coral, LudiColors.coralLip];
    }
    if (highlighted) {
      return const [LudiColors.goldBright, LudiColors.goldLip];
    }
    return const [LudiColors.jadeBack, LudiColors.jadeBackDark];
  }

  @override
  Widget build(BuildContext context) {
    final effectiveSize = isDragging ? size * 1.08 : size;
    final tileWidth = effectiveSize;
    final tileHeight = effectiveSize * 4 / 3;
    final isMicro = effectiveSize < 24;
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    final decodedWidth = (tileWidth * dpr).round().clamp(32, 256);

    final outerRadius = (effectiveSize * 0.145).clamp(3.0, 9.5);
    final innerRadius = (outerRadius - 1.2).clamp(2.2, 8.2);
    final jadeBackLip = (effectiveSize * 0.088).clamp(1.6, 4.4);
    final ivoryLip = (effectiveSize * 0.042).clamp(0.7, 2.0);
    final sideLip = isMicro ? 0.0 : (effectiveSize * 0.024).clamp(0.5, 1.3);
    final borderWidth = (isCorrect != null || highlighted)
        ? (isMicro ? 1.4 : 2.1)
        : (isMicro ? 0.75 : 1.05);
    final faceInset = isMicro ? 0.5 : (effectiveSize * 0.035).clamp(1.0, 2.6);

    final double liftY = highlighted
        ? (effectiveSize < 26 ? -4.0 : -6.0)
        : (isDragging ? -4.0 : 0.0);

    final List<BoxShadow> shadows;
    if (isDragging) {
      shadows = [
        BoxShadow(
          color: LudiColors.jadeDeep.withAlpha(65),
          blurRadius: 14,
          offset: const Offset(0, 8),
        ),
        BoxShadow(
          color: LudiColors.gold.withAlpha(55),
          blurRadius: 10,
          spreadRadius: 0.5,
        ),
      ];
    } else if (highlighted) {
      shadows = [
        BoxShadow(
          color: LudiColors.gold.withAlpha(115),
          blurRadius: isMicro ? 6 : 12,
          spreadRadius: isMicro ? 0.4 : 1.0,
          offset: const Offset(0, 2),
        ),
        BoxShadow(
          color: LudiColors.jade.withAlpha(55),
          blurRadius: isMicro ? 5 : 10,
          offset: const Offset(0, 5),
        ),
      ];
    } else if (isCorrect == true) {
      shadows = [
        BoxShadow(
          color: LudiColors.jade.withAlpha(90),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ];
    } else if (isCorrect == false) {
      shadows = [
        BoxShadow(
          color: LudiColors.coral.withAlpha(90),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ];
    } else {
      shadows = [
        BoxShadow(
          color: const Color(0xFF1A2E22).withAlpha(isMicro ? 26 : 36),
          blurRadius: isMicro ? 2.5 : 5.5,
          offset: Offset(0, isMicro ? 1.5 : 2.8),
        ),
      ];
    }

    return RepaintBoundary(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        width: tileWidth,
        height: tileHeight,
        margin: EdgeInsets.symmetric(horizontal: isMicro ? 1.5 : 2.0),
        transform: Matrix4.translationValues(0, liftY, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(outerRadius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _backGradient,
          ),
          boxShadow: shadows,
        ),
        padding: EdgeInsets.fromLTRB(sideLip, sideLip, sideLip, jadeBackLip),
        child: Container(
          decoration: BoxDecoration(
            color: highlighted ? LudiColors.goldBorder : LudiColors.tileBevel,
            borderRadius: BorderRadius.circular(innerRadius),
          ),
          padding: EdgeInsets.only(bottom: ivoryLip),
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [LudiColors.tileIvoryTop, LudiColors.tileIvoryBottom],
              ),
              borderRadius: BorderRadius.circular(innerRadius),
              border: Border.all(color: _rimColor, width: borderWidth),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                (innerRadius - borderWidth * 0.5).clamp(1.5, 8.0),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: EdgeInsets.all(faceInset),
                    child: Image.asset(
                      'assets/tiles/$tileId.png',
                      cacheWidth: decodedWidth,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                      filterQuality: FilterQuality.medium,
                      errorBuilder: (context, error, stackTrace) => ColoredBox(
                        color: LudiColors.tileIvoryTop,
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              tileId,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: LudiColors.inkMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (!isMicro)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: tileHeight * 0.22,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withAlpha(highlighted ? 95 : 65),
                                Colors.white.withAlpha(0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
