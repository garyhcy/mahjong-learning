import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Shared "Warm Jade & Ivory" design tokens for Ludi.
///
/// Combines Duolingo's tactile clarity with modern Hong Kong mahjong warmth:
/// crisp ivory surfaces, deep jade accents, imperial gold highlights, and
/// subtle warm stone borders.
class LudiColors {
  LudiColors._();

  // ── Canvas & Elevated Surfaces ──
  static const Color ivoryTop = Color(0xFFFCFBF7);
  static const Color ivoryCanvas = Color(0xFFFAF8F2);
  static const Color ivoryBottom = Color(0xFFF4F0E4);
  static const Color ivorySurface = Color(0xFFF3EFE4);
  static const Color ivoryElevated = Color(0xFFFFFFFF);
  static const Color warmBorder = Color(0xFFE8E2D5);
  static const Color warmBorderStrong = Color(0xFFD7CEBC);
  static const Color divider = Color(0xFFEFEAE0);

  // ── Tactile Mahjong Tile Craft ──
  static const Color tileIvoryTop = Color(0xFFFFFEFB);
  static const Color tileIvoryBottom = Color(0xFFF5EFE2);
  static const Color tileBevel = Color(0xFFD8CEB8);
  static const Color jadeBack = Color(0xFF1F814E);
  static const Color jadeBackDark = Color(0xFF145C36);

  // ── Jade Primary ──
  static const Color jade = Color(0xFF2E8B57);
  static const Color jadeBright = Color(0xFF3CA364);
  static const Color jadeGlow = Color(0xFF47B874);
  static const Color jadeLip = Color(0xFF226B42);
  static const Color jadeDeep = Color(0xFF1C4F34);
  static const Color jadeTint = Color(0xFFEAF6EE);
  static const Color jadeBorder = Color(0xFFB5DEC3);

  // ── Imperial Gold Accent ──
  static const Color gold = Color(0xFFD9A126);
  static const Color goldBright = Color(0xFFE8B949);
  static const Color goldGlow = Color(0xFFF4CE5E);
  static const Color goldLip = Color(0xFFA87914);
  static const Color goldTint = Color(0xFFFFF6DE);
  static const Color goldBorder = Color(0xFFF0D58A);
  static const Color goldText = Color(0xFF8C6209);

  // ── Typography Ink ──
  static const Color ink = Color(0xFF1F2B24);
  static const Color inkSecondary = Color(0xFF5D6B62);
  static const Color inkMuted = Color(0xFF8E9A92);

  // ── Semantic Accents (Mahjong tile inspired) ──
  static const Color coral = Color(0xFFDF5246);
  static const Color coralLip = Color(0xFFB3382E);
  static const Color coralTint = Color(0xFFFDEEEA);
  static const Color coralBorder = Color(0xFFF5BDB7);
  static const Color coralText = Color(0xFFB72B22);

  static const Color ember = Color(0xFFEC6B34);
  static const Color emberTint = Color(0xFFFFF0E8);

  static const Color sky = Color(0xFF2E86C1);
  static const Color skyTint = Color(0xFFEBF5FC);

  static const Color plum = Color(0xFF7B52AB);
  static const Color plumTint = Color(0xFFF3EEFA);

  // ── Table Baize (Exact 0xFF2E6B50 required by TableScreen layout tests) ──
  static const Color tableFelt = Color(0xFF2E6B50);
  static const Color tableFeltLight = Color(0xFF377E5E);
  static const Color tableFeltDark = Color(0xFF21523C);
  static const Color tableRim = Color(0xFF1B4431);
}

/// Subtle, warm shadows tuned for ivory surfaces.
class LudiShadows {
  LudiShadows._();

  static final List<BoxShadow> card = [
    BoxShadow(
      color: const Color(0xFF23382B).withAlpha(14),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];

  static final List<BoxShadow> soft = [
    BoxShadow(
      color: const Color(0xFF23382B).withAlpha(10),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static final List<BoxShadow> elevated = [
    BoxShadow(
      color: const Color(0xFF1C4F34).withAlpha(24),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];
}

class _LudiFontKey {
  const _LudiFontKey({
    required this.fontSize,
    required this.fontWeight,
    required this.color,
    required this.height,
    required this.letterSpacing,
    required this.decoration,
    required this.decorationColor,
    required this.fontStyle,
  });

  final double? fontSize;
  final FontWeight? fontWeight;
  final Color? color;
  final double? height;
  final double? letterSpacing;
  final TextDecoration? decoration;
  final Color? decorationColor;
  final FontStyle? fontStyle;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is _LudiFontKey &&
            other.fontSize == fontSize &&
            other.fontWeight == fontWeight &&
            other.color == color &&
            other.height == height &&
            other.letterSpacing == letterSpacing &&
            other.decoration == decoration &&
            other.decorationColor == decorationColor &&
            other.fontStyle == fontStyle);
  }

  @override
  int get hashCode => Object.hash(
    fontSize,
    fontWeight,
    color,
    height,
    letterSpacing,
    decoration,
    decorationColor,
    fontStyle,
  );
}

const int _kMaxLudiFontCacheSize = 512;
final Map<_LudiFontKey, TextStyle> _ludiFontCache = <_LudiFontKey, TextStyle>{};

/// Unified font helper that preserves Latin Nunito while falling back directly
/// to the bundled Hong Kong Traditional Chinese font without tofu flashes.
///
/// Results are memoized in a bounded cache so repeated calls during widget
/// `build()` hit O(1) memory instead of allocating new `GoogleFonts` styles
/// and pending futures every frame.
TextStyle ludiFont({
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? height,
  double? letterSpacing,
  TextDecoration? decoration,
  Color? decorationColor,
  FontStyle? fontStyle,
}) {
  final key = _LudiFontKey(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    decoration: decoration,
    decorationColor: decorationColor,
    fontStyle: fontStyle,
  );
  final cached = _ludiFontCache[key];
  if (cached != null) return cached;

  final style = GoogleFonts.nunito(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    decoration: decoration,
    decorationColor: decorationColor,
    fontStyle: fontStyle,
  ).copyWith(fontFamilyFallback: LudiTheme.fontFamilyFallback);

  if (_ludiFontCache.length >= _kMaxLudiFontCacheSize) {
    _ludiFontCache.remove(_ludiFontCache.keys.first);
  }
  _ludiFontCache[key] = style;
  return style;
}

/// Semantic typography presets built on [ludiFont].
class LudiText {
  LudiText._();

  static TextStyle display({Color color = LudiColors.ink}) => ludiFont(
    fontSize: 28,
    fontWeight: FontWeight.w900,
    color: color,
    height: 1.15,
    letterSpacing: -0.3,
  );

  static TextStyle heading({Color color = LudiColors.ink}) => ludiFont(
    fontSize: 22,
    fontWeight: FontWeight.w800,
    color: color,
    height: 1.2,
  );

  static TextStyle title({Color color = LudiColors.ink}) => ludiFont(
    fontSize: 17,
    fontWeight: FontWeight.w800,
    color: color,
    height: 1.25,
  );

  static TextStyle subtitle({Color color = LudiColors.inkSecondary}) =>
      ludiFont(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1.35,
      );

  static TextStyle body({Color color = LudiColors.ink}) => ludiFont(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: color,
    height: 1.45,
  );

  static TextStyle bodyStrong({Color color = LudiColors.ink}) => ludiFont(
    fontSize: 15,
    fontWeight: FontWeight.w800,
    color: color,
    height: 1.4,
  );

  static TextStyle caption({Color color = LudiColors.inkMuted}) => ludiFont(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: color,
    height: 1.3,
  );

  static TextStyle button({Color color = Colors.white, double fontSize = 16}) =>
      ludiFont(
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        color: color,
        letterSpacing: 0.2,
      );
}

/// Central ThemeData factory for Ludi.
class LudiTheme {
  LudiTheme._();

  /// Fallback chain appended to Nunito styles so CJK glyphs immediately resolve
  /// to the single-registered bundled HK Traditional Chinese subset under
  /// `family: Nunito` without triggering CanvasKit double font loading.
  static const List<String> fontFamilyFallback = <String>['Nunito'];

  static TextStyle? _applyFallback(TextStyle? style) =>
      style?.copyWith(fontFamilyFallback: fontFamilyFallback);

  static TextTheme _buildTextTheme() {
    final base = GoogleFonts.nunitoTextTheme().apply(
      bodyColor: LudiColors.ink,
      displayColor: LudiColors.ink,
    );
    return base.copyWith(
      displayLarge: _applyFallback(base.displayLarge),
      displayMedium: _applyFallback(base.displayMedium),
      displaySmall: _applyFallback(base.displaySmall),
      headlineLarge: _applyFallback(base.headlineLarge),
      headlineMedium: _applyFallback(base.headlineMedium),
      headlineSmall: _applyFallback(base.headlineSmall),
      titleLarge: _applyFallback(base.titleLarge),
      titleMedium: _applyFallback(base.titleMedium),
      titleSmall: _applyFallback(base.titleSmall),
      bodyLarge: _applyFallback(base.bodyLarge),
      bodyMedium: _applyFallback(base.bodyMedium),
      bodySmall: _applyFallback(base.bodySmall),
      labelLarge: _applyFallback(base.labelLarge),
      labelMedium: _applyFallback(base.labelMedium),
      labelSmall: _applyFallback(base.labelSmall),
    );
  }

  static ThemeData? _cachedLightTheme;

  static ThemeData buildLightTheme() {
    return _cachedLightTheme ??= _createLightTheme();
  }

  static ThemeData _createLightTheme() {
    final textTheme = _buildTextTheme();
    return ThemeData(
      useMaterial3: true,
      fontFamilyFallback: fontFamilyFallback,
      colorScheme: ColorScheme.fromSeed(
        seedColor: LudiColors.jade,
        primary: LudiColors.jade,
        secondary: LudiColors.gold,
        surface: LudiColors.ivoryCanvas,
        error: LudiColors.coral,
      ),
      scaffoldBackgroundColor: LudiColors.ivoryCanvas,
      textTheme: textTheme,
      dividerColor: LudiColors.divider,
      appBarTheme: AppBarTheme(
        backgroundColor: LudiColors.ivoryElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: LudiColors.ink,
        titleTextStyle: ludiFont(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: LudiColors.ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: LudiColors.ivoryElevated,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: LudiColors.warmBorder),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: LudiColors.jadeBright,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          textStyle: ludiFont(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: LudiColors.jade,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: ludiFont(fontSize: 14, fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: LudiColors.jade,
          side: const BorderSide(color: LudiColors.warmBorderStrong, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: ludiFont(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: LudiColors.ivoryElevated,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LudiColors.warmBorder, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LudiColors.warmBorder, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LudiColors.jade, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LudiColors.coral, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LudiColors.coral, width: 2),
        ),
        labelStyle: ludiFont(
          color: LudiColors.inkMuted,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: ludiFont(
          color: LudiColors.inkMuted,
          fontWeight: FontWeight.w500,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: LudiColors.jadeDeep,
        contentTextStyle: ludiFont(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: LudiColors.ivoryElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}

/// Tactile 3D push-button in the Warm Jade & Ivory style (Duolingo-inspired
/// tile press feel with a crisp darker bottom lip).
class Ludi3DButton extends StatefulWidget {
  const Ludi3DButton({
    super.key,
    this.label,
    this.child,
    this.icon,
    required this.onPressed,
    this.isLoading = false,
    this.backgroundColor = LudiColors.jadeBright,
    this.lipColor,
    this.foregroundColor = Colors.white,
    this.borderColor,
    this.height = 52,
    this.lipHeight = 4,
    this.borderRadius = 15,
    this.fontSize = 16,
    this.padding,
    this.expand = true,
  }) : assert(label != null || child != null);

  /// Elevated ivory/white 3D card button with warm stone border & lip.
  const Ludi3DButton.outlined({
    super.key,
    this.label,
    this.child,
    this.icon,
    required this.onPressed,
    this.isLoading = false,
    this.backgroundColor = LudiColors.ivoryElevated,
    this.lipColor = LudiColors.warmBorderStrong,
    this.foregroundColor = LudiColors.ink,
    this.borderColor = LudiColors.warmBorder,
    this.height = 52,
    this.lipHeight = 3.5,
    this.borderRadius = 15,
    this.fontSize = 15,
    this.padding,
    this.expand = true,
  }) : assert(label != null || child != null);

  /// Imperial gold 3D CTA button for rewards, Pro upgrades, or winning actions.
  const Ludi3DButton.gold({
    super.key,
    this.label,
    this.child,
    this.icon,
    required this.onPressed,
    this.isLoading = false,
    this.backgroundColor = LudiColors.gold,
    this.lipColor = LudiColors.goldLip,
    this.foregroundColor = Colors.white,
    this.borderColor,
    this.height = 52,
    this.lipHeight = 4,
    this.borderRadius = 15,
    this.fontSize = 16,
    this.padding,
    this.expand = true,
  }) : assert(label != null || child != null);

  final String? label;
  final Widget? child;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Color backgroundColor;
  final Color? lipColor;
  final Color foregroundColor;
  final Color? borderColor;
  final double height;
  final double lipHeight;
  final double borderRadius;
  final double fontSize;
  final EdgeInsetsGeometry? padding;
  final bool expand;

  @override
  State<Ludi3DButton> createState() => _Ludi3DButtonState();
}

class _Ludi3DButtonState extends State<Ludi3DButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    final enabled = _enabled;
    final depressed = _pressed && enabled;
    final effectiveLip = widget.lipHeight;

    final Color faceColor;
    final Color effectiveLipColor;
    final Color effectiveFg;
    final Color? effectiveBorder;

    if (enabled || widget.isLoading) {
      faceColor = widget.isLoading
          ? widget.backgroundColor.withAlpha(200)
          : widget.backgroundColor;
      effectiveLipColor =
          widget.lipColor ??
          (widget.backgroundColor == LudiColors.jadeBright ||
                  widget.backgroundColor == LudiColors.jade
              ? LudiColors.jadeLip
              : Color.lerp(widget.backgroundColor, Colors.black, 0.24)!);
      effectiveFg = widget.foregroundColor;
      effectiveBorder = widget.borderColor;
    } else {
      faceColor = LudiColors.ivorySurface;
      effectiveLipColor = LudiColors.warmBorder;
      effectiveFg = LudiColors.inkMuted;
      effectiveBorder = LudiColors.warmBorder;
    }

    final Widget content;
    if (widget.isLoading) {
      content = SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(effectiveFg),
        ),
      );
    } else if (widget.child != null) {
      content = DefaultTextStyle.merge(
        style: LudiText.button(color: effectiveFg, fontSize: widget.fontSize),
        child: IconTheme.merge(
          data: IconThemeData(color: effectiveFg, size: 20),
          child: widget.child!,
        ),
      );
    } else {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.icon != null) ...[
            Icon(widget.icon, color: effectiveFg, size: 20),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              widget.label!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LudiText.button(
                color: effectiveFg,
                fontSize: widget.fontSize,
              ),
            ),
          ),
        ],
      );
    }

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        onTap: enabled ? widget.onPressed : null,
        child: AnimatedPadding(
          duration: const Duration(milliseconds: 65),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(top: depressed ? effectiveLip : 0),
          child: Container(
            width: widget.expand ? double.infinity : null,
            decoration: BoxDecoration(
              color: effectiveLipColor,
              borderRadius: BorderRadius.circular(widget.borderRadius),
            ),
            padding: EdgeInsets.only(bottom: depressed ? 0 : effectiveLip),
            child: Container(
              height: widget.height - effectiveLip,
              padding:
                  widget.padding ?? const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: effectiveBorder != null || (!enabled && !widget.isLoading)
                    ? faceColor
                    : null,
                gradient: effectiveBorder == null && (enabled || widget.isLoading)
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color.lerp(faceColor, Colors.white, 0.12)!,
                          faceColor,
                        ],
                      )
                    : null,
                borderRadius: BorderRadius.circular(widget.borderRadius),
                border: effectiveBorder != null
                    ? Border.all(color: effectiveBorder, width: 1.5)
                    : Border.all(
                        color: Colors.white.withAlpha(36),
                        width: 1,
                      ),
              ),
              alignment: Alignment.center,
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// Crisp elevated white card with subtle warm stone border and optional
/// mahjong-tile-inspired tactile bottom lip.
class LudiCard extends StatelessWidget {
  const LudiCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.color = LudiColors.ivoryElevated,
    this.borderColor = LudiColors.warmBorder,
    this.borderRadius = 18,
    this.bottomLip = false,
    this.lipColor = LudiColors.warmBorderStrong,
    this.shadows,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color color;
  final Color borderColor;
  final double borderRadius;
  final bool bottomLip;
  final Color lipColor;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor, width: 1.25),
        boxShadow: shadows ?? LudiShadows.card,
      ),
      child: child,
    );

    if (!bottomLip) {
      return margin != null ? Padding(padding: margin!, child: card) : card;
    }

    final lipped = Container(
      decoration: BoxDecoration(
        color: lipColor,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: shadows ?? LudiShadows.soft,
      ),
      padding: const EdgeInsets.only(bottom: 3),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: borderColor, width: 1.25),
        ),
        child: child,
      ),
    );

    return margin != null ? Padding(padding: margin!, child: lipped) : lipped;
  }
}

/// Compact rounded pill badge for counters, streaks, and status indicators.
class LudiBadge extends StatelessWidget {
  const LudiBadge({
    super.key,
    required this.label,
    this.icon,
    this.backgroundColor = LudiColors.jadeTint,
    this.foregroundColor = LudiColors.jadeDeep,
    this.borderColor,
    this.fontSize = 12,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  });

  final String label;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: foregroundColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: ludiFont(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              color: foregroundColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared responsive layout helpers so desktop/tablet web renders as a crisp
/// centered editorial column while phones use natural edge-to-edge padding.
class LudiResponsive {
  LudiResponsive._();

  static const double maxContentWidth = 600.0;

  static Widget constrained({
    required Widget child,
    double maxWidth = maxContentWidth,
  }) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Crisp, luminous Warm Ivory canvas with a delicate Hong Kong Mahjong
/// geometric tile-lattice watermark and soft emerald-jade ambient glow.
///
/// Wrapped in a [RepaintBoundary] with `shouldRepaint => false` so scrolling
/// or ticking child animations never re-rasterize the backdrop.
class LudiIvoryBackdrop extends StatelessWidget {
  const LudiIvoryBackdrop({super.key, this.showLattice = true});

  final bool showLattice;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  LudiColors.ivoryTop,
                  LudiColors.ivoryCanvas,
                  LudiColors.ivoryBottom,
                ],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
            child: CustomPaint(
              painter: _IvoryLatticePainter(showLattice: showLattice),
            ),
          ),
        ),
      ),
    );
  }
}

class _IvoryLatticePainter extends CustomPainter {
  const _IvoryLatticePainter({required this.showLattice});

  final bool showLattice;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // Top-right soft jade ambient glow
    final topRightCenter = Offset(size.width * 0.88, size.height * 0.08);
    final jadeRadius = (size.shortestSide * 0.72).clamp(220.0, 480.0);
    canvas.drawCircle(
      topRightCenter,
      jadeRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            LudiColors.jade.withAlpha(22),
            LudiColors.jadeTint.withAlpha(10),
            LudiColors.jade.withAlpha(0),
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(
          Rect.fromCircle(center: topRightCenter, radius: jadeRadius),
        ),
    );

    // Lower-left warm imperial gold ambient mist
    final lowerLeftCenter = Offset(size.width * 0.12, size.height * 0.68);
    final goldRadius = (size.shortestSide * 0.65).clamp(200.0, 440.0);
    canvas.drawCircle(
      lowerLeftCenter,
      goldRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            LudiColors.goldBright.withAlpha(20),
            LudiColors.goldTint.withAlpha(8),
            LudiColors.gold.withAlpha(0),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(
          Rect.fromCircle(center: lowerLeftCenter, radius: goldRadius),
        ),
    );

    if (!showLattice) return;

    // Subtle geometric Mahjong tile-lattice filigree (lightweight, crisp at
    // both 390px phone and 1440px desktop viewports)
    final latticePaint = Paint()
      ..color = LudiColors.jadeDeep.withAlpha(10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    const double cellW = 72.0;
    const double cellH = 96.0;
    final cols = (size.width / cellW).ceil() + 1;
    final rows = (size.height / cellH).ceil() + 1;

    final path = Path();
    for (var r = 0; r < rows; r++) {
      final offsetX = (r.isOdd ? cellW * 0.5 : 0.0);
      final cy = r * cellH;
      for (var c = -1; c < cols; c++) {
        final cx = c * cellW + offsetX;
        // Minimal rounded tile silhouette / diamond motif
        path.addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, cy), width: 22, height: 30),
            const Radius.circular(4),
          ),
        );
      }
    }
    canvas.drawPath(path, latticePaint);
  }

  @override
  bool shouldRepaint(_IvoryLatticePainter oldDelegate) =>
      oldDelegate.showLattice != showLattice;
}
