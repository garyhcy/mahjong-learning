import 'package:flutter/material.dart';

import '../game/hand_coach.dart';
import '../game/meld.dart';
import '../game/table_controller.dart';
import '../game/table_engine.dart';
import '../services/app_i18n.dart';
import '../services/audio_service.dart';
import '../theme/ludi_theme.dart';
import '../widgets/mahjong_tile.dart';
import '../widgets/table_coach_card.dart';

// ── Luxury Rosewood, Brass & Emerald Table Palette ──
const Color _rosewoodDark = Color(0xFF2B160D);
const Color _rosewoodMid = Color(0xFF4B2919);
const Color _rosewoodLight = Color(0xFF6B3E26);
const Color _brassGold = Color(0xFFD9AF57);
const Color _brassGlow = Color(0xFFF4D98E);
const Color _compassBg = Color(0xFF1A3A2B);
const Color _compassRing = Color(0xFF10281D);

String _t(String key, [Map<String, String>? params]) {
  var value = AppI18n.t(key);
  params?.forEach((k, v) => value = value.replaceAll('{$k}', v));
  return value;
}

String _windKanji(String wind) => switch (wind) {
  'east' => '東',
  'south' => '南',
  'west' => '西',
  'north' => '北',
  _ => '東',
};

class TableScreen extends StatefulWidget {
  const TableScreen({super.key, this.seed, this.controller});

  final int? seed;

  /// Injected by tests/QA; production screens create their own controller.
  final TableController? controller;

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen> {
  late TableController _controller;
  int? _selectedHandIndex;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TableController(seed: widget.seed);
    _controller.addListener(_onChanged);
    if (widget.controller == null) {
      _controller.startNewHand();
    }
  }

  @override
  void didUpdateWidget(covariant TableScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller && widget.controller != null) {
      _controller.removeListener(_onChanged);
      if (oldWidget.controller == null) {
        _controller.dispose();
      }
      _controller = widget.controller!;
      _selectedHandIndex = null;
      _controller.addListener(_onChanged);
    }
  }

  void _onChanged() {
    if (!mounted) return;
    final hand = _controller.engine.players[0].hand;
    if (_controller.selectedTile == null ||
        _selectedHandIndex == null ||
        _selectedHandIndex! >= hand.length ||
        hand[_selectedHandIndex!] != _controller.selectedTile) {
      _selectedHandIndex = _controller.selectedTile == null
          ? null
          : hand.indexOf(_controller.selectedTile!);
      if (_selectedHandIndex == -1) _selectedHandIndex = null;
    }
    setState(() {});
  }

  void _handleTileTap(int index, String tile) {
    if (!_controller.canDiscard) return;
    AudioService().playTileClick();
    if (_selectedHandIndex == index && _controller.selectedTile == tile) {
      _selectedHandIndex = null;
      _controller.discardSelected();
      return;
    }
    setState(() {
      _selectedHandIndex = index;
    });
    if (_controller.selectedTile != tile) {
      _controller.selectTile(tile);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final engine = _controller.engine;
    return Scaffold(
      backgroundColor: LudiColors.ivoryCanvas,
      body: SafeArea(
        child: engine.phase == TablePhase.finished
            ? _ResultView(
                engine: engine,
                coachReport: _controller.coachReport,
                onPlayAgain: () {
                  _selectedHandIndex = null;
                  _controller.startNewHand();
                },
                onBack: () => Navigator.of(context).pop(),
              )
            : LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 700;
                  final tight =
                      constraints.maxHeight < 640 || constraints.maxWidth < 360;
                  return Column(
                    children: [
                      _Header(
                        wall: engine.wall.length,
                        roundWind: engine.roundWind,
                        compact: compact,
                        tight: tight,
                        onBack: () => Navigator.of(context).pop(),
                      ),
                      _OpponentRow(
                        engine: engine,
                        compact: compact,
                        tight: tight,
                      ),
                      Expanded(
                        child: _TableBoard(
                          engine: engine,
                          compact: compact,
                          tight: tight,
                          hasHumanClaim: _controller.hasHumanClaim,
                        ),
                      ),
                      if (_controller.hasHumanClaim)
                        _ClaimBar(controller: _controller, tight: tight),
                      _HandArea(
                        controller: _controller,
                        selectedHandIndex: _selectedHandIndex,
                        onTileTap: _handleTileTap,
                        compact: compact,
                        tight: tight,
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.wall,
    required this.roundWind,
    required this.compact,
    required this.tight,
    required this.onBack,
  });

  final int wall;
  final String roundWind;
  final bool compact;
  final bool tight;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final zh = AppI18n.current == DisplayLang.zh;
    final roundTag = zh
        ? '${_windKanji(roundWind)}圈'
        : '${_windKanji(roundWind)} · ${roundWind.toUpperCase()} RD';

    return Padding(
      padding: EdgeInsets.fromLTRB(
        tight ? 6 : 12,
        tight ? 2 : (compact ? 6 : 10),
        tight ? 8 : 16,
        tight ? 2 : 5,
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: LudiColors.ivoryElevated,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: LudiColors.warmBorder),
              boxShadow: LudiShadows.soft,
            ),
            child: IconButton(
              onPressed: onBack,
              icon: Icon(
                Icons.close_rounded,
                size: tight ? 18 : 21,
                color: LudiColors.ink,
              ),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.all(tight ? 4 : 6),
              constraints: BoxConstraints(
                minWidth: tight ? 28 : 34,
                minHeight: tight ? 28 : 34,
              ),
              tooltip: AppI18n.t('table.back'),
            ),
          ),
          SizedBox(width: tight ? 7 : 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppI18n.t('table.title'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ludiFont(
                    fontSize: tight ? 14.5 : (compact ? 17.5 : 20),
                    fontWeight: FontWeight.w900,
                    color: LudiColors.jadeDeep,
                  ),
                ),
                if (!compact)
                  Text(
                    AppI18n.t('table.subtitle'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ludiFont(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: LudiColors.inkSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (!tight) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: LudiColors.jadeTint,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: LudiColors.jadeBorder),
              ),
              child: Text(
                roundTag,
                style: ludiFont(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: LudiColors.jadeDeep,
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: tight ? 8 : 11,
              vertical: tight ? 3 : 4.5,
            ),
            decoration: BoxDecoration(
              color: LudiColors.ivoryElevated,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: LudiColors.goldBorder, width: 1.2),
              boxShadow: LudiShadows.soft,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.view_module_rounded,
                  size: tight ? 13 : 15,
                  color: LudiColors.gold,
                ),
                const SizedBox(width: 4),
                Text(
                  '${AppI18n.t('table.wall')} $wall',
                  style: ludiFont(
                    fontSize: tight ? 10.5 : 12,
                    fontWeight: FontWeight.w800,
                    color: LudiColors.jadeDeep,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OpponentRow extends StatelessWidget {
  const _OpponentRow({
    required this.engine,
    required this.compact,
    required this.tight,
  });

  final TableEngine engine;
  final bool compact;
  final bool tight;

  @override
  Widget build(BuildContext context) {
    // Visual left -> top -> right matches counter-clockwise HK Mahjong seats:
    // North (3, left/上家) -> West (2, across/對家) -> South (1, right/下家).
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final seat in [3, 2, 1])
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: tight ? 2 : 4),
                child: _OpponentPanel(
                  player: engine.players[seat],
                  active: engine.currentPlayer == seat,
                  compact: compact,
                  tight: tight,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OpponentPanel extends StatelessWidget {
  const _OpponentPanel({
    required this.player,
    required this.active,
    required this.compact,
    required this.tight,
  });

  final TablePlayer player;
  final bool active;
  final bool compact;
  final bool tight;

  @override
  Widget build(BuildContext context) {
    final sealDim = tight ? 21.0 : (compact ? 25.0 : 30.0);
    final exposedMelds = player.melds;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(
        horizontal: tight ? 5 : (compact ? 8 : 11),
        vertical: tight ? 3.5 : (compact ? 6 : 8),
      ),
      decoration: BoxDecoration(
        gradient: active
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFE7F7EE), Color(0xFFFFFFFF)],
              )
            : null,
        color: active ? null : LudiColors.ivoryElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active ? LudiColors.jadeBright : LudiColors.warmBorder,
          width: active ? 1.9 : 1.15,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: LudiColors.jadeBright.withAlpha(48),
                  blurRadius: 10,
                  spreadRadius: 0.5,
                  offset: const Offset(0, 2),
                ),
              ]
            : LudiShadows.soft,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Carved Chinese Wind Seal with active emerald pulse ring
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: sealDim,
                height: sealDim,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: active
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [LudiColors.jadeBright, LudiColors.jadeDeep],
                        )
                      : null,
                  color: active ? null : LudiColors.ivorySurface,
                  border: Border.all(
                    color: active ? _brassGlow : LudiColors.warmBorderStrong,
                    width: active ? 1.6 : 1,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  _windKanji(player.seatWind),
                  style: ludiFont(
                    fontSize: tight ? 10 : (compact ? 11.5 : 13.5),
                    fontWeight: FontWeight.w900,
                    color: active ? Colors.white : LudiColors.jadeDeep,
                    height: 1.0,
                  ),
                ),
              ),
              SizedBox(width: tight ? 4 : 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            player.seatWind.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ludiFont(
                              fontSize: tight ? 8.5 : (compact ? 10 : 12),
                              fontWeight: FontWeight.w900,
                              color: active
                                  ? LudiColors.jadeDeep
                                  : LudiColors.inkSecondary,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        if (active) ...[
                          const SizedBox(width: 3),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: LudiColors.jadeBright,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: LudiColors.jadeBright.withAlpha(140),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    Row(
                      children: [
                        Icon(
                          Icons.style_rounded,
                          size: tight ? 9 : 10.5,
                          color: LudiColors.inkMuted,
                        ),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            '${player.hand.length} · ${exposedMelds.length}M',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ludiFont(
                              fontSize: tight ? 8.5 : (compact ? 9.5 : 11),
                              fontWeight: FontWeight.w700,
                              color: LudiColors.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (player.flowers.isNotEmpty)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: tight ? 3.5 : 5.5,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: LudiColors.goldTint,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: LudiColors.goldBorder),
                  ),
                  child: Text(
                    '🌸${player.flowers.length}',
                    style: TextStyle(
                      fontSize: tight ? 8 : (compact ? 9 : 10.5),
                      height: 1.1,
                    ),
                  ),
                ),
            ],
          ),
          if (exposedMelds.isNotEmpty && !tight) ...[
            const SizedBox(height: 4),
            SizedBox(
              height: compact ? 20 : 24,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final m in exposedMelds)
                      Container(
                        margin: const EdgeInsets.only(right: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: LudiColors.ivoryCanvas,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: LudiColors.warmBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final tile in m.tiles.take(3))
                              MahjongTile(
                                tileId: tile,
                                size: compact ? 12 : 15,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TableBoard extends StatelessWidget {
  const _TableBoard({
    required this.engine,
    required this.compact,
    required this.tight,
    required this.hasHumanClaim,
  });

  final TableEngine engine;
  final bool compact;
  final bool tight;
  final bool hasHumanClaim;

  @override
  Widget build(BuildContext context) {
    final railPad = tight ? 4.5 : (compact ? 6.5 : 9.0);

    // Outer Luxury Walnut / Rosewood Rail with brass corner inlay accents
    return Padding(
      padding: EdgeInsets.fromLTRB(
        compact ? 8 : 26,
        tight ? 3 : 7,
        compact ? 8 : 26,
        tight ? 3 : 7,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_rosewoodLight, _rosewoodMid, _rosewoodDark],
            stops: [0.0, 0.45, 1.0],
          ),
          borderRadius: BorderRadius.circular(tight ? 18 : 24),
          border: Border.all(color: _brassGold.withAlpha(115), width: 1.4),
          boxShadow: [
            BoxShadow(
              color: _rosewoodDark.withAlpha(78),
              blurRadius: 18,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: CustomPaint(
          foregroundPainter: _BrassCornerInlayPainter(
            radius: tight ? 18 : 24,
            inset: tight ? 3.5 : 5,
          ),
          child: Padding(
            padding: EdgeInsets.all(railPad),
            // CRITICAL INVARIANT: Keep exact BoxDecoration(color: Color(0xFF2E6B50))
            // on this single Container so p1_fixes_test.dart board height verification matches it.
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF2E6B50),
                borderRadius: BorderRadius.circular(tight ? 14 : 18),
                border: Border.all(color: LudiColors.tableRim, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(tight ? 12 : 16),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 0.94,
                      colors: [
                        const Color(0xFF428F6D).withAlpha(115),
                        Colors.transparent,
                        const Color(0xFF102A1E).withAlpha(110),
                      ],
                      stops: const [0.0, 0.56, 1.0],
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(tight ? 2 : 3.5),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(tight ? 10 : 13),
                        border: Border.all(
                          color: _brassGlow.withAlpha(54),
                          width: 1,
                        ),
                      ),
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final ultraCompactBoard =
                              tight || c.maxHeight < 210 || c.maxWidth < 310;
                          return Stack(
                            children: [
                              // Counter-clockwise seats: East (0, bottom), South (1, right),
                              // West (2, top/across), North (3, left).
                              Positioned(
                                top: tight ? 3 : 7,
                                left: 0,
                                right: 0,
                                child: _RiverRow(
                                  player: engine.players[2],
                                  isActive: engine.currentPlayer == 2,
                                  align: WrapAlignment.center,
                                  compact: compact,
                                  tight: ultraCompactBoard,
                                ),
                              ),
                              Positioned(
                                top: c.maxHeight * 0.27,
                                left: tight ? 4 : 8,
                                child: _RiverColumn(
                                  player: engine.players[3],
                                  isActive: engine.currentPlayer == 3,
                                  compact: compact,
                                  tight: ultraCompactBoard,
                                ),
                              ),
                              Positioned(
                                top: c.maxHeight * 0.27,
                                right: tight ? 4 : 8,
                                child: _RiverColumn(
                                  player: engine.players[1],
                                  isActive: engine.currentPlayer == 1,
                                  compact: compact,
                                  tight: ultraCompactBoard,
                                ),
                              ),
                              Positioned(
                                bottom: tight ? 3 : 7,
                                left: 0,
                                right: 0,
                                child: _RiverRow(
                                  player: engine.players[0],
                                  isActive: engine.currentPlayer == 0,
                                  align: WrapAlignment.center,
                                  compact: compact,
                                  tight: ultraCompactBoard,
                                ),
                              ),
                              Center(
                                child: _CenterTable(
                                  engine: engine,
                                  compact: compact,
                                  tight: ultraCompactBoard,
                                  hasHumanClaim: hasHumanClaim,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints delicate antique-brass L-brackets at the four corners of the
/// rosewood table rail.
class _BrassCornerInlayPainter extends CustomPainter {
  const _BrassCornerInlayPainter({required this.radius, required this.inset});

  final double radius;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _brassGlow.withAlpha(115)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const len = 10.0;
    final l = inset;
    final t = inset;
    final r = size.width - inset;
    final b = size.height - inset;

    // Top-left
    canvas.drawLine(Offset(l + 6, t), Offset(l + 6 + len, t), paint);
    canvas.drawLine(Offset(l, t + 6), Offset(l, t + 6 + len), paint);
    // Top-right
    canvas.drawLine(Offset(r - 6, t), Offset(r - 6 - len, t), paint);
    canvas.drawLine(Offset(r, t + 6), Offset(r, t + 6 + len), paint);
    // Bottom-left
    canvas.drawLine(Offset(l + 6, b), Offset(l + 6 + len, b), paint);
    canvas.drawLine(Offset(l, b - 6), Offset(l, b - 6 - len), paint);
    // Bottom-right
    canvas.drawLine(Offset(r - 6, b), Offset(r - 6 - len, b), paint);
    canvas.drawLine(Offset(r, b - 6), Offset(r, b - 6 - len), paint);
  }

  @override
  bool shouldRepaint(covariant _BrassCornerInlayPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.inset != inset;
}

class _RiverRow extends StatelessWidget {
  const _RiverRow({
    required this.player,
    required this.isActive,
    required this.align,
    required this.compact,
    required this.tight,
  });

  final TablePlayer player;
  final bool isActive;
  final WrapAlignment align;
  final bool compact;
  final bool tight;

  @override
  Widget build(BuildContext context) {
    final maxShown = tight ? 7 : 9;
    final shown = player.discards.length > maxShown
        ? player.discards.sublist(player.discards.length - maxShown)
        : player.discards;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: isActive
                ? _brassGold.withAlpha(56)
                : Colors.black.withAlpha(32),
            borderRadius: BorderRadius.circular(8),
            border: isActive
                ? Border.all(color: _brassGlow.withAlpha(150), width: 0.8)
                : null,
          ),
          child: Text(
            player.seatWind.toUpperCase(),
            style: ludiFont(
              fontSize: compact ? 7.5 : 8.5,
              fontWeight: FontWeight.w900,
              color: isActive ? _brassGlow : Colors.white.withAlpha(190),
              letterSpacing: 1.0,
            ),
          ),
        ),
        const SizedBox(height: 2),
        SizedBox(
          height: tight ? 21 : (compact ? 24 : 28),
          child: Wrap(
            alignment: align,
            spacing: 0.5,
            runSpacing: 1,
            children: [
              for (final tile in shown)
                MahjongTile(
                  tileId: tile,
                  size: tight ? 14.5 : (compact ? 16 : 19.5),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RiverColumn extends StatelessWidget {
  const _RiverColumn({
    required this.player,
    required this.isActive,
    required this.compact,
    required this.tight,
  });

  final TablePlayer player;
  final bool isActive;
  final bool compact;
  final bool tight;

  @override
  Widget build(BuildContext context) {
    final maxShown = tight ? 4 : 6;
    final shown = player.discards.length > maxShown
        ? player.discards.sublist(player.discards.length - maxShown)
        : player.discards;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 0.5),
          decoration: BoxDecoration(
            color: isActive
                ? _brassGold.withAlpha(56)
                : Colors.black.withAlpha(32),
            borderRadius: BorderRadius.circular(7),
            border: isActive
                ? Border.all(color: _brassGlow.withAlpha(150), width: 0.8)
                : null,
          ),
          child: Text(
            player.seatWind[0].toUpperCase(),
            style: ludiFont(
              fontSize: 8.5,
              fontWeight: FontWeight.w900,
              color: isActive ? _brassGlow : Colors.white.withAlpha(190),
            ),
          ),
        ),
        const SizedBox(height: 2),
        for (var i = 0; i < shown.length; i += 2)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var j = i; j < i + 2 && j < shown.length; j++)
                MahjongTile(
                  tileId: shown[j],
                  size: tight ? 13.5 : (compact ? 15 : 17.5),
                ),
            ],
          ),
      ],
    );
  }
}

/// Luxury Rosewood & Brass Compass Center Hub showing round wind, remaining
/// wall tiles, animated turn-direction seat indicator, and the last discard.
class _CenterTable extends StatelessWidget {
  const _CenterTable({
    required this.engine,
    required this.compact,
    required this.tight,
    required this.hasHumanClaim,
  });

  final TableEngine engine;
  final bool compact;
  final bool tight;
  final bool hasHumanClaim;

  @override
  Widget build(BuildContext context) {
    final zh = AppI18n.current == DisplayLang.zh;
    final isHuman = engine.currentPlayer == 0;
    final status = hasHumanClaim
        ? AppI18n.t('table.claim')
        : engine.phase == TablePhase.awaitingClaim
        ? AppI18n.t('table.claimWindow')
        : isHuman
        ? AppI18n.t('table.yourTurn')
        : _t('table.thinking', {'seat': engine.current.seatWind});

    final activeSeat = engine.currentPlayer;
    final roundPillText = zh
        ? '${_windKanji(engine.roundWind)}圈'
        : '${_windKanji(engine.roundWind)} RD';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: tight ? 8 : (compact ? 12 : 16),
        vertical: tight ? 5 : (compact ? 8 : 11),
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_compassBg, _compassRing],
        ),
        borderRadius: BorderRadius.circular(tight ? 14 : 18),
        border: Border.all(
          color: hasHumanClaim
              ? _brassGlow
              : _brassGold.withAlpha(115),
          width: hasHumanClaim ? 1.8 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(88),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
          if (hasHumanClaim)
            BoxShadow(
              color: _brassGold.withAlpha(90),
              blurRadius: 14,
              spreadRadius: 1,
            ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top compass pip: WEST (2)
          _CompassSeatPip(
            kanji: '西',
            active: activeSeat == 2,
            compact: tight,
          ),
          SizedBox(height: tight ? 2 : 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Left compass pip: NORTH (3)
              _CompassSeatPip(
                kanji: '北',
                active: activeSeat == 3,
                compact: tight,
              ),
              SizedBox(width: tight ? 6 : 10),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Round & Wall mini readout
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: tight ? 5 : 7,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: _brassGold.withAlpha(38),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _brassGold.withAlpha(95)),
                        ),
                        child: Text(
                          roundPillText,
                          style: ludiFont(
                            fontSize: tight ? 8.5 : 10,
                            fontWeight: FontWeight.w900,
                            color: _brassGlow,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: tight ? 5 : 7,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(18),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${engine.wall.length}',
                          style: ludiFont(
                            fontSize: tight ? 8.5 : 10,
                            fontWeight: FontWeight.w900,
                            color: Colors.white.withAlpha(220),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: tight ? 3 : 5),
                  // Last discard tile plinth
                  if (engine.lastDiscard != null)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: EdgeInsets.all(tight ? 2.5 : 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(55),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: hasHumanClaim
                              ? _brassGlow
                              : Colors.white.withAlpha(32),
                          width: hasHumanClaim ? 1.6 : 1,
                        ),
                      ),
                      child: MahjongTile(
                        tileId: engine.lastDiscard!,
                        size: tight ? 27 : (compact ? 34 : 44),
                        highlighted: hasHumanClaim,
                      ),
                    )
                  else
                    Container(
                      width: tight ? 32 : (compact ? 38 : 48),
                      height: tight ? 36 : (compact ? 44 : 54),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(12),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: _brassGold.withAlpha(52)),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _windKanji(engine.roundWind),
                        style: ludiFont(
                          fontSize: tight ? 17 : 22,
                          fontWeight: FontWeight.w900,
                          color: _brassGlow.withAlpha(140),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(width: tight ? 6 : 10),
              // Right compass pip: SOUTH (1)
              _CompassSeatPip(
                kanji: '南',
                active: activeSeat == 1,
                compact: tight,
              ),
            ],
          ),
          SizedBox(height: tight ? 2 : 4),
          // Bottom compass pip: EAST (0 / Human)
          _CompassSeatPip(
            kanji: '東',
            active: activeSeat == 0,
            compact: tight,
          ),
          SizedBox(height: tight ? 3 : 5),
          // Turn / Claim status pill
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: EdgeInsets.symmetric(
              horizontal: tight ? 8 : 11,
              vertical: tight ? 2 : 3.5,
            ),
            decoration: BoxDecoration(
              color: hasHumanClaim
                  ? LudiColors.gold
                  : isHuman
                  ? LudiColors.jadeBright.withAlpha(225)
                  : Colors.black.withAlpha(72),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasHumanClaim
                    ? _brassGlow
                    : isHuman
                    ? LudiColors.jadeBorder
                    : Colors.white.withAlpha(32),
                width: 1,
              ),
            ),
            child: Text(
              status,
              style: ludiFont(
                fontSize: tight ? 9 : (compact ? 10 : 11.5),
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompassSeatPip extends StatelessWidget {
  const _CompassSeatPip({
    required this.kanji,
    required this.active,
    required this.compact,
  });

  final String kanji;
  final bool active;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final dim = compact ? 16.0 : 20.0;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: dim,
      height: dim,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? LudiColors.jadeBright : Colors.white.withAlpha(14),
        border: Border.all(
          color: active ? _brassGlow : Colors.white.withAlpha(38),
          width: active ? 1.5 : 0.9,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: LudiColors.jadeBright.withAlpha(170),
                  blurRadius: 7,
                  spreadRadius: 0.5,
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        kanji,
        style: ludiFont(
          fontSize: compact ? 8.5 : 10,
          fontWeight: FontWeight.w900,
          color: active ? Colors.white : Colors.white.withAlpha(130),
          height: 1.0,
        ),
      ),
    );
  }
}

class _HandArea extends StatelessWidget {
  const _HandArea({
    required this.controller,
    required this.selectedHandIndex,
    required this.onTileTap,
    required this.compact,
    required this.tight,
  });

  final TableController controller;
  final int? selectedHandIndex;
  final void Function(int index, String tile) onTileTap;
  final bool compact;
  final bool tight;

  @override
  Widget build(BuildContext context) {
    final zh = AppI18n.current == DisplayLang.zh;
    final engine = controller.engine;
    final player = engine.players[0];
    final selected = controller.selectedTile;
    final isMyTurn = controller.canDiscard;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [LudiColors.ivoryElevated, Color(0xFFF6F2E8)],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: const Border(
          top: BorderSide(color: LudiColors.goldBorder, width: 1.5),
        ),
        boxShadow: [
          BoxShadow(
            color: _rosewoodDark.withAlpha(24),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        tight ? 6 : (compact ? 10 : 22),
        tight ? 5 : 8,
        tight ? 6 : (compact ? 10 : 22),
        tight ? 5 : 10,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top Tray Header Strip
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: tight ? 6 : 9,
                    vertical: tight ? 2 : 3,
                  ),
                  decoration: BoxDecoration(
                    color: isMyTurn
                        ? LudiColors.jadeTint
                        : LudiColors.ivorySurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isMyTurn
                          ? LudiColors.jadeBright
                          : LudiColors.warmBorder,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: tight ? 14 : 16,
                        height: tight ? 14 : 16,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isMyTurn
                              ? LudiColors.jade
                              : LudiColors.inkMuted,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _windKanji(player.seatWind),
                          style: ludiFont(
                            fontSize: tight ? 8 : 9,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '${AppI18n.t('table.hand')} · ${player.seatWind.toUpperCase()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ludiFont(
                            fontSize: tight ? 9.5 : (compact ? 10.5 : 12.5),
                            fontWeight: FontWeight.w800,
                            color: LudiColors.jadeDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (isMyTurn && selected != null && !compact) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    zh ? '再點一下或按「打出」' : 'Tap again or press Discard',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ludiFont(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: LudiColors.goldText,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              if (player.flowers.isNotEmpty)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: tight ? 6 : 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: LudiColors.goldTint,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: LudiColors.goldBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_florist_rounded,
                        size: tight ? 10 : 12,
                        color: LudiColors.gold,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${AppI18n.t('table.flowers')}: ${player.flowers.length}',
                        style: ludiFont(
                          fontSize: tight ? 9 : 10.5,
                          fontWeight: FontWeight.w800,
                          color: LudiColors.goldText,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (isMyTurn && selected != null && compact)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                zh ? '再點一下或按「打出」' : 'Tap again or press Discard',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ludiFont(
                  fontSize: tight ? 9 : 10,
                  fontWeight: FontWeight.w700,
                  color: LudiColors.goldText,
                ),
              ),
            ),

          // Human Melds Row
          if (player.melds.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 2),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: tight ? 5 : 9,
                runSpacing: 3,
                children: [
                  for (final meld in player.melds)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: meld.concealed
                            ? LudiColors.jadeTint
                            : LudiColors.ivoryCanvas,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: meld.concealed
                              ? LudiColors.jadeBorder
                              : LudiColors.warmBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            meld.kind == MeldKind.kong && meld.concealed
                                ? AppI18n.t('table.concealedKong').toUpperCase()
                                : switch (meld.kind) {
                                    MeldKind.chow => 'CHOW',
                                    MeldKind.pong => 'PONG',
                                    MeldKind.kong => 'KONG',
                                  },
                            style: ludiFont(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                              color: meld.concealed
                                  ? LudiColors.jadeDeep
                                  : LudiColors.inkSecondary,
                            ),
                          ),
                          const SizedBox(width: 3),
                          for (final tile in meld.tiles)
                            MahjongTile(
                              tileId: tile,
                              size: tight ? 16 : (compact ? 20 : 25),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

          // Active Bao Banner
          if (engine.activeBao != null)
            Padding(
              padding: const EdgeInsets.only(top: 3, bottom: 2),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: LudiColors.coralTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: LudiColors.coralBorder),
                ),
                child: Text(
                  _t('table.baoActive', {
                    'payer': engine.players[engine.activeBao!.payer].seatWind
                        .toUpperCase(),
                    'beneficiary': engine
                        .players[engine.activeBao!.beneficiary].seatWind
                        .toUpperCase(),
                    'reason': _baoReasonLabel(engine.activeBao!.reason),
                  }),
                  style: ludiFont(
                    fontSize: tight ? 9 : 10.5,
                    fontWeight: FontWeight.w800,
                    color: LudiColors.coralText,
                  ),
                ),
              ),
            ),

          // Tactile Mahjong Tile Rack with -8px Animated Lift & Gold/Emerald Halo
          Padding(
            padding: EdgeInsets.only(top: tight ? 4 : 8, bottom: 2),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 0,
                runSpacing: tight ? 2 : 4,
                children: [
                  for (var i = 0; i < player.hand.length; i++)
                    _InteractiveHandTile(
                      tileId: player.hand[i],
                      size: tight ? 23.5 : (compact ? 28 : 39),
                      selected: selectedHandIndex != null
                          ? selectedHandIndex == i
                          : selected == player.hand[i],
                      enabled: isMyTurn,
                      onTap: () => onTileTap(i, player.hand[i]),
                    ),
                ],
              ),
            ),
          ),

          // 3D-Feel Tactile Action Buttons
          if (controller.canDeclareWin ||
              controller.hasHumanSelfKong ||
              controller.canDiscard)
            Padding(
              padding: EdgeInsets.only(top: tight ? 4 : 7),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 5,
                children: [
                  if (controller.canDeclareWin)
                    _TableActionButton(
                      backgroundColor: LudiColors.gold,
                      lipColor: LudiColors.goldLip,
                      compact: tight,
                      onPressed: () {
                        AudioService().playCorrect();
                        controller.declareSelfDraw();
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.emoji_events_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            AppI18n.t('table.declareWin'),
                            style: ludiFont(
                              fontSize: tight ? 11.5 : 13.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  for (final kong in controller.humanSelfKongs)
                    _TableActionButton(
                      backgroundColor: LudiColors.jadeDeep,
                      lipColor: const Color(0xFF103120),
                      compact: tight,
                      onPressed: () {
                        AudioService().playTileClick();
                        controller.declareSelfKong(kong);
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.layers_rounded,
                            size: 14,
                            color: _brassGlow,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            kong.kind == SelfKongKind.concealed
                                ? AppI18n.t('table.concealedKong')
                                : AppI18n.t('table.addedKong'),
                            style: ludiFont(
                              fontSize: tight ? 11 : 13,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 5),
                          MahjongTile(
                            tileId: kong.tile,
                            size: tight ? 14 : 16,
                          ),
                        ],
                      ),
                    ),
                  if (controller.canDiscard)
                    _TableActionButton(
                      backgroundColor: LudiColors.jadeBright,
                      lipColor: LudiColors.jadeLip,
                      compact: tight,
                      onPressed: selected == null
                          ? null
                          : () {
                              AudioService().playTileClick();
                              controller.discardSelected();
                            },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.arrow_upward_rounded,
                            size: tight ? 14 : 16,
                            color: selected == null
                                ? LudiColors.inkMuted
                                : Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            selected == null
                                ? AppI18n.t('table.discard')
                                : '${AppI18n.t('table.discard')} ${HandCoach.tileName(selected, zh: zh)}',
                            style: ludiFont(
                              fontSize: tight ? 11.5 : 13.5,
                              fontWeight: FontWeight.w800,
                              color: selected == null
                                  ? LudiColors.inkMuted
                                  : Colors.white,
                            ),
                          ),
                          if (selected != null) ...[
                            const SizedBox(width: 5),
                            MahjongTile(
                              tileId: selected,
                              size: tight ? 14 : 16,
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),

          if (!controller.canDiscard &&
              !controller.canDeclareWin &&
              !controller.hasHumanClaim)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                _t('table.thinking', {'seat': engine.current.seatWind}),
                style: ludiFont(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: LudiColors.inkMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InteractiveHandTile extends StatelessWidget {
  const _InteractiveHandTile({
    required this.tileId,
    required this.size,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String tileId;
  final double size;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, selected ? -8 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: LudiColors.goldBright.withAlpha(140),
                    blurRadius: 10,
                    spreadRadius: 1,
                    offset: const Offset(0, 3),
                  ),
                  BoxShadow(
                    color: LudiColors.jadeBright.withAlpha(70),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: MahjongTile(
          tileId: tileId,
          size: size,
          highlighted: selected,
        ),
      ),
    );
  }
}

class _TableActionButton extends StatefulWidget {
  const _TableActionButton({
    required this.backgroundColor,
    required this.lipColor,
    required this.onPressed,
    required this.child,
    this.compact = false,
  });

  final Color backgroundColor;
  final Color lipColor;
  final VoidCallback? onPressed;
  final Widget child;
  final bool compact;

  @override
  State<_TableActionButton> createState() => _TableActionButtonState();
}

class _TableActionButtonState extends State<_TableActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final depressed = _pressed && enabled;
    const lip = 3.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: enabled ? widget.onPressed : null,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 60),
        padding: EdgeInsets.only(top: depressed ? lip : 0),
        child: Container(
          decoration: BoxDecoration(
            color: enabled ? widget.lipColor : LudiColors.warmBorder,
            borderRadius: BorderRadius.circular(13),
          ),
          padding: EdgeInsets.only(bottom: depressed ? 0 : lip),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 11 : 16,
              vertical: widget.compact ? 5.5 : 8.5,
            ),
            decoration: BoxDecoration(
              color: enabled ? widget.backgroundColor : LudiColors.ivorySurface,
              borderRadius: BorderRadius.circular(13),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

String _baoReasonLabel(BaoReason reason) => switch (reason) {
  BaoReason.twelveTiles => AppI18n.t('table.baoTwelveTiles'),
  BaoReason.bigThreeDragons => AppI18n.t('table.baoBigThreeDragons'),
  BaoReason.robbingKong => AppI18n.t('table.baoRobbingKong'),
};

class _ClaimBar extends StatelessWidget {
  const _ClaimBar({required this.controller, required this.tight});

  final TableController controller;
  final bool tight;

  @override
  Widget build(BuildContext context) {
    final discardTile = controller.engine.lastDiscard;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 8),
          child: child,
        ),
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF8E4), Color(0xFFFFF1C9)],
          ),
          border: const Border(
            top: BorderSide(color: LudiColors.gold, width: 1.6),
          ),
          boxShadow: [
            BoxShadow(
              color: LudiColors.gold.withAlpha(35),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        padding: EdgeInsets.fromLTRB(
          12,
          tight ? 5 : 8,
          12,
          tight ? 6 : 9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (discardTile != null) ...[
                  MahjongTile(
                    tileId: discardTile,
                    size: tight ? 18 : 22,
                    highlighted: true,
                  ),
                  const SizedBox(width: 7),
                ],
                Text(
                  AppI18n.t('table.claim'),
                  style: ludiFont(
                    fontSize: tight ? 12 : 13.5,
                    fontWeight: FontWeight.w900,
                    color: LudiColors.goldText,
                  ),
                ),
              ],
            ),
            SizedBox(height: tight ? 4 : 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final option in controller.humanClaims)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _TableActionButton(
                        backgroundColor: option.isWin
                            ? LudiColors.gold
                            : LudiColors.jade,
                        lipColor: option.isWin
                            ? LudiColors.goldLip
                            : LudiColors.jadeDeep,
                        compact: tight,
                        onPressed: () {
                          AudioService().playTileClick();
                          controller.claim(option);
                        },
                        child: _ClaimButtonContent(
                          option: option,
                          tight: tight,
                        ),
                      ),
                    ),
                  OutlinedButton(
                    onPressed: controller.passClaim,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: LudiColors.ivoryElevated,
                      foregroundColor: LudiColors.inkSecondary,
                      visualDensity: tight
                          ? VisualDensity.compact
                          : VisualDensity.standard,
                      side: const BorderSide(
                        color: LudiColors.warmBorderStrong,
                        width: 1.4,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      AppI18n.t('table.pass'),
                      style: ludiFont(
                        fontSize: tight ? 11.5 : 13,
                        fontWeight: FontWeight.w800,
                        color: LudiColors.inkSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClaimButtonContent extends StatelessWidget {
  const _ClaimButtonContent({required this.option, required this.tight});

  final ClaimOption option;
  final bool tight;

  @override
  Widget build(BuildContext context) {
    if (option.isWin) {
      final prefix = option.isRobbingKong
          ? AppI18n.t('table.robKong')
          : AppI18n.t('table.win');
      final faanUnit = AppI18n.t('table.faan').replaceAll('{n} ', '');
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.emoji_events_rounded, size: 15, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            '$prefix ${option.score?.faan ?? 0} $faanUnit',
            style: ludiFont(
              fontSize: tight ? 11.5 : 13,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ],
      );
    }

    final name = switch (option.meld) {
      MeldKind.pong => AppI18n.t('table.pong'),
      MeldKind.kong => AppI18n.t('table.kong'),
      MeldKind.chow => AppI18n.t('table.chow'),
      null => '',
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          style: ludiFont(
            fontSize: tight ? 11.5 : 13,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        if (option.tiles.isNotEmpty) ...[
          const SizedBox(width: 5),
          for (final t in option.tiles.take(3))
            MahjongTile(tileId: t, size: tight ? 13.5 : 16),
        ],
      ],
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({
    required this.engine,
    required this.coachReport,
    required this.onPlayAgain,
    required this.onBack,
  });

  final TableEngine engine;
  final HandCoachReport? coachReport;
  final VoidCallback onPlayAgain;
  final VoidCallback onBack;

  String _settlementSummary() {
    final score = engine.winScore!;
    if (engine.isRobbingKongWin && engine.responsiblePayer != null) {
      return _t('table.robbingKongWin', {
        'seat': engine.players[engine.responsiblePayer!].seatWind.toUpperCase(),
        'n': '${score.selfDrawTotal}',
      });
    }
    if (engine.selfDraw &&
        engine.responsiblePayer != null &&
        engine.settledBaoReason != null) {
      return _t('table.baoSelfDraw', {
        'reason': _baoReasonLabel(engine.settledBaoReason!),
        'seat': engine.players[engine.responsiblePayer!].seatWind.toUpperCase(),
        'n': '${score.selfDrawTotal}',
      });
    }
    if (engine.selfDraw) {
      return _t('table.selfDraw', {'n': '${score.selfDrawEach}'});
    }
    return _t('table.discardWin', {
      'seat': engine.players[engine.lastDiscarder ?? 0].seatWind.toUpperCase(),
      'n': '${score.discardPayout}',
    });
  }

  @override
  Widget build(BuildContext context) {
    final draw = engine.isDraw;
    final won = engine.winnerIndex == 0;
    final winner = engine.winnerIndex == null
        ? null
        : engine.players[engine.winnerIndex!];
    final score = engine.winScore;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 460;
        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  compact ? 14 : 24,
                  compact ? 14 : 22,
                  compact ? 14 : 24,
                  18,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ── Hand Outcome Card ──
                        LudiCard(
                          bottomLip: true,
                          padding: EdgeInsets.fromLTRB(
                            compact ? 16 : 24,
                            compact ? 18 : 24,
                            compact ? 16 : 24,
                            compact ? 16 : 20,
                          ),
                          borderRadius: 22,
                          borderColor: won
                              ? LudiColors.goldBorder
                              : LudiColors.warmBorder,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: compact ? 58 : 70,
                                height: compact ? 58 : 70,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: won
                                      ? LudiColors.goldTint
                                      : draw
                                      ? LudiColors.ivorySurface
                                      : LudiColors.jadeTint,
                                  border: Border.all(
                                    color: won
                                        ? LudiColors.goldBorder
                                        : draw
                                        ? LudiColors.warmBorderStrong
                                        : LudiColors.jadeBorder,
                                    width: 2.2,
                                  ),
                                ),
                                child: Icon(
                                  draw
                                      ? Icons.waves_rounded
                                      : won
                                      ? Icons.emoji_events_rounded
                                      : Icons.sentiment_dissatisfied_rounded,
                                  size: compact ? 30 : 36,
                                  color: won
                                      ? LudiColors.gold
                                      : LudiColors.jadeDeep,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                draw
                                    ? AppI18n.t('table.draw')
                                    : won
                                    ? AppI18n.t('table.youWin')
                                    : _t('table.aiWins', {
                                        'seat':
                                            winner?.seatWind.toUpperCase() ?? '',
                                      }),
                                style: ludiFont(
                                  fontSize: compact ? 21 : 24,
                                  fontWeight: FontWeight.w900,
                                  color: LudiColors.jadeDeep,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              if (draw)
                                Padding(
                                  padding: const EdgeInsets.only(top: 5),
                                  child: Text(
                                    AppI18n.t('table.drawDesc'),
                                    textAlign: TextAlign.center,
                                    style: LudiText.subtitle(
                                      color: LudiColors.inkSecondary,
                                    ),
                                  ),
                                ),
                              if (!draw && score != null) ...[
                                const SizedBox(height: 8),
                                LudiBadge(
                                  label: _t('table.faan', {'n': '${score.faan}'}),
                                  icon: Icons.stars_rounded,
                                  backgroundColor: LudiColors.jadeTint,
                                  foregroundColor: LudiColors.jadeDeep,
                                  borderColor: LudiColors.jadeBorder,
                                  fontSize: 14,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 5,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  _settlementSummary(),
                                  textAlign: TextAlign.center,
                                  style: ludiFont(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: LudiColors.inkSecondary,
                                  ),
                                ),
                                if (score.patterns.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    alignment: WrapAlignment.center,
                                    children: [
                                      for (final pattern in score.patterns)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: LudiColors.ivoryCanvas,
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: LudiColors.warmBorder,
                                            ),
                                          ),
                                          child: Text(
                                            '${AppI18n.current == DisplayLang.zh ? pattern.zh : pattern.en} '
                                            '+${pattern.faan}',
                                            style: ludiFont(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: LudiColors.ink,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                                if (engine.winningTile != null) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: LudiColors.ivoryCanvas,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: LudiColors.warmBorder,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          engine.selfDraw
                                              ? AppI18n.t('table.win')
                                              : engine.isRobbingKongWin
                                              ? AppI18n.t('table.robKong')
                                              : AppI18n.t('table.lastDiscard'),
                                          style: ludiFont(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: LudiColors.inkSecondary,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        MahjongTile(
                                          tileId: engine.winningTile!,
                                          size: 34,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),

                        // ── Post-Hand AI Coach Card ──
                        if (coachReport != null) ...[
                          const SizedBox(height: 14),
                          TableCoachCard(
                            report: coachReport!,
                            compact: compact,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ── Sticky Bottom Action Footer (Play Again always reachable) ──
            Container(
              decoration: BoxDecoration(
                color: LudiColors.ivoryElevated,
                border: const Border(
                  top: BorderSide(color: LudiColors.warmBorder, width: 1.25),
                ),
                boxShadow: [
                  BoxShadow(
                    color: _rosewoodDark.withAlpha(16),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              padding: EdgeInsets.fromLTRB(
                compact ? 12 : 20,
                compact ? 8 : 10,
                compact ? 12 : 20,
                compact ? 8 : 12,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: compact
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Ludi3DButton(
                              label: AppI18n.t('table.playAgain'),
                              icon: Icons.replay_rounded,
                              height: 44,
                              fontSize: 14,
                              onPressed: onPlayAgain,
                            ),
                            const SizedBox(height: 4),
                            TextButton(
                              onPressed: onBack,
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                              ),
                              child: Text(
                                AppI18n.t('table.back'),
                                style: ludiFont(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: LudiColors.inkSecondary,
                                ),
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            OutlinedButton(
                              onPressed: onBack,
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 13,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                AppI18n.t('table.back'),
                                style: ludiFont(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: LudiColors.inkSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Ludi3DButton(
                                label: AppI18n.t('table.playAgain'),
                                icon: Icons.replay_rounded,
                                height: 48,
                                fontSize: 15.5,
                                onPressed: onPlayAgain,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
