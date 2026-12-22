import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../game/meld.dart';
import '../game/table_controller.dart';
import '../game/table_engine.dart';
import '../services/app_i18n.dart';
import '../services/audio_service.dart';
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
      backgroundColor: const Color(0xFFF7F1E5),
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
        tight ? 2 : (compact ? 6 : 12),
        tight ? 10 : 16,
        tight ? 2 : 4,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: Icon(Icons.close_rounded, size: tight ? 20 : 24),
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
                  style: GoogleFonts.nunito(
                    fontSize: tight ? 15 : (compact ? 18 : 22),
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF244A36),
                  ),
                ),
                if (!compact)
                  Text(
                    AppI18n.t('table.subtitle'),
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: const Color(0xFF6E7E72),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: tight ? 8 : 12,
              vertical: tight ? 3 : 6,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE5DAC5)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.grid_view_rounded,
                  size: tight ? 13 : 15,
                  color: const Color(0xFF56A85C),
                ),
                const SizedBox(width: 5),
                Text(
                  '${AppI18n.t('table.wall')} $wall',
                  style: GoogleFonts.nunito(
                    fontSize: tight ? 11 : 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF4A5A4F),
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
    final accent = active ? const Color(0xFF56A85C) : const Color(0xFF9E8F7A);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.symmetric(
        horizontal: tight ? 5 : (compact ? 8 : 12),
        vertical: tight ? 3 : (compact ? 6 : 9),
      ),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFF0F8EF) : const Color(0xFFFBF8F1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? accent : const Color(0xFFE8DFCE),
          width: active ? 1.8 : 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            active ? Icons.psychology_alt_rounded : Icons.smart_toy_outlined,
            size: tight ? 13 : (compact ? 16 : 20),
            color: accent,
          ),
          SizedBox(width: tight ? 4 : 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.seatWind.toUpperCase(),
                  style: GoogleFonts.nunito(
                    fontSize: tight ? 9 : (compact ? 10 : 12),
                    fontWeight: FontWeight.w800,
                    color: accent,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  '${player.hand.length} tiles · ${player.melds.length} ${player.melds.length == 1 ? 'meld' : 'melds'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.nunito(
                    fontSize: tight ? 8.5 : (compact ? 9 : 11),
                    color: const Color(0xFF7E8B80),
                  ),
                ),
              ],
            ),
          ),
          if (player.flowers.isNotEmpty)
            Text(
              '🌸${player.flowers.length}',
              style: TextStyle(fontSize: tight ? 8.5 : (compact ? 9 : 11)),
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
        border: Border.all(color: const Color(0xFF24553F), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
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
          style: GoogleFonts.nunito(
            fontSize: compact ? 8 : 9,
            fontWeight: FontWeight.w800,
            color: Colors.white.withAlpha(150),
            letterSpacing: 1,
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
          style: GoogleFonts.nunito(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            color: Colors.white.withAlpha(150),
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
        Text(
          status,
          style: GoogleFonts.nunito(
            fontSize: compact ? 10 : 12,
            fontWeight: FontWeight.w700,
            color: Colors.white.withAlpha(210),
          ),
        ),
        const SizedBox(height: 4),
        if (engine.lastDiscard != null)
          MahjongTile(tileId: engine.lastDiscard!, size: compact ? 34 : 44)
        else
          const Icon(Icons.casino_outlined, size: 40, color: Colors.white38),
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
        : null;
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFBF8F1),
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        border: Border(top: BorderSide(color: Color(0xFFE8DFCE))),
      ),
      padding: EdgeInsets.fromLTRB(
        tight ? 6 : (compact ? 8 : 20),
        tight ? 4 : 6,
        tight ? 6 : (compact ? 8 : 20),
        tight ? 4 : 8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                '${AppI18n.t('table.hand')} · ${player.seatWind.toUpperCase()}',
                style: GoogleFonts.nunito(
                  fontSize: tight ? 10 : (compact ? 11 : 13),
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF2E4A3A),
                ),
              ),
              const Spacer(),
              if (player.flowers.isNotEmpty)
                Text(
                  '${AppI18n.t('table.flowers')}: ${player.flowers.length}',
                  style: GoogleFonts.nunito(
                    fontSize: tight ? 10 : 11,
                    color: const Color(0xFF7E8B80),
                  ),
                ),
            ],
          ),
          if (player.melds.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: tight ? 6 : 10,
                runSpacing: 2,
                children: [
                  for (final meld in player.melds)
                    Row(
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
                          style: GoogleFonts.nunito(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: meld.concealed
                                ? const Color(0xFF2E6B50)
                                : const Color(0xFF7E8B80),
                          ),
                        ),
                        const SizedBox(width: 3),
                        for (final tile in meld.tiles)
                          MahjongTile(
                            tileId: tile,
                            size: tight ? 18 : (compact ? 20 : 25),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          if (engine.activeBao != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3CD),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE8B93E)),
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
                  style: GoogleFonts.nunito(
                    fontSize: tight ? 9.5 : 10,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF6B4E16),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 2),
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
              padding: EdgeInsets.only(top: tight ? 3 : 4),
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
                      label: Text(AppI18n.t('table.declareWin')),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFD49B22),
                        foregroundColor: Colors.white,
                        visualDensity: btnDensity,
                        padding: btnPad,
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
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2E6B50),
                        foregroundColor: Colors.white,
                        visualDensity: btnDensity,
                        padding: btnPad,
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
                        backgroundColor: const Color(0xFF56A85C),
                        visualDensity: btnDensity,
                        padding: btnPad,
                      ),
                      child: Text(
                        controller.selectedTile == null
                            ? AppI18n.t('table.discard')
                            : '${AppI18n.t('table.discard')} ${controller.selectedTile}',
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
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  color: const Color(0xFF7E8B80),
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
      color: const Color(0xFFFFF6DF),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppI18n.t('table.claim'),
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF6B4E16),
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
                            ? const Color(0xFFD49B22)
                            : const Color(0xFF56A85C),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                      child: Text(_claimLabel(option)),
                    ),
                  ),
                OutlinedButton(
                  onPressed: controller.passClaim,
                  child: Text(AppI18n.t('table.pass')),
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
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                draw
                    ? Icons.waves_rounded
                    : won
                    ? Icons.emoji_events_rounded
                    : Icons.sentiment_dissatisfied_rounded,
                size: 52,
                color: won ? const Color(0xFFD49B22) : const Color(0xFF6D8E76),
              ),
              const SizedBox(height: 8),
              Text(
                draw
                    ? AppI18n.t('table.draw')
                    : won
                    ? AppI18n.t('table.youWin')
                    : _t('table.aiWins', {
                        'seat': winner?.seatWind.toUpperCase() ?? '',
                      }),
                style: GoogleFonts.nunito(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF244A36),
                ),
                textAlign: TextAlign.center,
              ),
              if (draw)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    AppI18n.t('table.drawDesc'),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(color: const Color(0xFF6E7E72)),
                  ),
                ),
              if (!draw && score != null) ...[
                const SizedBox(height: 8),
                Text(
                  _t('table.faan', {'n': '${score.faan}'}),
                  style: GoogleFonts.nunito(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF56A85C),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _settlementSummary(),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: const Color(0xFF526357),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final pattern in score.patterns)
                      Chip(
                        label: Text(
                          '${AppI18n.current == DisplayLang.zh ? pattern.zh : pattern.en} '
                          '+${pattern.faan}',
                          style: const TextStyle(fontSize: 11),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
                if (engine.winningTile != null) ...[
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        engine.selfDraw
                            ? AppI18n.t('table.win')
                            : engine.isRobbingKongWin
                            ? AppI18n.t('table.robKong')
                            : AppI18n.t('table.lastDiscard'),
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: const Color(0xFF6E7E72),
                        ),
                      ),
                      const SizedBox(width: 8),
                      MahjongTile(tileId: engine.winningTile!, size: 38),
                    ],
                  ),
                ],
              ],
              const SizedBox(height: 22),
              FilledButton(
                onPressed: onPlayAgain,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  backgroundColor: const Color(0xFF56A85C),
                ),
                child: Text(AppI18n.t('table.playAgain')),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: onBack,
                child: Text(AppI18n.t('table.back')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
