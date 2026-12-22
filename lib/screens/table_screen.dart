import 'package:flutter/material.dart';

import '../game/meld.dart';
import '../game/table_controller.dart';
import '../game/table_engine.dart';
import '../services/app_i18n.dart';
import '../services/audio_service.dart';
import '../theme/ludi_theme.dart';
import '../widgets/mahjong_tile.dart';

String _t(String key, [Map<String, String>? params]) {
  var value = AppI18n.t(key);
  params?.forEach((k, v) => value = value.replaceAll('{$k}', v));
  return value;
}

class TableScreen extends StatefulWidget {
  const TableScreen({super.key, this.seed, this.controller});

  final int? seed;

  /// Injected by tests/QA; production screens create their own controller.
  final TableController? controller;

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen> {
  late final TableController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TableController(seed: widget.seed);
    _controller.addListener(_onChanged);
    if (widget.controller == null) {
      _controller.startNewHand();
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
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
                onPlayAgain: _controller.startNewHand,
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
                        _ClaimBar(controller: _controller),
                      _HandArea(
                        controller: _controller,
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
    required this.compact,
    required this.tight,
    required this.onBack,
  });

  final int wall;
  final bool compact;
  final bool tight;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        tight ? 6 : 12,
        tight ? 2 : (compact ? 6 : 10),
        tight ? 10 : 16,
        tight ? 2 : 4,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: Icon(
              Icons.close_rounded,
              size: tight ? 20 : 23,
              color: LudiColors.ink,
            ),
            visualDensity: tight ? VisualDensity.compact : VisualDensity.standard,
            padding: tight ? const EdgeInsets.all(4) : const EdgeInsets.all(8),
            constraints: tight
                ? const BoxConstraints(minWidth: 32, minHeight: 32)
                : null,
            tooltip: AppI18n.t('table.back'),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppI18n.t('table.title'),
                  style: ludiFont(
                    fontSize: tight ? 15 : (compact ? 18 : 21),
                    fontWeight: FontWeight.w900,
                    color: LudiColors.jadeDeep,
                  ),
                ),
                if (!compact)
                  Text(
                    AppI18n.t('table.subtitle'),
                    style: ludiFont(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: LudiColors.inkSecondary,
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: tight ? 8 : 12,
              vertical: tight ? 3 : 5,
            ),
            decoration: BoxDecoration(
              color: LudiColors.ivoryElevated,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: LudiColors.warmBorder, width: 1.2),
              boxShadow: LudiShadows.soft,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.grid_view_rounded,
                  size: tight ? 13 : 15,
                  color: LudiColors.jade,
                ),
                const SizedBox(width: 5),
                Text(
                  '${AppI18n.t('table.wall')} $wall',
                  style: ludiFont(
                    fontSize: tight ? 11 : 12,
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
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 20),
      child: Row(
        children: [
          for (final seat in [3, 2, 1])
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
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
    final accent = active ? LudiColors.jade : LudiColors.inkSecondary;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.symmetric(
        horizontal: tight ? 5 : (compact ? 8 : 12),
        vertical: tight ? 3 : (compact ? 6 : 8),
      ),
      decoration: BoxDecoration(
        color: active ? LudiColors.jadeTint : LudiColors.ivoryElevated,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: active ? LudiColors.jade : LudiColors.warmBorder,
          width: active ? 1.8 : 1.1,
        ),
        boxShadow: active ? LudiShadows.soft : null,
      ),
      child: Row(
        children: [
          Container(
            width: tight ? 18 : (compact ? 22 : 28),
            height: tight ? 18 : (compact ? 22 : 28),
            decoration: BoxDecoration(
              color: active
                  ? LudiColors.jade.withAlpha(28)
                  : LudiColors.ivorySurface,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(
              active ? Icons.psychology_alt_rounded : Icons.smart_toy_outlined,
              size: tight ? 12 : (compact ? 14 : 17),
              color: accent,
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
                          fontSize: tight ? 9 : (compact ? 10 : 12),
                          fontWeight: FontWeight.w900,
                          color: active ? LudiColors.jadeDeep : accent,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    if (active) ...[
                      const SizedBox(width: 4),
                      Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: LudiColors.jadeBright,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  '${player.hand.length} tiles · ${player.melds.length} ${player.melds.length == 1 ? 'meld' : 'melds'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ludiFont(
                    fontSize: tight ? 8.5 : (compact ? 9 : 11),
                    fontWeight: FontWeight.w600,
                    color: LudiColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          if (player.flowers.isNotEmpty)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: tight ? 3 : 5,
                vertical: 1,
              ),
              decoration: BoxDecoration(
                color: LudiColors.goldTint,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: LudiColors.goldBorder),
              ),
              child: Text(
                '🌸${player.flowers.length}',
                style: TextStyle(fontSize: tight ? 8 : (compact ? 9 : 10.5)),
              ),
            ),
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
    // CRITICAL INVARIANT: Keep exact BoxDecoration(color: Color(0xFF2E6B50)) on
    // this Container so p1_fixes_test.dart board height verification matches it.
    return Container(
      margin: EdgeInsets.fromLTRB(
        compact ? 8 : 28,
        tight ? 3 : 6,
        compact ? 8 : 28,
        tight ? 3 : 6,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF2E6B50),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LudiColors.tableRim, width: 2.5),
        boxShadow: LudiShadows.elevated,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17.5),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 0.92,
              colors: [
                Colors.white.withAlpha(20),
                Colors.transparent,
                Colors.black.withAlpha(34),
              ],
              stops: const [0.0, 0.58, 1.0],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: LudiColors.goldBright.withAlpha(42),
                  width: 1,
                ),
              ),
              child: LayoutBuilder(
                builder: (context, c) {
                  return Stack(
                    children: [
                      // Counter-clockwise seats: East (0, bottom), South (1, right),
                      // West (2, top/across), North (3, left).
                      Positioned(
                        top: tight ? 4 : 8,
                        left: 0,
                        right: 0,
                        child: _RiverRow(
                          player: engine.players[2],
                          engine: engine,
                          align: WrapAlignment.center,
                          compact: compact,
                        ),
                      ),
                      Positioned(
                        top: c.maxHeight * 0.28,
                        left: 6,
                        child: _RiverColumn(
                          player: engine.players[3],
                          compact: compact,
                        ),
                      ),
                      Positioned(
                        top: c.maxHeight * 0.28,
                        right: 6,
                        child: _RiverColumn(
                          player: engine.players[1],
                          compact: compact,
                        ),
                      ),
                      Positioned(
                        bottom: tight ? 4 : 8,
                        left: 0,
                        right: 0,
                        child: _RiverRow(
                          player: engine.players[0],
                          engine: engine,
                          align: WrapAlignment.center,
                          compact: compact,
                        ),
                      ),
                      Center(
                        child: _CenterTable(
                          engine: engine,
                          compact: compact,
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
    );
  }
}

class _RiverRow extends StatelessWidget {
  const _RiverRow({
    required this.player,
    required this.engine,
    required this.align,
    required this.compact,
  });

  final TablePlayer player;
  final TableEngine engine;
  final WrapAlignment align;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final shown = player.discards.length > 8
        ? player.discards.sublist(player.discards.length - 8)
        : player.discards;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          player.seatWind.toUpperCase(),
          style: ludiFont(
            fontSize: compact ? 8 : 9,
            fontWeight: FontWeight.w800,
            color: Colors.white.withAlpha(175),
            letterSpacing: 1.1,
          ),
        ),
        SizedBox(
          height: compact ? 24 : 27,
          child: Wrap(
            alignment: align,
            spacing: 1,
            runSpacing: 1,
            children: [
              for (final tile in shown)
                MahjongTile(tileId: tile, size: compact ? 16 : 19),
            ],
          ),
        ),
      ],
    );
  }
}

class _RiverColumn extends StatelessWidget {
  const _RiverColumn({required this.player, required this.compact});

  final TablePlayer player;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final shown = player.discards.length > 6
        ? player.discards.sublist(player.discards.length - 6)
        : player.discards;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          player.seatWind[0].toUpperCase(),
          style: ludiFont(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            color: Colors.white.withAlpha(175),
          ),
        ),
        for (var i = 0; i < shown.length; i += 2)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var j = i; j < i + 2 && j < shown.length; j++)
                MahjongTile(tileId: shown[j], size: compact ? 15 : 17),
            ],
          ),
      ],
    );
  }
}

class _CenterTable extends StatelessWidget {
  const _CenterTable({
    required this.engine,
    required this.compact,
    required this.hasHumanClaim,
  });

  final TableEngine engine;
  final bool compact;
  final bool hasHumanClaim;

  @override
  Widget build(BuildContext context) {
    final isHuman = engine.currentPlayer == 0;
    final status = hasHumanClaim
        ? AppI18n.t('table.claim')
        : engine.phase == TablePhase.awaitingClaim
        ? AppI18n.t('table.claimWindow')
        : isHuman
        ? AppI18n.t('table.yourTurn')
        : _t('table.thinking', {'seat': engine.current.seatWind});

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 9 : 12,
            vertical: compact ? 2.5 : 4,
          ),
          decoration: BoxDecoration(
            color: hasHumanClaim
                ? LudiColors.gold.withAlpha(220)
                : Colors.black.withAlpha(58),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasHumanClaim
                  ? LudiColors.goldBright
                  : Colors.white.withAlpha(35),
              width: 1,
            ),
          ),
          child: Text(
            status,
            style: ludiFont(
              fontSize: compact ? 9.5 : 11.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 5),
        if (engine.lastDiscard != null)
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(32),
              borderRadius: BorderRadius.circular(9),
            ),
            child: MahjongTile(
              tileId: engine.lastDiscard!,
              size: compact ? 33 : 44,
            ),
          )
        else
          Icon(
            Icons.casino_outlined,
            size: compact ? 34 : 40,
            color: Colors.white.withAlpha(85),
          ),
      ],
    );
  }
}

class _HandArea extends StatelessWidget {
  const _HandArea({
    required this.controller,
    required this.compact,
    required this.tight,
  });

  final TableController controller;
  final bool compact;
  final bool tight;

  @override
  Widget build(BuildContext context) {
    final engine = controller.engine;
    final player = engine.players[0];
    final btnDensity = tight ? VisualDensity.compact : VisualDensity.standard;
    final btnPad = tight
        ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
        : const EdgeInsets.symmetric(horizontal: 16, vertical: 10);

    return Container(
      decoration: BoxDecoration(
        color: LudiColors.ivoryElevated,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: const Border(
          top: BorderSide(color: LudiColors.warmBorder, width: 1.25),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1F2B24).withAlpha(14),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        tight ? 6 : (compact ? 10 : 20),
        tight ? 4 : 7,
        tight ? 6 : (compact ? 10 : 20),
        tight ? 4 : 9,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: tight ? 7 : 9,
                  vertical: tight ? 1.5 : 2.5,
                ),
                decoration: BoxDecoration(
                  color: LudiColors.jadeTint,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: LudiColors.jadeBorder),
                ),
                child: Text(
                  '${AppI18n.t('table.hand')} · ${player.seatWind.toUpperCase()}',
                  style: ludiFont(
                    fontSize: tight ? 9.5 : (compact ? 11 : 12.5),
                    fontWeight: FontWeight.w800,
                    color: LudiColors.jadeDeep,
                  ),
                ),
              ),
              const Spacer(),
              if (player.flowers.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: LudiColors.goldTint,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: LudiColors.goldBorder),
                  ),
                  child: Text(
                    '${AppI18n.t('table.flowers')}: ${player.flowers.length}',
                    style: ludiFont(
                      fontSize: tight ? 9.5 : 11,
                      fontWeight: FontWeight.w800,
                      color: LudiColors.goldText,
                    ),
                  ),
                ),
            ],
          ),
          if (player.melds.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3, bottom: 2),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: tight ? 6 : 10,
                runSpacing: 2,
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
                        borderRadius: BorderRadius.circular(8),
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
                              size: tight ? 17 : (compact ? 20 : 25),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (engine.activeBao != null)
            Padding(
              padding: const EdgeInsets.only(top: 3, bottom: 3),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: LudiColors.goldTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: LudiColors.gold),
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
                    fontSize: tight ? 9.5 : 10.5,
                    fontWeight: FontWeight.w800,
                    color: LudiColors.goldText,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 3),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 940),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 0,
              runSpacing: tight ? 1 : 2,
              children: [
                for (final tile in player.hand)
                  GestureDetector(
                    onTap: controller.canDiscard
                        ? () {
                            AudioService().playTileClick();
                            controller.selectTile(tile);
                          }
                        : null,
                    child: MahjongTile(
                      tileId: tile,
                      size: tight ? 24 : (compact ? 28 : 38),
                      highlighted: controller.selectedTile == tile,
                    ),
                  ),
              ],
            ),
          ),
          if (controller.canDeclareWin ||
              controller.hasHumanSelfKong ||
              controller.canDiscard)
            Padding(
              padding: EdgeInsets.only(top: tight ? 3 : 6),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (controller.canDeclareWin)
                    FilledButton.icon(
                      onPressed: () {
                        AudioService().playCorrect();
                        controller.declareSelfDraw();
                      },
                      icon: const Icon(Icons.emoji_events_rounded, size: 16),
                      label: Text(
                        AppI18n.t('table.declareWin'),
                        style: ludiFont(
                          fontSize: tight ? 12 : 13.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: LudiColors.gold,
                        foregroundColor: Colors.white,
                        visualDensity: btnDensity,
                        padding: btnPad,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  for (final kong in controller.humanSelfKongs)
                    FilledButton.tonalIcon(
                      onPressed: () {
                        AudioService().playTileClick();
                        controller.declareSelfKong(kong);
                      },
                      icon: const Icon(Icons.layers_rounded, size: 15),
                      label: Text(
                        '${kong.kind == SelfKongKind.concealed ? AppI18n.t('table.concealedKong') : AppI18n.t('table.addedKong')} ${kong.tile.toUpperCase()}',
                        style: ludiFont(
                          fontSize: tight ? 11.5 : 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: LudiColors.jadeDeep,
                        foregroundColor: Colors.white,
                        visualDensity: btnDensity,
                        padding: btnPad,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  if (controller.canDiscard)
                    FilledButton(
                      onPressed: controller.selectedTile == null
                          ? null
                          : () {
                              AudioService().playTileClick();
                              controller.discardSelected();
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: LudiColors.jadeBright,
                        disabledBackgroundColor: LudiColors.ivorySurface,
                        disabledForegroundColor: LudiColors.inkMuted,
                        visualDensity: btnDensity,
                        padding: btnPad,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        controller.selectedTile == null
                            ? AppI18n.t('table.discard')
                            : '${AppI18n.t('table.discard')} ${controller.selectedTile}',
                        style: ludiFont(
                          fontSize: tight ? 12 : 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (!controller.canDiscard &&
              !controller.canDeclareWin &&
              !controller.hasHumanClaim)
            Padding(
              padding: const EdgeInsets.only(top: 4),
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

String _baoReasonLabel(BaoReason reason) => switch (reason) {
  BaoReason.twelveTiles => AppI18n.t('table.baoTwelveTiles'),
  BaoReason.bigThreeDragons => AppI18n.t('table.baoBigThreeDragons'),
  BaoReason.robbingKong => AppI18n.t('table.baoRobbingKong'),
};

class _ClaimBar extends StatelessWidget {
  const _ClaimBar({required this.controller});

  final TableController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: LudiColors.goldTint,
        border: Border(
          top: BorderSide(color: LudiColors.goldBorder, width: 1.25),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppI18n.t('table.claim'),
            style: ludiFont(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: LudiColors.goldText,
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final option in controller.humanClaims)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilledButton(
                      onPressed: () {
                        AudioService().playTileClick();
                        controller.claim(option);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: option.isWin
                            ? LudiColors.gold
                            : LudiColors.jade,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _claimLabel(option),
                        style: ludiFont(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                OutlinedButton(
                  onPressed: controller.passClaim,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: LudiColors.ivoryElevated,
                    foregroundColor: LudiColors.inkSecondary,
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
                      fontSize: 13,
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
    );
  }

  String _claimLabel(ClaimOption option) {
    if (option.isWin) {
      final prefix = option.isRobbingKong
          ? AppI18n.t('table.robKong')
          : AppI18n.t('table.win');
      return '$prefix ${option.score?.faan ?? 0} '
          '${AppI18n.t('table.faan').replaceAll('{n} ', '')}';
    }
    final name = switch (option.meld) {
      MeldKind.pong => AppI18n.t('table.pong'),
      MeldKind.kong => AppI18n.t('table.kong'),
      MeldKind.chow => AppI18n.t('table.chow'),
      null => '',
    };
    return '$name ${option.tiles.join(' ')}';
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({
    required this.engine,
    required this.onPlayAgain,
    required this.onBack,
  });

  final TableEngine engine;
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

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: LudiCard(
            bottomLip: true,
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
            borderRadius: 22,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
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
                    size: 40,
                    color: won ? LudiColors.gold : LudiColors.jadeDeep,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  draw
                      ? AppI18n.t('table.draw')
                      : won
                      ? AppI18n.t('table.youWin')
                      : _t('table.aiWins', {
                          'seat': winner?.seatWind.toUpperCase() ?? '',
                        }),
                  style: ludiFont(
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    color: LudiColors.jadeDeep,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (draw)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      AppI18n.t('table.drawDesc'),
                      textAlign: TextAlign.center,
                      style: LudiText.subtitle(color: LudiColors.inkSecondary),
                    ),
                  ),
                if (!draw && score != null) ...[
                  const SizedBox(height: 10),
                  LudiBadge(
                    label: _t('table.faan', {'n': '${score.faan}'}),
                    icon: Icons.stars_rounded,
                    backgroundColor: LudiColors.jadeTint,
                    foregroundColor: LudiColors.jadeDeep,
                    borderColor: LudiColors.jadeBorder,
                    fontSize: 15,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _settlementSummary(),
                    textAlign: TextAlign.center,
                    style: ludiFont(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: LudiColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final pattern in score.patterns)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: LudiColors.ivoryCanvas,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: LudiColors.warmBorder),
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
                  if (engine.winningTile != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: LudiColors.ivoryCanvas,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: LudiColors.warmBorder),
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
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: LudiColors.inkSecondary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          MahjongTile(tileId: engine.winningTile!, size: 38),
                        ],
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 24),
                Ludi3DButton(
                  label: AppI18n.t('table.playAgain'),
                  icon: Icons.replay_rounded,
                  onPressed: onPlayAgain,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: onBack,
                  child: Text(
                    AppI18n.t('table.back'),
                    style: ludiFont(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: LudiColors.inkSecondary,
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
