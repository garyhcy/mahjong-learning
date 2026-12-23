import 'dart:math';

import 'faan_calculator.dart';
import 'meld.dart';
import 'tile_set.dart';
import 'win_checker.dart';

enum TablePhase { playing, awaitingClaim, finished }

enum SelfKongKind { concealed, added }

enum BaoReason { twelveTiles, bigThreeDragons, robbingKong }

class BaoLiability {
  final int beneficiary;
  final int payer;
  final BaoReason reason;

  const BaoLiability({
    required this.beneficiary,
    required this.payer,
    required this.reason,
  });
}

class SelfKongOption {
  final int player;
  final SelfKongKind kind;
  final String tile;

  const SelfKongOption({
    required this.player,
    required this.kind,
    required this.tile,
  });
}

class TablePlayer {
  final int seatIndex;
  final String seatWind;
  final bool isHuman;
  final List<String> hand = [];
  final List<Meld> melds = [];
  final List<String> flowers = [];
  final List<String> discards = [];

  TablePlayer({
    required this.seatIndex,
    required this.seatWind,
    required this.isHuman,
  });

  int get effectiveHandSize => hand.length + melds.length * 3;
}

class ClaimOption {
  final int player;
  final MeldKind? meld;
  final List<String> tiles;
  final bool isWin;
  final bool isRobbingKong;
  final WinScore? score;

  const ClaimOption({
    required this.player,
    this.meld,
    this.tiles = const [],
    this.isWin = false,
    this.isRobbingKong = false,
    this.score,
  });
}

enum PlayerDecisionKind {
  discard,
  claimTaken,
  claimPassed,
  selfKongDeclared,
}

/// Lightweight immutable snapshot of a human player's decision during a hand,
/// recorded for deterministic post-hand coaching without mutating game rules.
class PlayerDecisionEvent {
  final int turn;
  final PlayerDecisionKind kind;
  final List<String> handBefore;
  final List<Meld> meldsBefore;
  final List<String> flowersBefore;
  final Map<int, List<Meld>> opponentMeldsBefore;
  final Map<int, List<String>> opponentDiscardsBefore;
  final String? chosenTile;
  final String? offeredTile;
  final int? fromSeat;
  final List<ClaimOption> offeredClaims;
  final ClaimOption? chosenClaim;
  final List<SelfKongOption> offeredSelfKongs;
  final SelfKongOption? chosenSelfKong;
  final bool canSelfDrawBefore;
  final bool causedDealIn;
  final int? dealInWinner;
  final BaoReason? triggeredBao;
  final int? baoBeneficiary;
  final int wallRemaining;

  const PlayerDecisionEvent({
    required this.turn,
    required this.kind,
    required this.handBefore,
    required this.meldsBefore,
    required this.flowersBefore,
    required this.opponentMeldsBefore,
    this.opponentDiscardsBefore = const {},
    this.chosenTile,
    this.offeredTile,
    this.fromSeat,
    this.offeredClaims = const [],
    this.chosenClaim,
    this.offeredSelfKongs = const [],
    this.chosenSelfKong,
    this.canSelfDrawBefore = false,
    this.causedDealIn = false,
    this.dealInWinner,
    this.triggeredBao,
    this.baoBeneficiary,
    this.wallRemaining = 0,
  });

  PlayerDecisionEvent copyWith({
    bool? causedDealIn,
    int? dealInWinner,
    BaoReason? triggeredBao,
    int? baoBeneficiary,
  }) {
    return PlayerDecisionEvent(
      turn: turn,
      kind: kind,
      handBefore: handBefore,
      meldsBefore: meldsBefore,
      flowersBefore: flowersBefore,
      opponentMeldsBefore: opponentMeldsBefore,
      opponentDiscardsBefore: opponentDiscardsBefore,
      chosenTile: chosenTile,
      offeredTile: offeredTile,
      fromSeat: fromSeat,
      offeredClaims: offeredClaims,
      chosenClaim: chosenClaim,
      offeredSelfKongs: offeredSelfKongs,
      chosenSelfKong: chosenSelfKong,
      canSelfDrawBefore: canSelfDrawBefore,
      causedDealIn: causedDealIn ?? this.causedDealIn,
      dealInWinner: dealInWinner ?? this.dealInWinner,
      triggeredBao: triggeredBao ?? this.triggeredBao,
      baoBeneficiary: baoBeneficiary ?? this.baoBeneficiary,
      wallRemaining: wallRemaining,
    );
  }
}

class TableEngine {
  TableEngine({this.seed = 1, this.playerIsDealer = true});

  final int seed;
  final bool playerIsDealer;

  final List<TablePlayer> players = [
    TablePlayer(seatIndex: 0, seatWind: 'east', isHuman: true),
    TablePlayer(seatIndex: 1, seatWind: 'south', isHuman: false),
    TablePlayer(seatIndex: 2, seatWind: 'west', isHuman: false),
    TablePlayer(seatIndex: 3, seatWind: 'north', isHuman: false),
  ];
  final List<String> wall = [];
  final List<ClaimOption> pendingClaims = [];

  TablePhase phase = TablePhase.playing;
  int currentPlayer = 0;
  String? lastDiscard;
  int? lastDiscarder;
  int? winnerIndex;
  bool isDraw = false;
  bool selfDraw = false;
  bool isRobbingKongWin = false;
  String? winningTile;
  WinScore? winScore;

  /// Table-wide active bao liability ("包後不包先": latest valid trigger wins).
  BaoLiability? activeBao;

  /// When non-null at finish, this single player pays the full self-draw total
  /// (either via 12-tile / Big 3 Dragons bao on self-draw, or via robbing kong).
  int? responsiblePayer;
  BaoReason? settledBaoReason;

  String? _lastDrawn;
  int _kongChain = 0;
  bool _drewLastWallTile = false;
  bool _isFirstEastTurn = true;
  bool _isFirstEastDiscard = false;
  SelfKongOption? _pendingSelfKong;

  bool _canDiscard = false;
  final List<String> _log = [];
  final List<PlayerDecisionEvent> _humanEvents = [];
  int _humanTurnCount = 0;
  int? _lastHumanDiscardEventIndex;
  int? _lastHumanKongEventIndex;
  bool _claimPassRecordedForWindow = false;

  List<String> get log => List.unmodifiable(_log);
  List<PlayerDecisionEvent> get humanDecisionHistory =>
      List.unmodifiable(_humanEvents);
  int get dealerIndex => playerIsDealer ? 0 : 1;
  String get roundWind => 'east';
  int get kongChain => _kongChain;
  bool get drewLastWallTile => _drewLastWallTile;
  SelfKongOption? get pendingSelfKong => _pendingSelfKong;

  bool get canCurrentDiscard => _canDiscard && phase == TablePhase.playing;
  TablePlayer get current => players[currentPlayer];

  void start() {
    final random = Random(seed);
    final tiles = <String>[
      for (final tile in TileSet.allTileCodes) ...List.filled(4, tile),
      ...TileSet.flowers,
    ]..shuffle(random);
    wall
      ..clear()
      ..addAll(tiles);
    for (final p in players) {
      p.hand.clear();
      p.melds.clear();
      p.flowers.clear();
      p.discards.clear();
    }
    pendingClaims.clear();
    phase = TablePhase.playing;
    isDraw = false;
    selfDraw = false;
    isRobbingKongWin = false;
    winnerIndex = null;
    winScore = null;
    winningTile = null;
    lastDiscard = null;
    lastDiscarder = null;
    activeBao = null;
    responsiblePayer = null;
    settledBaoReason = null;
    _lastDrawn = null;
    _kongChain = 0;
    _drewLastWallTile = false;
    _isFirstEastTurn = true;
    _isFirstEastDiscard = false;
    _pendingSelfKong = null;
    _humanEvents.clear();
    _humanTurnCount = 0;
    _lastHumanDiscardEventIndex = null;
    _lastHumanKongEventIndex = null;
    _claimPassRecordedForWindow = false;

    for (var round = 0; round < 13; round++) {
      for (final p in players) {
        p.hand.add(wall.removeAt(0));
      }
    }
    for (final p in players) {
      _replaceFlowers(p);
      p.hand.sort(TileSet.compare);
    }

    currentPlayer = dealerIndex;
    _drawForPlayer(currentPlayer);
    _canDiscard = phase == TablePhase.playing;
    _log
      ..clear()
      ..add('East opens the table. Your turn.');
    if (players[dealerIndex].isHuman) {
      _log.add('Tap a tile, then Discard.');
    }
  }

  /// Draws for the current player at the start of their turn.
  void drawForCurrent() {
    if (phase != TablePhase.playing) return;
    _kongChain = 0;
    _drewLastWallTile = false;
    _drawForPlayer(currentPlayer);
    if (phase == TablePhase.playing) {
      _canDiscard = true;
    }
  }

  void _drawForPlayer(int index) {
    if (wall.isEmpty) {
      _finishDraw();
      return;
    }
    final player = players[index];
    final tile = wall.removeAt(0);
    player.hand.add(tile);
    final replacement = _replaceFlowers(player);
    if (phase == TablePhase.finished) return;
    _lastDrawn = replacement.lastNonFlower ?? tile;
    _drewLastWallTile = wall.isEmpty;
    player.hand.sort(TileSet.compare);
  }

  ({int replacedCount, String? lastNonFlower}) _replaceFlowers(
    TablePlayer player,
  ) {
    var safety = 0;
    var replaced = 0;
    String? lastNonFlower;
    while (safety++ < 20) {
      final flowerIndex = player.hand.indexWhere(TileSet.isFlower);
      if (flowerIndex < 0) {
        return (replacedCount: replaced, lastNonFlower: lastNonFlower);
      }
      final flower = player.hand.removeAt(flowerIndex);
      player.flowers.add(flower);
      replaced++;
      if (wall.isEmpty) {
        // P1-1: Drawing the 7th (小花糊) or 8th (大花糊) flower on the final wall
        // tile completes a legal flower win instead of forcing a wall draw.
        if (player.flowers.length >= 7 &&
            phase == TablePhase.playing &&
            player.seatIndex == currentPlayer) {
          _drewLastWallTile = true;
          if (finishSelfDraw(player.seatIndex)) {
            return (replacedCount: replaced, lastNonFlower: lastNonFlower);
          }
        }
        _finishDraw();
        return (replacedCount: replaced, lastNonFlower: lastNonFlower);
      }
      final nextTile = wall.removeLast();
      player.hand.add(nextTile);
      if (!TileSet.isFlower(nextTile)) {
        lastNonFlower = nextTile;
      }
    }
    return (replacedCount: replaced, lastNonFlower: lastNonFlower);
  }

  void _finishDraw() {
    phase = TablePhase.finished;
    isDraw = true;
    winnerIndex = null;
    _canDiscard = false;
    _log.add('The wall is empty. This hand is a draw.');
  }

  /// Legal concealed kongs and added kongs available to [player] on their turn.
  List<SelfKongOption> availableSelfKongs(int player) {
    if (phase != TablePhase.playing || player != currentPlayer || !_canDiscard) {
      return const [];
    }
    if (wall.isEmpty) return const [];
    final p = players[player];
    final counts = <String, int>{};
    for (final t in p.hand) {
      counts[t] = (counts[t] ?? 0) + 1;
    }
    final options = <SelfKongOption>[];
    for (final entry in counts.entries) {
      if (entry.value == 4) {
        options.add(
          SelfKongOption(
            player: player,
            kind: SelfKongKind.concealed,
            tile: entry.key,
          ),
        );
      }
    }
    for (final meld in p.melds) {
      if (meld.kind == MeldKind.pong &&
          meld.tiles.isNotEmpty &&
          (counts[meld.tiles.first] ?? 0) >= 1) {
        options.add(
          SelfKongOption(
            player: player,
            kind: SelfKongKind.added,
            tile: meld.tiles.first,
          ),
        );
      }
    }
    return options;
  }

  /// Declares a concealed kong or added kong for [option.player]. Opens a
  /// robbing-kong window if any opponent can legally rob it; otherwise
  /// completes the kong and draws a replacement tile immediately.
  bool declareSelfKong(SelfKongOption option) {
    final available = availableSelfKongs(option.player);
    final legal = available.any(
      (o) => o.kind == option.kind && o.tile == option.tile,
    );
    if (!legal) return false;

    _claimPassRecordedForWindow = false;
    if (players[option.player].isHuman) {
      final human = players[option.player];
      _humanTurnCount++;
      _humanEvents.add(
        PlayerDecisionEvent(
          turn: _humanTurnCount,
          kind: PlayerDecisionKind.selfKongDeclared,
          handBefore: List<String>.unmodifiable(human.hand),
          meldsBefore: List<Meld>.unmodifiable(human.melds),
          flowersBefore: List<String>.unmodifiable(human.flowers),
          opponentMeldsBefore: _snapshotOpponentMelds(),
          opponentDiscardsBefore: _snapshotOpponentDiscards(),
          chosenTile: option.tile,
          offeredSelfKongs: List<SelfKongOption>.unmodifiable(available),
          chosenSelfKong: option,
          wallRemaining: wall.length,
        ),
      );
      _lastHumanKongEventIndex = _humanEvents.length - 1;
      _lastHumanDiscardEventIndex = null;
    }

    // Rule 6.7 & 6.8: East declaring a concealed kong cancels Heavenly/Earthly.
    if (option.player == dealerIndex && _isFirstEastTurn) {
      _isFirstEastTurn = false;
    }

    final robClaims = _robbingKongClaimsFor(option);
    if (robClaims.isNotEmpty) {
      _pendingSelfKong = option;
      lastDiscard = option.tile;
      lastDiscarder = option.player;
      _canDiscard = false;
      pendingClaims
        ..clear()
        ..addAll(robClaims);
      phase = TablePhase.awaitingClaim;
      final seat = players[option.player].seatWind.toUpperCase();
      _log.add('$seat declares kong (${_tileLabel(option.tile)}).');
      return true;
    }

    _completeSelfKong(option);
    return true;
  }

  List<ClaimOption> _robbingKongClaimsFor(SelfKongOption option) {
    final claims = <ClaimOption>[];
    for (final p in players) {
      if (p.seatIndex == option.player) continue;
      final wouldWin = [...p.hand, option.tile];
      // Rule 1.9: normal hands can only rob an added kong; Thirteen Orphans
      // can also rob a concealed kong.
      if (option.kind == SelfKongKind.concealed) {
        if (p.melds.isNotEmpty || !isThirteenOrphansHand(wouldWin)) {
          continue;
        }
      }
      final score = scoreWin(
        concealed: wouldWin,
        melds: p.melds,
        flowers: p.flowers,
        seatWind: p.seatWind,
        roundWind: roundWind,
        selfDraw: false,
        winningTile: option.tile,
        isRobbingKong: true,
        allowFlowerWin: false,
      );
      if (score != null) {
        claims.add(
          ClaimOption(
            player: p.seatIndex,
            isWin: true,
            isRobbingKong: true,
            tiles: [option.tile],
            score: score,
          ),
        );
      }
    }
    claims.sort(
      (a, b) => _distance(option.player, a.player)
          .compareTo(_distance(option.player, b.player)),
    );
    return claims;
  }

  void _completeSelfKong(SelfKongOption option) {
    final p = players[option.player];
    if (option.kind == SelfKongKind.concealed) {
      for (var i = 0; i < 4; i++) {
        p.hand.remove(option.tile);
      }
      p.melds.add(
        Meld(
          kind: MeldKind.kong,
          tiles: List.filled(4, option.tile),
          concealed: true,
          fromPlayer: null,
        ),
      );
      _log.add(
        '${p.seatWind.toUpperCase()} declares concealed kong (${_tileLabel(option.tile)}).',
      );
    } else {
      p.hand.remove(option.tile);
      final idx = p.melds.indexWhere(
        (m) =>
            m.kind == MeldKind.pong &&
            m.tiles.isNotEmpty &&
            m.tiles.first == option.tile,
      );
      if (idx >= 0) {
        final existing = p.melds[idx];
        p.melds[idx] = Meld(
          kind: MeldKind.kong,
          tiles: List.filled(4, option.tile),
          concealed: false,
          fromPlayer: existing.fromPlayer,
        );
      }
      _log.add(
        '${p.seatWind.toUpperCase()} adds kong (${_tileLabel(option.tile)}).',
      );
    }

    lastDiscard = null;
    lastDiscarder = null;
    pendingClaims.clear();
    currentPlayer = option.player;
    phase = TablePhase.playing;
    _canDiscard = false;
    _kongChain++;
    _drawReplacement(p);
    if (phase == TablePhase.playing) {
      _canDiscard = true;
    }
  }

  /// Discards [tile] for [player]. Returns false when the move is illegal.
  bool discardTile(int player, String tile) {
    if (phase != TablePhase.playing || player != currentPlayer) return false;
    if (!_canDiscard) return false;
    final p = players[player];
    final index = p.hand.indexOf(tile);
    if (index < 0) return false;

    _claimPassRecordedForWindow = false;
    if (p.isHuman) {
      final selfKongs = availableSelfKongs(player);
      final canWinNow = scoreSelfDrawFor(player) != null;
      _humanTurnCount++;
      _humanEvents.add(
        PlayerDecisionEvent(
          turn: _humanTurnCount,
          kind: PlayerDecisionKind.discard,
          handBefore: List<String>.unmodifiable(p.hand),
          meldsBefore: List<Meld>.unmodifiable(p.melds),
          flowersBefore: List<String>.unmodifiable(p.flowers),
          opponentMeldsBefore: _snapshotOpponentMelds(),
          opponentDiscardsBefore: _snapshotOpponentDiscards(),
          chosenTile: tile,
          offeredSelfKongs: List<SelfKongOption>.unmodifiable(selfKongs),
          canSelfDrawBefore: canWinNow,
          wallRemaining: wall.length,
        ),
      );
      _lastHumanDiscardEventIndex = _humanEvents.length - 1;
      _lastHumanKongEventIndex = null;
    }

    p.hand.removeAt(index);
    p.discards.add(tile);
    lastDiscard = tile;
    lastDiscarder = player;
    _canDiscard = false;
    _kongChain = 0;
    _drewLastWallTile = false;

    final isEarthlyWindow = _isFirstEastTurn && player == dealerIndex;
    _isFirstEastTurn = false;
    _isFirstEastDiscard = isEarthlyWindow;

    _log.add('${p.seatWind.toUpperCase()} discards ${_tileLabel(tile)}.');
    pendingClaims
      ..clear()
      ..addAll(_claimsFor(player, tile));
    if (pendingClaims.isNotEmpty) {
      phase = TablePhase.awaitingClaim;
    } else {
      _isFirstEastDiscard = false;
      _advanceTurn();
    }
    return true;
  }

  void setHandForTesting(int player, List<String> tiles) {
    players[player].hand
      ..clear()
      ..addAll(tiles);
    if (tiles.isNotEmpty) {
      _lastDrawn = tiles.last;
    }
  }

  /// Test helper for setting turn context explicitly without breaking tests.
  void setTurnFlagsForTesting({
    int? kongChain,
    bool? drewLastWallTile,
    bool? isFirstEastTurn,
    String? lastDrawn,
  }) {
    if (kongChain != null) _kongChain = kongChain;
    if (drewLastWallTile != null) _drewLastWallTile = drewLastWallTile;
    if (isFirstEastTurn != null) _isFirstEastTurn = isFirstEastTurn;
    if (lastDrawn != null) _lastDrawn = lastDrawn;
  }

  /// Ends the hand on a self-draw (or standalone flower win) when [player] has
  /// a legal winning hand.
  bool finishSelfDraw(int player) {
    if (phase != TablePhase.playing || player != currentPlayer) return false;
    final score = scoreSelfDrawFor(player);
    if (score == null) return false;
    final p = players[player];
    winnerIndex = player;
    winScore = score;
    final isFlowerOnlyWin =
        score.patterns.length == 1 &&
        (score.patterns.first.id == 'smallFlowers' ||
            score.patterns.first.id == 'bigFlowers') &&
        !isWinningHand(p.hand, meldCount: p.melds.length);
    winningTile = isFlowerOnlyWin
        ? (p.flowers.isNotEmpty ? p.flowers.last : _lastDrawn)
        : (_lastDrawn ?? (p.hand.isNotEmpty ? p.hand.last : null));
    selfDraw = true;
    isRobbingKongWin = false;
    if (activeBao != null && activeBao!.beneficiary == player) {
      responsiblePayer = activeBao!.payer;
      settledBaoReason = activeBao!.reason;
    } else {
      responsiblePayer = null;
      settledBaoReason = null;
    }
    phase = TablePhase.finished;
    _canDiscard = false;
    _log.add('${p.seatWind.toUpperCase()} wins by self-draw!');
    return true;
  }

  WinScore? scoreSelfDrawFor(int player) {
    final p = players[player];
    final heavenly = _isFirstEastTurn &&
        player == dealerIndex &&
        p.melds.isEmpty &&
        p.discards.isEmpty;
    return scoreWin(
      concealed: p.hand,
      melds: p.melds,
      flowers: p.flowers,
      seatWind: p.seatWind,
      roundWind: roundWind,
      selfDraw: true,
      winningTile: _lastDrawn ?? (p.hand.isNotEmpty ? p.hand.last : null),
      isKongDraw: _kongChain == 1,
      isDoubleKongDraw: _kongChain >= 2,
      isLastTileDraw: _drewLastWallTile,
      isHeavenlyHand: heavenly,
      allowFlowerWin: true,
    );
  }

  List<ClaimOption> _claimsFor(int discarder, String tile) {
    final options = <ClaimOption>[];
    for (final p in players) {
      if (p.seatIndex == discarder) continue;
      final wouldWin = [...p.hand, tile];
      final earthly = _isFirstEastDiscard &&
          discarder == dealerIndex &&
          p.melds.isEmpty &&
          p.discards.isEmpty;
      final score = scoreWin(
        concealed: wouldWin,
        melds: p.melds,
        flowers: p.flowers,
        seatWind: p.seatWind,
        roundWind: roundWind,
        selfDraw: false,
        winningTile: tile,
        isEarthlyHand: earthly,
        allowFlowerWin: false,
      );
      if (score != null) {
        options.add(
          ClaimOption(
            player: p.seatIndex,
            isWin: true,
            tiles: [tile],
            score: score,
          ),
        );
      }
    }

    for (final p in players) {
      if (p.seatIndex == discarder) continue;
      final count = p.hand.where((t) => t == tile).length;
      if (count >= 3 && wall.isNotEmpty) {
        options.add(
          ClaimOption(
            player: p.seatIndex,
            meld: MeldKind.kong,
            tiles: [tile, tile, tile, tile],
          ),
        );
      }
      // P1-3: Holding 3 copies of a discard allows choosing Pong instead of Kong.
      if (count >= 2) {
        options.add(
          ClaimOption(
            player: p.seatIndex,
            meld: MeldKind.pong,
            tiles: [tile, tile, tile],
          ),
        );
      }
    }

    final next = (discarder + 1) % 4;
    final r = players[next];
    if (TileSet.isNumber(tile)) {
      final rank = TileSet.rankOf(tile);
      final suit = TileSet.suitOf(tile);
      final shapes = <List<String>>[];
      for (var start = rank - 2; start <= rank; start++) {
        if (start < 1 || start > 7) continue;
        final a = '$suit$start';
        final b = '$suit${start + 1}';
        final c = '$suit${start + 2}';
        final needed = [a, b, c].where((t) => t != tile).toList();
        if (needed.every(r.hand.contains)) {
          shapes.add(TileSet.sortTiles([a, b, c]));
        }
      }
      for (final shape in shapes) {
        options.add(
          ClaimOption(player: next, meld: MeldKind.chow, tiles: shape),
        );
      }
    }

    options.sort((a, b) => _compareClaims(a, b, discarder));
    return options;
  }

  /// Compares two claim options for a tile originating from [actorSeat].
  /// Priority: Win > Kong > Pong > Chow, with ties broken by turn-order
  /// distance from [actorSeat] (截糊).
  int _compareClaims(ClaimOption a, ClaimOption b, int actorSeat) {
    if (a.isWin != b.isWin) return a.isWin ? -1 : 1;
    final rankA = a.meld == MeldKind.kong
        ? 0
        : a.meld == MeldKind.pong
        ? 1
        : 2;
    final rankB = b.meld == MeldKind.kong
        ? 0
        : b.meld == MeldKind.pong
        ? 1
        : 2;
    if (rankA != rankB) return rankA.compareTo(rankB);
    return _distance(actorSeat, a.player).compareTo(_distance(actorSeat, b.player));
  }

  /// Returns the pending claims for [player] that outrank [competingClaim]
  /// (or all of [player]'s pending claims when [competingClaim] is null).
  /// Prevents lower-priority human claims (e.g. chow) from stealing a higher-
  /// priority opponent claim (e.g. win/kong/pong) or closer-seat win (截糊).
  List<ClaimOption> eligibleClaimsFor(
    int player, {
    ClaimOption? competingClaim,
  }) {
    if (phase != TablePhase.awaitingClaim) return const [];
    final actor = lastDiscarder ?? _pendingSelfKong?.player ?? currentPlayer;
    final mine = pendingClaims.where((c) => c.player == player);
    if (competingClaim == null) {
      return mine.toList(growable: false);
    }
    return mine
        .where((c) => _compareClaims(c, competingClaim, actor) < 0)
        .toList(growable: false);
  }

  int _distance(int from, int to) => (to - from + 4) % 4;

  void applyClaim(ClaimOption option) {
    if (phase != TablePhase.awaitingClaim) return;
    final actorPlayer = players[option.player];
    if (actorPlayer.isHuman) {
      final offered = pendingClaims
          .where((c) => c.player == option.player)
          .toList(growable: false);
      _humanEvents.add(
        PlayerDecisionEvent(
          turn: _humanTurnCount == 0 ? 1 : _humanTurnCount,
          kind: PlayerDecisionKind.claimTaken,
          handBefore: List<String>.unmodifiable(actorPlayer.hand),
          meldsBefore: List<Meld>.unmodifiable(actorPlayer.melds),
          flowersBefore: List<String>.unmodifiable(actorPlayer.flowers),
          opponentMeldsBefore: _snapshotOpponentMelds(),
          opponentDiscardsBefore: _snapshotOpponentDiscards(),
          offeredTile:
              option.isRobbingKong ? _pendingSelfKong?.tile : lastDiscard,
          chosenTile:
              option.isRobbingKong ? _pendingSelfKong?.tile : lastDiscard,
          fromSeat:
              option.isRobbingKong ? _pendingSelfKong?.player : lastDiscarder,
          offeredClaims: List<ClaimOption>.unmodifiable(offered),
          chosenClaim: option,
          wallRemaining: wall.length,
        ),
      );
      _claimPassRecordedForWindow = true;
    }

    if (option.isWin) {
      winnerIndex = option.player;
      winScore = option.score;
      _isFirstEastDiscard = false;
      if (option.isRobbingKong && _pendingSelfKong != null) {
        final robbed = _pendingSelfKong!.player;
        winningTile = _pendingSelfKong!.tile;
        lastDiscarder = robbed;
        selfDraw = false;
        isRobbingKongWin = true;
        // Gary 2026-11-24 ruling: robbing a kong makes the robbed player pay
        // the full self-draw total and overrides any prior bao liability.
        activeBao = BaoLiability(
          beneficiary: option.player,
          payer: robbed,
          reason: BaoReason.robbingKong,
        );
        responsiblePayer = robbed;
        settledBaoReason = BaoReason.robbingKong;
        if (players[robbed].isHuman && _lastHumanKongEventIndex != null) {
          final idx = _lastHumanKongEventIndex!;
          _humanEvents[idx] = _humanEvents[idx].copyWith(
            causedDealIn: true,
            dealInWinner: option.player,
            triggeredBao: BaoReason.robbingKong,
            baoBeneficiary: option.player,
          );
        }
        _pendingSelfKong = null;
        _log.add(
          '${players[option.player].seatWind.toUpperCase()} robs ${players[robbed].seatWind.toUpperCase()}\'s kong!',
        );
      } else {
        winningTile = lastDiscard;
        selfDraw = false;
        isRobbingKongWin = false;
        responsiblePayer = null;
        settledBaoReason = null;
        if (lastDiscarder != null &&
            players[lastDiscarder!].isHuman &&
            !actorPlayer.isHuman &&
            _lastHumanDiscardEventIndex != null) {
          final idx = _lastHumanDiscardEventIndex!;
          _humanEvents[idx] = _humanEvents[idx].copyWith(
            causedDealIn: true,
            dealInWinner: option.player,
          );
        }
        _log.add(
          '${players[option.player].seatWind.toUpperCase()} wins on the discard!',
        );
      }
      phase = TablePhase.finished;
      pendingClaims.clear();
      return;
    }

    final p = players[option.player];
    final kind = option.meld!;
    final tile = lastDiscard!;
    final from = lastDiscarder!;
    if (kind == MeldKind.pong) {
      p.hand.remove(tile);
      p.hand.remove(tile);
    } else if (kind == MeldKind.kong) {
      p.hand.remove(tile);
      p.hand.remove(tile);
      p.hand.remove(tile);
    } else {
      for (final t in option.tiles) {
        if (t != tile) p.hand.remove(t);
      }
    }
    p.melds.add(Meld(kind: kind, tiles: option.tiles, fromPlayer: from));
    if (players[from].discards.isNotEmpty) {
      players[from].discards.removeLast();
    }
    _checkBaoAfterExposedMeld(
      beneficiary: option.player,
      feeder: from,
      addedTile: tile,
    );
    if (players[from].isHuman &&
        !p.isHuman &&
        activeBao != null &&
        activeBao!.payer == from &&
        activeBao!.beneficiary == option.player &&
        _lastHumanDiscardEventIndex != null) {
      final idx = _lastHumanDiscardEventIndex!;
      _humanEvents[idx] = _humanEvents[idx].copyWith(
        triggeredBao: activeBao!.reason,
        baoBeneficiary: option.player,
      );
    }

    lastDiscard = null;
    lastDiscarder = null;
    _isFirstEastTurn = false;
    _isFirstEastDiscard = false;
    _drewLastWallTile = false;
    pendingClaims.clear();
    currentPlayer = option.player;
    phase = TablePhase.playing;
    _canDiscard = false;
    _log.add('${p.seatWind.toUpperCase()} calls ${kind.name}.');
    if (kind == MeldKind.kong) {
      _kongChain = 1;
      _drawReplacement(p);
    } else {
      _kongChain = 0;
    }
    if (phase == TablePhase.playing) {
      _canDiscard = true;
    }
  }

  /// Records that the human player explicitly passed an offered claim window
  /// so post-hand coaching can evaluate missed wins or valuable honor pongs.
  void recordHumanClaimPass(List<ClaimOption> offeredClaims) {
    if (phase != TablePhase.awaitingClaim ||
        offeredClaims.isEmpty ||
        _claimPassRecordedForWindow) {
      return;
    }
    _claimPassRecordedForWindow = true;
    final human = players[0];
    _humanEvents.add(
      PlayerDecisionEvent(
        turn: _humanTurnCount == 0 ? 1 : _humanTurnCount,
        kind: PlayerDecisionKind.claimPassed,
        handBefore: List<String>.unmodifiable(human.hand),
        meldsBefore: List<Meld>.unmodifiable(human.melds),
        flowersBefore: List<String>.unmodifiable(human.flowers),
        opponentMeldsBefore: _snapshotOpponentMelds(),
        opponentDiscardsBefore: _snapshotOpponentDiscards(),
        offeredTile: _pendingSelfKong?.tile ?? lastDiscard,
        fromSeat: _pendingSelfKong?.player ?? lastDiscarder,
        offeredClaims: List<ClaimOption>.unmodifiable(offeredClaims),
        wallRemaining: wall.length,
      ),
    );
  }

  void _checkBaoAfterExposedMeld({
    required int beneficiary,
    required int feeder,
    required String addedTile,
  }) {
    final exposed = players[beneficiary].melds.where((m) => !m.concealed).toList();
    final exposedDragons = exposed
        .where((m) => m.tiles.isNotEmpty && TileSet.isDragon(m.tiles.first))
        .length;
    if (TileSet.isDragon(addedTile) && exposedDragons == 3) {
      activeBao = BaoLiability(
        beneficiary: beneficiary,
        payer: feeder,
        reason: BaoReason.bigThreeDragons,
      );
    }
    if (exposed.length == 4) {
      activeBao = BaoLiability(
        beneficiary: beneficiary,
        payer: feeder,
        reason: BaoReason.twelveTiles,
      );
    }
  }

  void _drawReplacement(TablePlayer player) {
    if (wall.isEmpty) {
      _finishDraw();
      return;
    }
    final drawn = wall.removeLast();
    player.hand.add(drawn);
    final replacement = _replaceFlowers(player);
    if (phase == TablePhase.finished) return;
    // Rule 1.10: drawing any flower after a kong resets the kong-draw chain.
    if (replacement.replacedCount > 0) {
      _kongChain = 0;
    }
    _lastDrawn = replacement.lastNonFlower ?? drawn;
    _drewLastWallTile = wall.isEmpty;
    player.hand.sort(TileSet.compare);
  }

  /// Applies the best non-human claim, or resolves the claim window if none.
  void passClaims() {
    if (phase != TablePhase.awaitingClaim) return;
    final aiClaims = pendingClaims
        .where((c) => !players[c.player].isHuman)
        .toList();
    if (!_claimPassRecordedForWindow) {
      final topAi = aiClaims.isEmpty ? null : aiClaims.first;
      final eligibleHuman = eligibleClaimsFor(0, competingClaim: topAi);
      if (eligibleHuman.isNotEmpty) {
        recordHumanClaimPass(eligibleHuman);
      }
    }
    if (aiClaims.isEmpty) {
      declineAllClaims();
      return;
    }
    applyClaim(aiClaims.first);
  }

  /// Declines all pending claims and continues play (completing a pending
  /// self-kong if one triggered a robbing-kong window).
  void declineAllClaims() {
    if (phase != TablePhase.awaitingClaim) return;
    pendingClaims.clear();
    _isFirstEastDiscard = false;
    if (_pendingSelfKong != null) {
      final pending = _pendingSelfKong!;
      _pendingSelfKong = null;
      _completeSelfKong(pending);
      return;
    }
    phase = TablePhase.playing;
    _advanceTurn();
  }

  void _advanceTurn() {
    if (phase == TablePhase.finished) return;
    currentPlayer = (currentPlayer + 1) % 4;
    phase = TablePhase.playing;
    drawForCurrent();
  }

  Map<int, List<Meld>> _snapshotOpponentMelds() => Map<int, List<Meld>>.unmodifiable({
    for (final p in players)
      if (!p.isHuman) p.seatIndex: List<Meld>.unmodifiable(p.melds),
  });

  Map<int, List<String>> _snapshotOpponentDiscards() =>
      Map<int, List<String>>.unmodifiable({
        for (final p in players)
          if (!p.isHuman) p.seatIndex: List<String>.unmodifiable(p.discards),
      });

  String _tileLabel(String tile) =>
      TileSet.isFlower(tile) ? tile : tile.toUpperCase();
}
