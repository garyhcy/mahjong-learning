import 'meld.dart';
import 'tile_set.dart';
import 'win_checker.dart';

class FaanPattern {
  final String id;
  final String en;
  final String zh;
  final int faan;

  const FaanPattern(this.id, this.en, this.zh, this.faan);
}

class WinScore {
  final int faan;
  final List<FaanPattern> patterns;
  final int discardPayout;
  final int selfDrawEach;

  const WinScore({
    required this.faan,
    required this.patterns,
    required this.discardPayout,
    required this.selfDrawEach,
  });

  int get selfDrawTotal => selfDrawEach * 3;
}

const _discardPayouts = <int, int>{
  3: 8,
  4: 16,
  5: 24,
  6: 32,
  7: 48,
  8: 64,
  9: 96,
  10: 128,
};

int? payoutForFaan(int faan) => _discardPayouts[faan.clamp(3, 10)];

int? selfDrawShareForFaan(int faan) {
  final payout = payoutForFaan(faan);
  return payout == null ? null : payout ~/ 2;
}

/// Scores a standalone flower win (7 flowers = Small Flower Hand 3 faan without
/// self-draw bonus; 8 flowers = Big Flower Hand 10 faan). Returns null if the
/// player has fewer than 7 flowers.
WinScore? scoreFlowerWin(List<String> flowers) {
  final unique = flowers.where(TileSet.isFlower).toSet();
  if (unique.length >= 8) {
    final payout = payoutForFaan(10)!;
    return WinScore(
      faan: 10,
      patterns: const [
        FaanPattern('bigFlowers', 'Big flower hand', '大花糊', 10),
      ],
      discardPayout: payout,
      selfDrawEach: payout ~/ 2,
    );
  }
  if (unique.length == 7) {
    final payout = payoutForFaan(3)!;
    return WinScore(
      faan: 3,
      patterns: const [
        FaanPattern('smallFlowers', 'Small flower hand', '小花糊', 3),
      ],
      discardPayout: payout,
      selfDrawEach: payout ~/ 2,
    );
  }
  return null;
}

/// Scores a complete hand (or standalone 7/8-flower win when [selfDraw] and
/// [allowFlowerWin] are true). Returns null when the hand is neither complete
/// nor a valid flower win, or is worth fewer than the table minimum of 3 faan.
WinScore? scoreWin({
  required List<String> concealed,
  required List<Meld> melds,
  required List<String> flowers,
  required String seatWind,
  required String roundWind,
  required bool selfDraw,
  String? winningTile,
  bool isKongDraw = false,
  bool isDoubleKongDraw = false,
  bool isLastTileDraw = false,
  bool isRobbingKong = false,
  bool isHeavenlyHand = false,
  bool isEarthlyHand = false,
  bool allowFlowerWin = true,
}) {
  WinScore? best;
  if (selfDraw && allowFlowerWin) {
    best = scoreFlowerWin(flowers);
  }

  final decompositions = decomposeHands(concealed, meldCount: melds.length);
  for (final decomposition in decompositions) {
    final score = _scoreDecomposition(
      concealed: concealed,
      melds: melds,
      flowers: flowers,
      seatWind: seatWind,
      roundWind: roundWind,
      selfDraw: selfDraw,
      winningTile: winningTile,
      isKongDraw: isKongDraw,
      isDoubleKongDraw: isDoubleKongDraw,
      isLastTileDraw: isLastTileDraw,
      isRobbingKong: isRobbingKong,
      isHeavenlyHand: isHeavenlyHand,
      isEarthlyHand: isEarthlyHand,
      decomposition: decomposition,
    );
    if (best == null || score.faan > best.faan) best = score;
  }

  if (best == null || best.faan < 3) return null;
  return best;
}

WinScore _scoreDecomposition({
  required List<String> concealed,
  required List<Meld> melds,
  required List<String> flowers,
  required String seatWind,
  required String roundWind,
  required bool selfDraw,
  required String? winningTile,
  required bool isKongDraw,
  required bool isDoubleKongDraw,
  required bool isLastTileDraw,
  required bool isRobbingKong,
  required bool isHeavenlyHand,
  required bool isEarthlyHand,
  required HandDecomposition decomposition,
}) {
  final patterns = <FaanPattern>[];
  final allSets = <HandSet>[
    ...decomposition.sets,
    for (final meld in melds)
      HandSet(
        meld.kind == MeldKind.chow ? HandSetKind.chow : HandSetKind.pung,
        meld.tiles,
      ),
  ];
  final allTiles = [...concealed, for (final meld in melds) ...meld.tiles];
  final numbered = allTiles.where(TileSet.isNumber);
  final suits = numbered.map(TileSet.suitOf).toSet();
  final hasHonors = allTiles.any(TileSet.isHonor);

  void add(FaanPattern pattern) => patterns.add(pattern);

  // Special limit situational hands (10 faan each).
  if (isHeavenlyHand && selfDraw) {
    add(const FaanPattern('heavenlyHand', 'Heavenly hand', '天糊', 10));
  }
  if (isEarthlyHand && !selfDraw) {
    add(const FaanPattern('earthlyHand', 'Earthly hand', '地糊', 10));
  }
  if (isDoubleKongDraw && selfDraw) {
    add(const FaanPattern('doubleKongDraw', 'Double kong draw', '槓上槓自摸', 10));
  }

  // Situational 1-faan patterns.
  if (selfDraw) {
    add(const FaanPattern('selfDraw', 'Self-draw', '自摸', 1));
  }
  if (isKongDraw && selfDraw && !isDoubleKongDraw) {
    add(const FaanPattern('kongDraw', 'Win on kong replacement', '槓上自摸', 1));
  }
  if (isLastTileDraw && selfDraw) {
    add(const FaanPattern('lastTileDraw', 'Last tile self-draw', '海底撈月', 1));
  }
  if (isRobbingKong && !selfDraw) {
    add(const FaanPattern('robbingKong', 'Robbing a kong', '搶槓', 1));
  }

  // Concealed hand: concealed kongs do NOT break concealed hand (Gary ruling).
  if (melds.every((m) => m.concealed)) {
    add(const FaanPattern('concealed', 'Concealed hand', '門前清', 1));
  }

  // Flowers (Gary ruling: complete bouquet = 2 faan, does NOT add seat flower
  // from that bouquet; individual seat flowers from incomplete groups = 1 each).
  final uniqueFlowers = flowers.where(TileSet.isFlower).toSet();
  if (uniqueFlowers.isEmpty) {
    add(const FaanPattern('noFlowers', 'No flowers', '無花', 1));
  } else if (uniqueFlowers.length >= 8) {
    add(const FaanPattern('bigFlowers', 'Big flower hand', '大花糊', 10));
  } else {
    final fullPlants = TileSet.hasAllPlants(uniqueFlowers);
    final fullSeasons = TileSet.hasAllSeasons(uniqueFlowers);
    if (fullPlants) {
      add(const FaanPattern('flowerBouquet', 'Flower bouquet', '一台花', 2));
    }
    if (fullSeasons) {
      add(const FaanPattern('flowerBouquet', 'Season bouquet', '一台花', 2));
    }
    final seatFlowers = TileSet.seatFlowersFor(seatWind);
    var seatFlowerCount = 0;
    for (final f in uniqueFlowers) {
      if (!seatFlowers.contains(f)) continue;
      if (fullPlants && TileSet.isPlantFlower(f)) continue;
      if (fullSeasons && TileSet.isSeasonFlower(f)) continue;
      seatFlowerCount++;
    }
    if (seatFlowerCount > 0) {
      add(FaanPattern(
        'seatFlower',
        seatFlowerCount == 1 ? 'Seat flower' : 'Seat flower ×$seatFlowerCount',
        seatFlowerCount == 1 ? '正花' : '正花 ×$seatFlowerCount',
        seatFlowerCount,
      ));
    }
  }

  // Structural scoring.
  if (decomposition.thirteenOrphans) {
    add(const FaanPattern('thirteenOrphans', 'Thirteen orphans', '十三么', 10));
  } else {
    final dragonSets = allSets
        .where((s) =>
            s.kind == HandSetKind.pung && TileSet.isDragon(s.tiles.first))
        .length;
    for (final set in allSets) {
      if (set.kind != HandSetKind.pung) continue;
      final tile = set.tiles.first;
      if (TileSet.isDragon(tile)) {
        add(const FaanPattern('dragonPung', 'Dragon pung', '三元牌', 1));
      }
      if (tile == seatWind) {
        add(const FaanPattern('seatWind', 'Seat wind pung', '門風', 1));
      }
      if (tile == roundWind) {
        add(const FaanPattern('roundWind', 'Round wind pung', '圈風', 1));
      }
    }

    final allChows = allSets.every((s) => s.kind == HandSetKind.chow);
    final allPungs = allSets.every((s) => s.kind == HandSetKind.pung);
    if (allChows) {
      add(const FaanPattern('allChows', 'All chows', '平糊', 1));
    }
    if (allPungs) {
      add(const FaanPattern('allPungs', 'All pungs', '對對糊', 3));
    }

    final allHonors = allTiles.every(TileSet.isHonor);
    final allTerminals = allTiles.every(TileSet.isTerminal);
    final allTerminalsOrHonors = allTiles.every(TileSet.isTerminalOrHonor);
    if (allHonors) {
      add(const FaanPattern('allHonors', 'All honours', '字一色', 10));
    } else if (allTerminals) {
      add(const FaanPattern('allTerminals', 'All terminals', '清么九', 10));
    } else if (allTerminalsOrHonors) {
      // Mixed terminals (花么): 1 faan on top of all pungs (對對糊).
      add(const FaanPattern('mixedTerminals', 'Mixed terminals', '花么', 1));
    }

    if (!allHonors && suits.length == 1) {
      if (hasHonors) {
        add(const FaanPattern('mixedSuit', 'Mixed one suit', '混一色', 3));
      } else {
        add(const FaanPattern('clearSuit', 'Clear one suit', '清一色', 7));
      }
    }

    if (dragonSets == 3) {
      add(const FaanPattern('bigDragons', 'Big three dragons', '大三元', 5));
    } else if (dragonSets == 2 && TileSet.isDragon(decomposition.pair)) {
      add(const FaanPattern('smallDragons', 'Small three dragons', '小三元', 3));
    }

    final windSets = allSets
        .where((s) => s.kind == HandSetKind.pung && TileSet.isWind(s.tiles.first))
        .length;
    if (windSets == 4) {
      add(const FaanPattern('bigWinds', 'Big four winds', '大四喜', 10));
    } else if (windSets == 3 && TileSet.isWind(decomposition.pair)) {
      add(const FaanPattern('smallWinds', 'Small four winds', '小四喜', 10));
    }

    // Four concealed pungs (坎坎糊): no melds or kongs allowed; single wait on
    // pair can win on discard, dual-pung wait requires self-draw.
    if (melds.isEmpty &&
        decomposition.sets.length == 4 &&
        decomposition.sets.every((s) => s.kind == HandSetKind.pung)) {
      final singlePairWait =
          winningTile != null && winningTile == decomposition.pair;
      if (selfDraw || singlePairWait) {
        add(const FaanPattern(
          'fourConcealedPungs',
          'Four concealed pungs',
          '坎坎糊',
          10,
        ));
      }
    }

    if (melds.where((m) => m.kind == MeldKind.kong).length == 4) {
      add(const FaanPattern('eighteenArhats', 'Eighteen arhats', '十八羅漢', 10));
    }

    // Nine gates (九蓮寶燈): concealed 1112345678999 + any same-suit tile;
    // discard win requires true nine-way wait (base 13 tiles = 1112345678999).
    if (melds.isEmpty && _isNineGates(concealed)) {
      final validNineGates = selfDraw ||
          (winningTile != null &&
              _isNineGatesNineWayWait(concealed, winningTile));
      if (validNineGates) {
        add(const FaanPattern('nineGates', 'Nine gates', '九蓮寶燈', 10));
      }
    }
  }

  final total = patterns.fold<int>(0, (sum, p) => sum + p.faan).clamp(0, 10);
  final payout = payoutForFaan(total) ?? 0;
  return WinScore(
    faan: total,
    patterns: List.unmodifiable(patterns),
    discardPayout: payout,
    selfDrawEach: payout ~/ 2,
  );
}

bool _isNineGates(List<String> concealed) {
  if (concealed.length != 14) return false;
  if (concealed.any((t) => !TileSet.isNumber(t))) return false;
  final suit = TileSet.suitOf(concealed.first);
  if (concealed.any((t) => TileSet.suitOf(t) != suit)) return false;
  final counts = <int, int>{for (var r = 1; r <= 9; r++) r: 0};
  for (final t in concealed) {
    counts[TileSet.rankOf(t)] = counts[TileSet.rankOf(t)]! + 1;
  }
  const base = [3, 1, 1, 1, 1, 1, 1, 1, 3];
  for (var i = 0; i < 9; i++) {
    if (counts[i + 1]! < base[i]) return false;
  }
  return true;
}

bool _isNineGatesNineWayWait(List<String> concealed, String winningTile) {
  if (!TileSet.isNumber(winningTile)) return false;
  final remaining = List<String>.of(concealed);
  if (!remaining.remove(winningTile)) return false;
  if (remaining.length != 13) return false;
  final suit = TileSet.suitOf(winningTile);
  if (remaining.any((t) => !TileSet.isNumber(t) || TileSet.suitOf(t) != suit)) {
    return false;
  }
  final counts = <int, int>{for (var r = 1; r <= 9; r++) r: 0};
  for (final t in remaining) {
    counts[TileSet.rankOf(t)] = counts[TileSet.rankOf(t)]! + 1;
  }
  const base = [3, 1, 1, 1, 1, 1, 1, 1, 3];
  for (var i = 0; i < 9; i++) {
    if (counts[i + 1] != base[i]) return false;
  }
  return true;
}
