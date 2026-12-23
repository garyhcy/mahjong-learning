import 'meld.dart';
import 'table_engine.dart';
import 'tile_set.dart';

enum CoachSeverity { mistake, suggestion, praise }

/// A single actionable post-hand coaching insight, optionally anchored to a
/// specific turn and visual [playedTile] / [suggestedTile] comparison.
class CoachTip {
  final CoachSeverity severity;
  final String titleEn;
  final String titleZh;
  final String bodyEn;
  final String bodyZh;
  final String? playedTile;
  final String? suggestedTile;
  final int? turn;

  const CoachTip({
    required this.severity,
    required this.titleEn,
    required this.titleZh,
    required this.bodyEn,
    required this.bodyZh,
    this.playedTile,
    this.suggestedTile,
    this.turn,
  });

  String title({required bool zh}) => zh ? titleZh : titleEn;
  String body({required bool zh}) => zh ? bodyZh : bodyEn;
}

/// Complete deterministic coaching debrief produced after a practice hand ends.
class HandCoachReport {
  final String grade; // 'S', 'A', 'B', or 'C'
  final String headlineEn;
  final String headlineZh;
  final String summaryEn;
  final String summaryZh;
  final List<CoachTip> tips;
  final int totalTurns;
  final int mistakeCount;

  const HandCoachReport({
    required this.grade,
    required this.headlineEn,
    required this.headlineZh,
    required this.summaryEn,
    required this.summaryZh,
    required this.tips,
    required this.totalTurns,
    required this.mistakeCount,
  });

  String headline({required bool zh}) => zh ? headlineZh : headlineEn;
  String summary({required bool zh}) => zh ? summaryZh : summaryEn;
}

/// Deterministic Hong Kong Mahjong (3-faan minimum, Gary's rulings) post-hand
/// decision coach.
class HandCoach {
  HandCoach._();

  static const _enRanks = [
    '',
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
  ];
  static const _zhRanks = [
    '',
    '一',
    '二',
    '三',
    '四',
    '五',
    '六',
    '七',
    '八',
    '九',
  ];

  /// Human-readable tile name without leaking internal tile codes.
  static String tileName(String code, {required bool zh}) {
    if (TileSet.isNumber(code)) {
      final suit = TileSet.suitOf(code);
      final rank = TileSet.rankOf(code);
      if (rank >= 1 && rank <= 9) {
        if (zh) {
          final suitZh = switch (suit) {
            'm' => '萬',
            's' => '索',
            'p' => '筒',
            _ => '',
          };
          return '${_zhRanks[rank]}$suitZh';
        }
        final suitEn = switch (suit) {
          'm' => 'Characters',
          's' => 'Bamboo',
          'p' => 'Circles',
          _ => '',
        };
        return '${_enRanks[rank]} $suitEn';
      }
    }
    return switch (code) {
      'east' => zh ? '東風' : 'East Wind',
      'south' => zh ? '南風' : 'South Wind',
      'west' => zh ? '西風' : 'West Wind',
      'north' => zh ? '北風' : 'North Wind',
      'red' => zh ? '紅中' : 'Red Dragon',
      'green' => zh ? '發財' : 'Green Dragon',
      'white' => zh ? '白板' : 'White Dragon',
      'f_plum' => zh ? '梅花' : 'Plum',
      'f_orchid' => zh ? '蘭花' : 'Orchid',
      'f_chrys' => zh ? '菊花' : 'Chrysanthemum',
      'f_bamboo' => zh ? '竹花' : 'Bamboo Flower',
      'f_spring' => zh ? '春花' : 'Spring',
      'f_summer' => zh ? '夏花' : 'Summer',
      'f_autumn' => zh ? '秋花' : 'Autumn',
      'f_winter' => zh ? '冬花' : 'Winter',
      _ => code,
    };
  }

  static String seatName(String seatWind, {required bool zh}) {
    return switch (seatWind) {
      'east' => zh ? '東家' : 'East',
      'south' => zh ? '南家' : 'South',
      'west' => zh ? '西家' : 'West',
      'north' => zh ? '北家' : 'North',
      _ => seatWind,
    };
  }

  static String suitName(String suit, {required bool zh}) {
    return switch (suit) {
      'm' => zh ? '萬子' : 'Characters',
      's' => zh ? '索子' : 'Bamboo',
      'p' => zh ? '筒子' : 'Circles',
      _ => suit,
    };
  }

  /// Evaluates how structurally useful [tile] is inside [hand] so efficiency
  /// coaching can distinguish breaking strong shapes from shedding isolated
  /// tiles.
  ///
  /// Scale:
  /// - Complete triplet/quad: 12.0–13.0
  /// - Complete sequence (3-in-a-row): 10.0–10.5
  /// - Pair: 7.5 (9.0 if dragon/seat/round wind)
  /// - Two-sided ryanmen (e.g. 4-5): 6.5
  /// - Edge/inside wait (1-2, 8-9, 4-6): 3.5
  /// - Isolated value honor (dragon/seat/round wind): 1.4
  /// - Isolated middle number (3–7): 1.0
  /// - Isolated 2 or 8: 0.6
  /// - Isolated terminal (1 or 9): 0.2
  /// - Isolated non-value wind: 0.0
  static double tileConnectivityScore(
    String tile,
    List<String> hand, {
    String seatWind = 'east',
    String roundWind = 'east',
  }) {
    final counts = <String, int>{};
    for (final t in hand) {
      counts[t] = (counts[t] ?? 0) + 1;
    }
    final count = counts[tile] ?? 0;
    if (count == 0) return 0.0;

    final isValueHonor =
        TileSet.isDragon(tile) || tile == seatWind || tile == roundWind;

    if (count >= 3) {
      return isValueHonor ? 13.0 : 12.0;
    }

    if (TileSet.isHonor(tile)) {
      if (count == 2) return isValueHonor ? 9.0 : 7.5;
      return isValueHonor ? 1.4 : 0.0;
    }

    if (!TileSet.isNumber(tile)) return 0.0;

    final suit = TileSet.suitOf(tile);
    final rank = TileSet.rankOf(tile);
    bool has(int r) => r >= 1 && r <= 9 && (counts['$suit$r'] ?? 0) > 0;

    final inCompleteSeq = (has(rank - 2) && has(rank - 1)) ||
        (has(rank - 1) && has(rank + 1)) ||
        (has(rank + 1) && has(rank + 2));

    var best = 0.0;
    if (inCompleteSeq) {
      best = (rank >= 3 && rank <= 7) ? 10.5 : 10.0;
    }
    if (count == 2) {
      final pairScore = (rank >= 3 && rank <= 7) ? 7.8 : 7.5;
      if (pairScore > best) best = pairScore;
    }

    if (best < 6.5) {
      // Check two-sided ryanmen: adjacent pair not pinned to 1 or 9.
      final ryanmenLeft = has(rank - 1) && rank >= 3 && rank <= 8;
      final ryanmenRight = has(rank + 1) && rank >= 2 && rank <= 7;
      if (ryanmenLeft || ryanmenRight) {
        best = 6.5;
      } else if (has(rank - 1) || has(rank + 1) || has(rank - 2) || has(rank + 2)) {
        best = 3.5;
      } else {
        // Truly isolated number tile.
        if (rank == 1 || rank == 9) {
          best = 0.2;
        } else if (rank == 2 || rank == 8) {
          best = 0.6;
        } else {
          best = 1.0;
        }
      }
    }

    return best;
  }

  /// Analyzes the completed [engine] state and human [events] to build a
  /// deterministic bilingual [HandCoachReport] with 2–4 concrete insights.
  static HandCoachReport analyze(
    TableEngine engine,
    List<PlayerDecisionEvent> events,
  ) {
    final human = engine.players[0];
    final humanWon = !engine.isDraw && engine.winnerIndex == 0;
    final discardEvents = events
        .where((e) => e.kind == PlayerDecisionKind.discard)
        .toList(growable: false);
    final totalTurns = discardEvents.length;

    final mistakesAndSuggestions = <CoachTip>[];
    final praises = <CoachTip>[];

    // 1. Deal-in & Bao Mistake Detector (放銃 / 包牌覆盤)
    final dealInTip = _detectDealInOrBao(engine, events);
    if (dealInTip != null) {
      mistakesAndSuggestions.add(dealInTip);
    }

    // 2. Missed Win / Valuable Honor Pong / Concealed Kong Detector
    final missedWinTip = _detectMissedWin(engine, events);
    if (missedWinTip != null) {
      mistakesAndSuggestions.add(missedWinTip);
    }

    // 3. Discard Efficiency Mistake Detector (效率 / 拆搭失誤)
    final efficiencyResult = _detectEfficiencyMistake(
      engine,
      discardEvents,
      skipTurn: dealInTip?.turn,
    );
    if (efficiencyResult != null) {
      mistakesAndSuggestions.add(efficiencyResult);
    }

    // 4. Missed Valuable Honor Pong or Skipped Concealed Kong
    final missedCallTip = _detectMissedCallOrConcealedKong(engine, events);
    if (missedCallTip != null) {
      mistakesAndSuggestions.add(missedCallTip);
    }

    // 5. 3-Faan Route / Exposed-Chow Trap Diagnosis (when human did not win)
    if (!humanWon) {
      final routeTip = _diagnoseThreeFaanRoute(engine, human);
      if (routeTip != null) {
        mistakesAndSuggestions.add(routeTip);
      }
    } else if (mistakesAndSuggestions.isEmpty) {
      // Winner still receives an actionable next-level HK Mahjong tip when
      // their hand was clean.
      final upgradeTip = _winnerUpgradeTip(engine, human);
      if (upgradeTip != null) {
        mistakesAndSuggestions.add(upgradeTip);
      }
    }

    // 6. Positive Highlight Detector (操作亮點肯定)
    praises.addAll(
      _detectPraises(
        engine: engine,
        events: events,
        human: human,
        humanWon: humanWon,
        dealtInOrBao: dealInTip != null,
        hadEfficiencyMistake: efficiencyResult != null,
        totalTurns: totalTurns,
      ),
    );

    // Assemble 2–4 well-balanced tips: prioritize mistakes/suggestions first,
    // while always reserving room for at least 1 earned praise.
    final finalTips = <CoachTip>[];
    final maxActionable = praises.isNotEmpty ? 3 : 4;
    for (final tip in mistakesAndSuggestions) {
      if (finalTips.length >= maxActionable) break;
      finalTips.add(tip);
    }
    if (praises.isNotEmpty && finalTips.length < 4) {
      finalTips.add(praises.first);
    }
    // Ensure minimum of 2 tips even on ultra-short synthetic hands.
    if (finalTips.length < 2 && praises.length > 1) {
      finalTips.add(praises[1]);
    }
    if (finalTips.length < 2) {
      finalTips.add(_fallbackThreeFaanReminder(human, engine.roundWind));
    }

    final mistakeCount = finalTips
        .where((t) => t.severity == CoachSeverity.mistake)
        .length;

    final dealtIn = dealInTip != null;
    final triggeredBao = events.any((e) => e.triggeredBao != null) ||
        (engine.responsiblePayer == 0 && engine.settledBaoReason != null);
    final missedWin = missedWinTip != null;

    final grade = _computeGrade(
      humanWon: humanWon,
      isDraw: engine.isDraw,
      mistakeCount: mistakeCount,
      dealtIn: dealtIn,
      triggeredBao: triggeredBao,
      missedWin: missedWin,
      winFaan: engine.winScore?.faan ?? 0,
    );

    final (:headlineEn, :headlineZh, :summaryEn, :summaryZh) = _gradeCopy(
      grade: grade,
      humanWon: humanWon,
      isDraw: engine.isDraw,
      dealtIn: dealtIn,
      triggeredBao: triggeredBao,
      winFaan: engine.winScore?.faan ?? 0,
      mistakeCount: mistakeCount,
    );

    return HandCoachReport(
      grade: grade,
      headlineEn: headlineEn,
      headlineZh: headlineZh,
      summaryEn: summaryEn,
      summaryZh: summaryZh,
      tips: List<CoachTip>.unmodifiable(finalTips),
      totalTurns: totalTurns,
      mistakeCount: mistakeCount,
    );
  }

  // ── Detector 1: Deal-in / Bao Liability ──
  static CoachTip? _detectDealInOrBao(
    TableEngine engine,
    List<PlayerDecisionEvent> events,
  ) {
    // 1A. Robbing Kong Bao (搶槓包自摸)
    final robbedEvent = events.cast<PlayerDecisionEvent?>().firstWhere(
      (e) => e!.triggeredBao == BaoReason.robbingKong,
      orElse: () => null,
    );
    if (robbedEvent != null ||
        (engine.isRobbingKongWin && engine.responsiblePayer == 0)) {
      final tile = robbedEvent?.chosenTile ?? engine.winningTile;
      final winnerSeat = robbedEvent?.dealInWinner ?? engine.winnerIndex;
      final winnerNameEn = winnerSeat != null
          ? seatName(engine.players[winnerSeat].seatWind, zh: false)
          : 'Opponent';
      final winnerNameZh = winnerSeat != null
          ? seatName(engine.players[winnerSeat].seatWind, zh: true)
          : '對手';
      final safer = robbedEvent != null && tile != null
          ? _pickSaferAlternative(
              hand: robbedEvent.handBefore,
              avoidTile: tile,
              opponentMelds: robbedEvent.opponentMeldsBefore,
              opponentDiscards: robbedEvent.opponentDiscardsBefore,
              threatSeat: winnerSeat,
              seatWind: engine.players[0].seatWind,
              roundWind: engine.roundWind,
            )
          : null;
      final tileEn = tile != null ? tileName(tile, zh: false) : 'the kong tile';
      final tileZh = tile != null ? tileName(tile, zh: true) : '該張加槓牌';
      return CoachTip(
        severity: CoachSeverity.mistake,
        turn: robbedEvent?.turn,
        playedTile: tile,
        suggestedTile: safer,
        titleEn: 'Robbed Kong Liability (Bao)',
        titleZh: '加槓被搶槓，觸發包自摸',
        bodyEn:
            'Adding a kong on $tileEn let $winnerNameEn rob your kong. Under HK rules, the robbed player pays the full self-draw amount — hold the 4th tile when opponents look close to winning.',
        bodyZh:
            '加槓$tileZh被$winnerNameZh搶槓食糊。香港規則下搶槓當包自摸，須由你一家支付全額自摸分數；牌局中後段見對手副露多時，宜改打較安全牌而非勉強加槓。',
      );
    }

    // 1B. Big Three Dragons / 12-Tile Bao triggered by human discard
    final baoEvent = events.cast<PlayerDecisionEvent?>().firstWhere(
      (e) =>
          e!.triggeredBao == BaoReason.bigThreeDragons ||
          e.triggeredBao == BaoReason.twelveTiles,
      orElse: () => null,
    );
    if (baoEvent != null ||
        (engine.responsiblePayer == 0 &&
            (engine.settledBaoReason == BaoReason.bigThreeDragons ||
                engine.settledBaoReason == BaoReason.twelveTiles))) {
      final reason = baoEvent?.triggeredBao ?? engine.settledBaoReason!;
      final tile = baoEvent?.chosenTile;
      final beneficiary = baoEvent?.baoBeneficiary ?? engine.winnerIndex;
      final oppEn = beneficiary != null
          ? seatName(engine.players[beneficiary].seatWind, zh: false)
          : 'an opponent';
      final oppZh = beneficiary != null
          ? seatName(engine.players[beneficiary].seatWind, zh: true)
          : '對手';
      final safer = baoEvent != null && tile != null
          ? _pickSaferAlternative(
              hand: baoEvent.handBefore,
              avoidTile: tile,
              opponentMelds: baoEvent.opponentMeldsBefore,
              opponentDiscards: baoEvent.opponentDiscardsBefore,
              threatSeat: beneficiary,
              seatWind: engine.players[0].seatWind,
              roundWind: engine.roundWind,
            )
          : null;
      final tileEn = tile != null ? tileName(tile, zh: false) : 'that tile';
      final tileZh = tile != null ? tileName(tile, zh: true) : '該張牌';
      if (reason == BaoReason.bigThreeDragons) {
        return CoachTip(
          severity: CoachSeverity.mistake,
          turn: baoEvent?.turn,
          playedTile: tile,
          suggestedTile: safer,
          titleEn: 'Triggered Big Three Dragons Bao',
          titleZh: '餵出第三副三元牌，觸發大三元包',
          bodyEn:
              '$oppEn already exposed 2 dragon sets. Discarding $tileEn completed their Big Three Dragons and triggered Bao liability — keep live dragons once 2 are on the table.',
          bodyZh:
              '$oppZh檯面已有兩組三元牌，打出$tileZh助對手湊齊大三元並觸發包牌責任。見對手已有兩副中發白時，生張三元牌務必扣手。',
        );
      }
      return CoachTip(
        severity: CoachSeverity.mistake,
        turn: baoEvent?.turn,
        playedTile: tile,
        suggestedTile: safer,
        titleEn: 'Triggered 12-Tile Bao Liability',
        titleZh: '餵出第四副明章，觸發十二章包',
        bodyEn:
            '$oppEn already had 3 exposed melds (9 tiles). Feeding $tileEn gave them a 4th exposed set and put you on 12-tile Bao liability.',
        bodyZh:
            '$oppZh檯面已有三組明章（九章），打出$tileZh令對手落地第四組牌並觸發十二章包。此時應優先改打檯面已見過的相對安全牌。',
      );
    }

    // 1C. Standard Discard Deal-in (放銃)
    final dealInEvent = events.cast<PlayerDecisionEvent?>().firstWhere(
      (e) => e!.causedDealIn,
      orElse: () => null,
    );
    final engineShowsDealIn = !engine.isDraw &&
        !engine.selfDraw &&
        engine.winnerIndex != null &&
        engine.winnerIndex != 0 &&
        engine.lastDiscarder == 0;

    if (dealInEvent == null && !engineShowsDealIn) return null;

    final tile = dealInEvent?.chosenTile ?? engine.winningTile;
    final winnerSeat = dealInEvent?.dealInWinner ?? engine.winnerIndex;
    final winnerMelds = dealInEvent != null && winnerSeat != null
        ? (dealInEvent.opponentMeldsBefore[winnerSeat] ?? const <Meld>[])
        : (winnerSeat != null ? engine.players[winnerSeat].melds : const <Meld>[]);
    final oppEn = winnerSeat != null
        ? seatName(engine.players[winnerSeat].seatWind, zh: false)
        : 'Opponent';
    final oppZh = winnerSeat != null
        ? seatName(engine.players[winnerSeat].seatWind, zh: true)
        : '對手';
    final tileEn = tile != null ? tileName(tile, zh: false) : 'your discard';
    final tileZh = tile != null ? tileName(tile, zh: true) : '該張牌';
    final faan = engine.winScore?.faan ?? 3;

    final safer = dealInEvent != null && tile != null
        ? _pickSaferAlternative(
            hand: dealInEvent.handBefore,
            avoidTile: tile,
            opponentMelds: dealInEvent.opponentMeldsBefore,
            opponentDiscards: dealInEvent.opponentDiscardsBefore,
            threatSeat: winnerSeat,
            seatWind: engine.players[0].seatWind,
            roundWind: engine.roundWind,
          )
        : null;

    // Diagnose why the discard was dangerous using winner's exposed melds.
    final exposedMelds = winnerMelds.where((m) => !m.concealed).toList();
    final exposedDragonCount = exposedMelds
        .where((m) => m.tiles.isNotEmpty && TileSet.isDragon(m.tiles.first))
        .length;
    final exposedSuitSet = <String>{};
    for (final m in exposedMelds) {
      if (m.tiles.isNotEmpty && TileSet.isNumber(m.tiles.first)) {
        exposedSuitSet.add(TileSet.suitOf(m.tiles.first));
      }
    }
    final exposedPongs = exposedMelds
        .where((m) => m.kind == MeldKind.pong || m.kind == MeldKind.kong)
        .length;

    String reasonEn;
    String reasonZh;
    if (tile != null && TileSet.isDragon(tile) && exposedDragonCount >= 2) {
      reasonEn =
          '$oppEn already showed $exposedDragonCount dragon sets, making $tileEn an extreme danger tile ($faan-faan deal-in).';
      reasonZh =
          '$oppZh已副露 $exposedDragonCount 副三元牌，打出$tileZh風險極高，直接放銃 $faan 番。';
    } else if (tile != null &&
        TileSet.isNumber(tile) &&
        exposedMelds.length >= 2 &&
        exposedSuitSet.length == 1 &&
        exposedSuitSet.first == TileSet.suitOf(tile)) {
      final sEn = suitName(exposedSuitSet.first, zh: false);
      final sZh = suitName(exposedSuitSet.first, zh: true);
      reasonEn =
          '$oppEn exposed ${exposedMelds.length} sets pointing to a $sEn flush (混一色/清一色). Discarding $tileEn fed their $faan-faan win.';
      reasonZh =
          '$oppZh已副露 ${exposedMelds.length} 組牌且明顯傾向$sZh一色（混一色／清一色），打出$tileZh正好放銃 $faan 番。';
    } else if (exposedPongs >= 2) {
      reasonEn =
          '$oppEn exposed $exposedPongs pongs signalling All Pungs (對對糊). Discarding live $tileEn dealt into their $faan-faan hand.';
      reasonZh =
          '$oppZh已碰出 $exposedPongs 副牌，明顯做對對糊，打出未見過的$tileZh直接放銃 $faan 番。';
    } else {
      reasonEn =
          'Discarding $tileEn dealt into $oppEn\'s $faan-faan win. Watch opponents\' exposed melds and lean toward tiles already seen in discards when defending.';
      reasonZh =
          '打出$tileZh向$oppZh放銃 $faan 番。防守時宜留意對手副露方向，優先打出檯面已見過的相對安全牌（留意對手再摸牌後亦非絕對安全）。';
    }

    if (safer != null) {
      reasonEn += ' ${tileName(safer, zh: false)} was a safer choice here.';
      reasonZh += ' 當時改打${tileName(safer, zh: true)}會較為穩陣。';
    }

    return CoachTip(
      severity: CoachSeverity.mistake,
      turn: dealInEvent?.turn,
      playedTile: tile,
      suggestedTile: safer,
      titleEn: 'Deal-In Review',
      titleZh: '關鍵放銃覆盤',
      bodyEn: reasonEn,
      bodyZh: reasonZh,
    );
  }

  // ── Detector 2: Missed Win (漏食糊) ──
  static CoachTip? _detectMissedWin(
    TableEngine engine,
    List<PlayerDecisionEvent> events,
  ) {
    for (final e in events) {
      if (e.kind == PlayerDecisionKind.claimPassed) {
        final winClaim = e.offeredClaims.cast<ClaimOption?>().firstWhere(
          (c) => c!.isWin,
          orElse: () => null,
        );
        if (winClaim != null) {
          final tile = e.offeredTile;
          final tileEn =
              tile != null ? tileName(tile, zh: false) : 'the winning tile';
          final tileZh = tile != null ? tileName(tile, zh: true) : '該張牌';
          final faan = winClaim.score?.faan ?? 3;
          return CoachTip(
            severity: CoachSeverity.mistake,
            turn: e.turn,
            suggestedTile: tile,
            titleEn: 'Missed a Legal Win!',
            titleZh: '錯過食糊機會！',
            bodyEn:
                'You passed a legal $faan-faan win on $tileEn. Once your hand meets the 3-faan minimum, claim the win right away to lock in the payout.',
            bodyZh:
                '你略過了$tileZh的 $faan 番合法食糊機會。手牌已達三番起糊門檻時，應果斷食糊鎖定勝局。',
          );
        }
      }
      if (e.kind == PlayerDecisionKind.discard && e.canSelfDrawBefore) {
        final tile = e.handBefore.isNotEmpty ? e.handBefore.last : null;
        return CoachTip(
          severity: CoachSeverity.mistake,
          turn: e.turn,
          playedTile: e.chosenTile,
          suggestedTile: tile,
          titleEn: 'Missed a Self-draw Win!',
          titleZh: '錯過自摸食糊！',
          bodyEn:
              'On turn ${e.turn}, your hand was already a legal 3+ faan self-draw win, but you discarded instead. Watch for the gold "Declare win" button!',
          bodyZh:
              '第 ${e.turn} 巡手牌已達三番自摸食糊條件，但你選擇了打牌。手牌齊章時記得留意「食糊」按鈕！',
        );
      }
    }
    return null;
  }

  // ── Detector 3: Discard Efficiency Mistake (效率 / 拆搭失誤) ──
  static CoachTip? _detectEfficiencyMistake(
    TableEngine engine,
    List<PlayerDecisionEvent> discardEvents, {
    int? skipTurn,
  }) {
    final seatWind = engine.players[0].seatWind;
    final roundWind = engine.roundWind;

    PlayerDecisionEvent? worstEvent;
    String? worstSuggested;
    double worstGap = 0.0;
    double worstPlayedScore = 0.0;
    double worstBestScore = 0.0;

    for (final e in discardEvents) {
      if (skipTurn != null && e.turn == skipTurn) continue;
      final played = e.chosenTile;
      if (played == null || e.handBefore.length < 4) continue;

      final playedScore = tileConnectivityScore(
        played,
        e.handBefore,
        seatWind: seatWind,
        roundWind: roundWind,
      );
      if (playedScore < 6.0) continue;

      // Find the lowest-connectivity tile in handBefore.
      String? bestDiscard;
      var bestScore = double.infinity;
      for (final candidate in e.handBefore.toSet()) {
        if (candidate == played) continue;
        final score = tileConnectivityScore(
          candidate,
          e.handBefore,
          seatWind: seatWind,
          roundWind: roundWind,
        );
        if (score < bestScore) {
          bestScore = score;
          bestDiscard = candidate;
        }
      }

      if (bestDiscard == null || bestScore > 1.5) continue;

      // Respect intentional flush building (混一色/清一色): if the hand+melds
      // heavily commits to one numbered suit (>= 9 tiles of that suit + honors)
      // and the player threw an off-suit numbered tile while keeping an on-suit
      // or honor tile, do NOT scold them for throwing the off-suit tile.
      if (_isIntentionalFlushDiscard(
        played: played,
        alternative: bestDiscard,
        hand: e.handBefore,
        melds: e.meldsBefore,
      )) {
        continue;
      }

      final gap = playedScore - bestScore;
      if (gap >= 5.0 && gap > worstGap) {
        worstGap = gap;
        worstEvent = e;
        worstSuggested = bestDiscard;
        worstPlayedScore = playedScore;
        worstBestScore = bestScore;
      }
    }

    if (worstEvent == null || worstSuggested == null) return null;

    final played = worstEvent.chosenTile!;
    final playedEn = tileName(played, zh: false);
    final playedZh = tileName(played, zh: true);
    final altEn = tileName(worstSuggested, zh: false);
    final altZh = tileName(worstSuggested, zh: true);

    final shapeEn = worstPlayedScore >= 12.0
        ? 'a concealed triplet'
        : worstPlayedScore >= 10.0
        ? 'a completed sequence'
        : worstPlayedScore >= 7.5
        ? 'a pair'
        : 'a two-sided wait (ryanmen)';
    final shapeZh = worstPlayedScore >= 12.0
        ? '完整暗刻'
        : worstPlayedScore >= 10.0
        ? '完整順子'
        : worstPlayedScore >= 7.5
        ? '完整對子'
        : '兩面好搭';

    final altKindEn = worstBestScore <= 0.05
        ? 'isolated non-value wind'
        : worstBestScore <= 0.25
        ? 'isolated terminal'
        : 'isolated tile';
    final altKindZh = worstBestScore <= 0.05
        ? '無番孤張風牌'
        : worstBestScore <= 0.25
        ? '孤張么九牌'
        : '孤張散牌';

    return CoachTip(
      severity: CoachSeverity.mistake,
      turn: worstEvent.turn,
      playedTile: played,
      suggestedTile: worstSuggested,
      titleEn: 'Broke Strong Shape Early',
      titleZh: '過早拆開好搭，損失牌效',
      bodyEn:
          'On turn ${worstEvent.turn}, discarding $playedEn broke $shapeEn while you still held an $altKindEn ($altEn). Shed isolated tiles first to keep your fastest waits intact.',
      bodyZh:
          '第 ${worstEvent.turn} 巡打出$playedZh拆開了$shapeZh，但手中仍有$altKindZh$altZh。應先清孤張、保留兩面搭與對子，加快聽牌速度。',
    );
  }

  // ── Detector 4: Missed Valuable Honor Pong / Skipped Concealed Kong ──
  static CoachTip? _detectMissedCallOrConcealedKong(
    TableEngine engine,
    List<PlayerDecisionEvent> events,
  ) {
    final seatWind = engine.players[0].seatWind;
    final roundWind = engine.roundWind;

    // 4A. Check skipped Concealed Kong (暗槓不破門前清)
    final declaredKongTiles = events
        .where((e) => e.kind == PlayerDecisionKind.selfKongDeclared)
        .map((e) => e.chosenTile)
        .toSet();
    for (final e in events) {
      if (e.kind != PlayerDecisionKind.discard) continue;
      final concealedKongs = e.offeredSelfKongs
          .where((k) => k.kind == SelfKongKind.concealed)
          .toList();
      if (concealedKongs.isEmpty) continue;
      final skipped = concealedKongs.first;
      if (declaredKongTiles.contains(skipped.tile)) continue;
      final tileEn = tileName(skipped.tile, zh: false);
      final tileZh = tileName(skipped.tile, zh: true);
      return CoachTip(
        severity: CoachSeverity.suggestion,
        turn: e.turn,
        playedTile: e.chosenTile,
        suggestedTile: skipped.tile,
        titleEn: 'Skipped a Free Concealed Kong',
        titleZh: '錯過暗槓補牌機會',
        bodyEn:
            'On turn ${e.turn}, you held 4 copies of $tileEn. Under HK rules, a Concealed Kong does NOT break Concealed Hand (門前清 +1 faan) and gives a free replacement draw!',
        bodyZh:
            '第 ${e.turn} 巡手握四張$tileZh可宣告暗槓。香港規則下暗槓不破門前清（仍計 1 番），而且可免費補牌兼有機會槓上自摸。',
      );
    }

    // 4B. Check passed valuable Dragon / Seat Wind / Round Wind Pong
    for (final e in events) {
      if (e.kind != PlayerDecisionKind.claimPassed) continue;
      final tile = e.offeredTile;
      if (tile == null) continue;
      final hadPongOrKong = e.offeredClaims.any(
        (c) => !c.isWin && (c.meld == MeldKind.pong || c.meld == MeldKind.kong),
      );
      if (!hadPongOrKong) continue;

      final isDragon = TileSet.isDragon(tile);
      final isSeat = tile == seatWind;
      final isRound = tile == roundWind;
      if (!isDragon && !isSeat && !isRound) continue;

      final currentGuaranteed = _guaranteedBoardFaan(
        melds: e.meldsBefore,
        flowers: e.flowersBefore,
        seatWind: seatWind,
        roundWind: roundWind,
      );
      if (currentGuaranteed >= 3) continue;

      final tileEn = tileName(tile, zh: false);
      final tileZh = tileName(tile, zh: true);
      final faanGain = (isDragon ? 1 : 0) + (isSeat ? 1 : 0) + (isRound ? 1 : 0);
      final labelEn = isDragon
          ? 'Dragon Pong (+1 faan)'
          : (isSeat && isRound)
          ? 'Double East Wind Pong (+2 faan)'
          : 'Value Wind Pong (+1 faan)';
      final labelZh = isDragon
          ? '三元牌坎（+1 番）'
          : (isSeat && isRound)
          ? '雙番東風（門風＋圈風共 +2 番）'
          : '門風／圈風（+1 番）';

      return CoachTip(
        severity: CoachSeverity.suggestion,
        turn: e.turn,
        suggestedTile: tile,
        titleEn: 'Passed Valuable Honor Pong',
        titleZh: '略過番子碰牌機會',
        bodyEn:
            'You passed $tileEn ($labelEn) while still below 3 guaranteed faan. Claiming +$faanGain faan early makes reaching Hong Kong\'s 3-faan minimum much easier.',
        bodyZh:
            '當時牌面未夠三番起糊，略過$tileZh的$labelZh較為可惜。及早碰出番子能立即鎖定 $faanGain 番，大幅降低湊三番壓力。',
      );
    }

    return null;
  }

  // ── Detector 5: 3-Faan Route / Exposed-Chow Diagnosis ──
  static CoachTip? _diagnoseThreeFaanRoute(
    TableEngine engine,
    TablePlayer human,
  ) {
    final allTiles = <String>[
      ...human.hand,
      for (final m in human.melds) ...m.tiles,
    ];
    if (allTiles.isEmpty) return null;

    final suitCounts = <String, int>{'m': 0, 's': 0, 'p': 0};
    var honorCount = 0;
    for (final t in allTiles) {
      if (TileSet.isNumber(t)) {
        final s = TileSet.suitOf(t);
        suitCounts[s] = (suitCounts[s] ?? 0) + 1;
      } else if (TileSet.isHonor(t)) {
        honorCount++;
      }
    }

    final sortedSuits = suitCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topSuit = sortedSuits.first.key;
    final topSuitCount = sortedSuits.first.value;
    final activeSuits = suitCounts.values.where((v) => v > 0).length;

    final hasExposedChow = human.melds.any(
      (m) => !m.concealed && m.kind == MeldKind.chow,
    );
    final guaranteedFaan = _guaranteedBoardFaan(
      melds: human.melds,
      flowers: human.flowers,
      seatWind: human.seatWind,
      roundWind: engine.roundWind,
    );

    // 5A. Exposed Chow 3-Faan Trap!
    if (hasExposedChow && activeSuits > 1 && guaranteedFaan < 2) {
      final exposedChow = human.melds.firstWhere(
        (m) => !m.concealed && m.kind == MeldKind.chow,
      );
      return CoachTip(
        severity: CoachSeverity.suggestion,
        playedTile:
            exposedChow.tiles.isNotEmpty ? exposedChow.tiles.first : null,
        titleEn: 'Watch the Exposed-Chow Trap',
        titleZh: '上牌斷門清，小心難達三番',
        bodyEn:
            'Calling an exposed Chow breaks Concealed Hand (門前清) and rules out All Pungs (對對糊). With only $guaranteedFaan guaranteed faan across multiple suits, stay concealed unless you have a flush or enough flowers/honors.',
        bodyZh:
            '明上會失去門前清（1 番）亦無法做對對糊（3 番）。當手牌多色且花牌與番子僅得 $guaranteedFaan 番時，宜保持門清自摸或專攻混一色，避免變成難起糊的雞糊。',
      );
    }

    // 5B. Closest 3-Faan Route guidance
    // Check Mixed One Suit (混一色) proximity: >= 9 tiles in one suit + honors.
    if (topSuitCount + honorCount >= 9 && topSuitCount >= 5) {
      final offSuitTile = human.hand.cast<String?>().firstWhere(
        (t) => TileSet.isNumber(t!) && TileSet.suitOf(t) != topSuit,
        orElse: () => null,
      );
      final sEn = suitName(topSuit, zh: false);
      final sZh = suitName(topSuit, zh: true);
      final flushTotal = topSuitCount + honorCount;
      return CoachTip(
        severity: CoachSeverity.suggestion,
        playedTile: offSuitTile,
        titleEn: '3-Faan Path: Mixed One Suit',
        titleZh: '三番路線建議：主攻混一色',
        bodyEn:
            'You already had $flushTotal tiles in $sEn + honors. Committing early to Mixed One Suit (混一色, 3 faan) and clearing off-suit tiles gives a reliable 3-faan finish without needing extra flowers.',
        bodyZh:
            '你的手牌已有 $flushTotal 張$sZh配番子，十分接近混一色（3 番）。提早清走其餘兩門雜色數牌，無須靠花牌或自摸亦能穩過三番起糊門檻。',
      );
    }

    // Check All Pungs (對對糊) proximity: >= 4 pairs/triplets and no chows.
    final handCounts = <String, int>{};
    for (final t in human.hand) {
      handCounts[t] = (handCounts[t] ?? 0) + 1;
    }
    final concealedPairsOrTrips = handCounts.values.where((c) => c >= 2).length;
    final exposedPongs = human.melds
        .where((m) => m.kind == MeldKind.pong || m.kind == MeldKind.kong)
        .length;
    if (!hasExposedChow && concealedPairsOrTrips + exposedPongs >= 4) {
      return CoachTip(
        severity: CoachSeverity.suggestion,
        titleEn: '3-Faan Path: All Pungs (對對糊)',
        titleZh: '三番路線建議：轉攻對對糊',
        bodyEn:
            'With ${concealedPairsOrTrips + exposedPongs} pairs/triplets already formed, All Pungs (對對糊, 3 faan) was your fastest 3-faan route — prioritize pongs over chows.',
        bodyZh:
            '手牌已累積 ${concealedPairsOrTrips + exposedPongs} 組對子／刻子，轉攻對對糊（3 番）最直接；切忌隨便上牌，應專心碰牌成刻。',
      );
    }

    // General 3-faan stacking route using exact flower / concealed math.
    final flowerNoteEn = _flowerFaanNote(human, zh: false);
    final flowerNoteZh = _flowerFaanNote(human, zh: true);
    final isConcealed = human.melds.every((m) => m.concealed);
    return CoachTip(
      severity: CoachSeverity.suggestion,
      titleEn: 'Plan Your 3-Faan Route Early',
      titleZh: '提早規劃三番起糊路線',
      bodyEn:
          '$flowerNoteEn ${isConcealed ? 'Staying concealed (門前清 +1) plus Self-draw (+1) and All Chows/Value Honor (+1) reaches 3 faan cleanly.' : 'Once open, aim for Mixed One Suit (3 faan), All Pungs (3 faan), or value honors to hit 3 faan.'}',
      bodyZh:
          '$flowerNoteZh${isConcealed ? '保持門前清（1 番）配自摸（1 番）及平糊／番子（1 番）即可湊夠三番；或早段選定一門做混一色。' : '開副露後失去門前清，應盡早鎖定混一色（3 番）、對對糊（3 番）或番子坎湊夠三番。'}',
    );
  }

  static CoachTip? _winnerUpgradeTip(TableEngine engine, TablePlayer human) {
    final faan = engine.winScore?.faan ?? 3;
    if (faan >= 6) return null;
    return CoachTip(
      severity: CoachSeverity.suggestion,
      titleEn: 'Level Up Beyond 3 Faan',
      titleZh: '進階目標：由三番衝擊大牌',
      bodyEn:
          'You locked in a clean $faan-faan win. Next hand, check early if 9+ tiles share one suit or 4+ pairs appear — pushing for Mixed One Suit (3 faan) + honors can double your payout!',
      bodyZh:
          '這局穩奪 $faan 番食糊！下局起手如見單門數牌連番子達 9 張以上，或有 4 對以上對子，不妨果斷衝混一色或對對糊提升番數收益。',
    );
  }

  // ── Detector 6: Positive Highlights (操作亮點肯定) ──
  static List<CoachTip> _detectPraises({
    required TableEngine engine,
    required List<PlayerDecisionEvent> events,
    required TablePlayer human,
    required bool humanWon,
    required bool dealtInOrBao,
    required bool hadEfficiencyMistake,
    required int totalTurns,
  }) {
    final out = <CoachTip>[];
    final hadConcealedKong = human.melds.any(
      (m) => m.kind == MeldKind.kong && m.concealed,
    );
    final preservedConcealed = human.melds.every((m) => m.concealed);

    if (humanWon && engine.winScore != null) {
      final score = engine.winScore!;
      final topPattern = score.patterns.isNotEmpty
          ? score.patterns.reduce((a, b) => a.faan >= b.faan ? a : b)
          : null;
      if (hadConcealedKong && preservedConcealed) {
        final kongTile = human.melds
            .firstWhere((m) => m.kind == MeldKind.kong && m.concealed)
            .tiles
            .first;
        out.add(
          CoachTip(
            severity: CoachSeverity.praise,
            suggestedTile: kongTile,
            titleEn: 'Textbook Concealed Kong + Concealed Hand',
            titleZh: '暗槓保留門前清，教科書級操作！',
            bodyEn:
                'You declared a Concealed Kong on ${tileName(kongTile, zh: false)} without breaking Concealed Hand (門前清) and finished with ${score.faan} faan!',
            bodyZh:
                '果斷暗槓${tileName(kongTile, zh: true)}補牌，同時完美保留門前清（暗槓不破門前清），最終以 ${score.faan} 番食糊！',
          ),
        );
      } else {
        final patternEn = topPattern != null ? ' featuring ${topPattern.en}' : '';
        final patternZh = topPattern != null ? '（含${topPattern.zh}）' : '';
        out.add(
          CoachTip(
            severity: CoachSeverity.praise,
            suggestedTile: engine.winningTile,
            titleEn: score.faan >= 6
                ? 'Masterful ${score.faan}-Faan Victory!'
                : 'Clean ${score.faan}-Faan Win!',
            titleZh: score.faan >= 6
                ? '漂亮！${score.faan} 番大糊勝出'
                : '穩健食糊，拿下 ${score.faan} 番！',
            bodyEn:
                'Great execution finishing with ${score.faan} faan$patternEn${engine.selfDraw ? ' by self-draw' : ' on the discard'}.',
            bodyZh:
                '牌型組織清晰，成功以${engine.selfDraw ? '自摸' : '食出銃'}拿下 ${score.faan} 番$patternZh，穩穩達標起糊。',
          ),
        );
      }
    }

    if (!humanWon && hadConcealedKong && preservedConcealed) {
      final kongTile = human.melds
          .firstWhere((m) => m.kind == MeldKind.kong && m.concealed)
          .tiles
          .first;
      out.add(
        CoachTip(
          severity: CoachSeverity.praise,
          suggestedTile: kongTile,
          titleEn: 'Smart Concealed Kong',
          titleZh: '果斷暗槓，兼顧門前清',
          bodyEn:
              'Declaring a Concealed Kong on ${tileName(kongTile, zh: false)} gave you a free replacement draw while keeping Concealed Hand (門前清) intact.',
          bodyZh:
              '暗槓${tileName(kongTile, zh: true)}既可額外補牌，又不破門前清，是非常正確的香港牌技巧。',
        ),
      );
    }

    if (!hadEfficiencyMistake && totalTurns >= 2) {
      out.add(
        CoachTip(
          severity: CoachSeverity.praise,
          titleEn: 'Sharp Discard Discipline',
          titleZh: '牌效出色，打牌有條理',
          bodyEn:
              'Across $totalTurns turns, you cleared isolated tiles first without breaking strong pairs or two-sided waits.',
          bodyZh:
              '整局 $totalTurns 巡打牌脈絡清晰，優先清走孤張、沒有胡亂拆開好搭或對子，基本功紮實。',
        ),
      );
    }

    if (!dealtInOrBao && (!humanWon || out.isEmpty)) {
      out.add(
        CoachTip(
          severity: CoachSeverity.praise,
          titleEn: 'Zero Deal-Ins Defense',
          titleZh: '防守穩健，全場零放銃',
          bodyEn:
              'You avoided dealing into any opponent win or triggering Bao liability — disciplined defense saves huge points over a full 16-hand match.',
          bodyZh:
              '全場零放銃亦無觸發任何包牌，在半銃制下守住防線就是最實際的得分優勢。',
        ),
      );
    }

    return out;
  }

  static CoachTip _fallbackThreeFaanReminder(
    TablePlayer human,
    String roundWind,
  ) {
    return CoachTip(
      severity: CoachSeverity.praise,
      titleEn: 'Solid Table Awareness',
      titleZh: '熟悉實戰節奏',
      bodyEn:
          'Every practice hand sharpens your 3-faan judgment: keep isolated winds moving early and track opponents\' exposed melds.',
      bodyZh:
          '每一局實戰都在建立牌感：記得先清無番孤張、留意對手副露方向，並提早鎖定三番起糊路線。',
    );
  }

  // ── Internal Helpers ──

  static bool _isIntentionalFlushDiscard({
    required String played,
    required String alternative,
    required List<String> hand,
    required List<Meld> melds,
  }) {
    if (!TileSet.isNumber(played)) return false;
    final all = [...hand, for (final m in melds) ...m.tiles];
    final counts = <String, int>{'m': 0, 's': 0, 'p': 0};
    var honors = 0;
    for (final t in all) {
      if (TileSet.isNumber(t)) {
        final s = TileSet.suitOf(t);
        counts[s] = (counts[s] ?? 0) + 1;
      } else if (TileSet.isHonor(t)) {
        honors++;
      }
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final domSuit = sorted.first.key;
    final domTotal = sorted.first.value + honors;
    if (domTotal < 9 || sorted.first.value < 6) return false;
    final playedOffSuit = TileSet.suitOf(played) != domSuit;
    final altOnFlush = TileSet.isHonor(alternative) ||
        (TileSet.isNumber(alternative) && TileSet.suitOf(alternative) == domSuit);
    return playedOffSuit && altOnFlush;
  }

  static int _guaranteedBoardFaan({
    required List<Meld> melds,
    required List<String> flowers,
    required String seatWind,
    required String roundWind,
  }) {
    var faan = 0;
    final uniqueFlowers = flowers.where(TileSet.isFlower).toSet();
    if (uniqueFlowers.isEmpty) {
      faan += 1; // 無花
    } else {
      // Gary 2026-11-24 ruling: complete bouquet = 2 faan, does NOT add seat
      // flower from that bouquet.
      final fullPlants = TileSet.hasAllPlants(uniqueFlowers);
      final fullSeasons = TileSet.hasAllSeasons(uniqueFlowers);
      if (fullPlants) faan += 2;
      if (fullSeasons) faan += 2;
      final seatFlowers = TileSet.seatFlowersFor(seatWind);
      for (final f in uniqueFlowers) {
        if (!seatFlowers.contains(f)) continue;
        if (fullPlants && TileSet.isPlantFlower(f)) continue;
        if (fullSeasons && TileSet.isSeasonFlower(f)) continue;
        faan += 1;
      }
    }
    for (final m in melds) {
      if (m.kind == MeldKind.chow || m.tiles.isEmpty) continue;
      final tile = m.tiles.first;
      if (TileSet.isDragon(tile)) faan += 1;
      if (tile == seatWind) faan += 1;
      if (tile == roundWind) faan += 1;
    }
    return faan;
  }

  static String _flowerFaanNote(TablePlayer human, {required bool zh}) {
    final uniqueFlowers = human.flowers.where(TileSet.isFlower).toSet();
    if (uniqueFlowers.isEmpty) {
      return zh ? '你手握無花（1 番）。' : 'You held No Flowers (+1 faan).';
    }
    final fullPlants = TileSet.hasAllPlants(uniqueFlowers);
    final fullSeasons = TileSet.hasAllSeasons(uniqueFlowers);
    if (fullPlants || fullSeasons) {
      return zh
          ? '你已湊齊一台花（2 番，不另累加同組門風花）。'
          : 'You held a complete Flower Bouquet (+2 faan, non-stacking with its seat flower).';
    }
    final seatFlowers = TileSet.seatFlowersFor(human.seatWind);
    final matchCount = uniqueFlowers.where(seatFlowers.contains).length;
    if (matchCount > 0) {
      return zh
          ? '你持有 $matchCount 張正花（+$matchCount 番）。'
          : 'You held $matchCount Seat Flower${matchCount == 1 ? '' : 's'} (+$matchCount faan).';
    }
    return zh
        ? '你的花牌未中門風（0 番，不計無花）。'
        : 'Your flowers were non-matching (0 faan, and No Flowers no longer applies).';
  }

  static String? _pickSaferAlternative({
    required List<String> hand,
    required String avoidTile,
    required Map<int, List<Meld>> opponentMelds,
    required Map<int, List<String>> opponentDiscards,
    required int? threatSeat,
    required String seatWind,
    required String roundWind,
  }) {
    final candidates = hand.where((t) => t != avoidTile).toSet().toList();
    if (candidates.isEmpty) return null;

    final threatMelds = threatSeat != null
        ? (opponentMelds[threatSeat] ?? const <Meld>[])
        : const <Meld>[];
    final threatSuits = <String>{};
    var threatDragons = 0;
    for (final m in threatMelds.where((m) => !m.concealed)) {
      if (m.tiles.isEmpty) continue;
      if (TileSet.isNumber(m.tiles.first)) {
        threatSuits.add(TileSet.suitOf(m.tiles.first));
      } else if (TileSet.isDragon(m.tiles.first)) {
        threatDragons++;
      }
    }
    final threatDiscards = threatSeat != null
        ? (opponentDiscards[threatSeat] ?? const <String>[]).toSet()
        : const <String>{};
    final allDiscards = <String>{
      for (final list in opponentDiscards.values) ...list,
    };

    String? best;
    var bestDanger = double.infinity;
    for (final t in candidates) {
      var danger = 5.0;
      if (threatDiscards.contains(t)) {
        danger -= 4.0; // Seen in threat's discard river (relatively safer)
      } else if (allDiscards.contains(t)) {
        danger -= 2.2;
      }
      if (TileSet.isDragon(t) && threatDragons >= 2) {
        danger += 10.0; // Avoid Big 3 Dragons bao
      }
      if (TileSet.isNumber(t) &&
          threatSuits.length == 1 &&
          threatSuits.contains(TileSet.suitOf(t))) {
        danger += 3.5; // Threat's likely flush suit
      }
      if (TileSet.isTerminalOrHonor(t)) {
        danger -= 0.8;
      }
      // Tie-break slightly toward lower hand connectivity so advice is practical.
      danger += tileConnectivityScore(
            t,
            hand,
            seatWind: seatWind,
            roundWind: roundWind,
          ) *
          0.12;
      if (danger < bestDanger) {
        bestDanger = danger;
        best = t;
      }
    }
    return best;
  }

  static String _computeGrade({
    required bool humanWon,
    required bool isDraw,
    required int mistakeCount,
    required bool dealtIn,
    required bool triggeredBao,
    required bool missedWin,
    required int winFaan,
  }) {
    if (humanWon) {
      if (mistakeCount == 0) return 'S';
      if (mistakeCount == 1) return 'A';
      return 'B';
    }
    if (triggeredBao || missedWin) return 'C';
    if (dealtIn) {
      return (mistakeCount >= 2 || winFaan >= 6) ? 'C' : 'B';
    }
    if (isDraw) {
      if (mistakeCount == 0) return 'A';
      if (mistakeCount == 1) return 'B';
      return 'C';
    }
    // Opponent won by self-draw or off another AI.
    if (mistakeCount == 0) return 'A';
    if (mistakeCount == 1) return 'B';
    return 'C';
  }

  static ({
    String headlineEn,
    String headlineZh,
    String summaryEn,
    String summaryZh,
  }) _gradeCopy({
    required String grade,
    required bool humanWon,
    required bool isDraw,
    required bool dealtIn,
    required bool triggeredBao,
    required int winFaan,
    required int mistakeCount,
  }) {
    return switch (grade) {
      'S' => (
          headlineEn: 'Masterful Hand!',
          headlineZh: '大師級演出！',
          summaryEn:
              'Clean $winFaan-faan finish with sharp efficiency and zero mistakes.',
          summaryZh: '精準拿下 $winFaan 番，整局牌效與判斷近乎完美。',
        ),
      'A' => humanWon
          ? (
              headlineEn: 'Strong Win, Minor Polish',
              headlineZh: '精彩食糊，微調更完美',
              summaryEn:
                  'You won with $winFaan faan — review one spot below to tighten your play.',
              summaryZh: '成功食出 $winFaan 番，留意下方一個細節可令牌技更上層樓。',
            )
          : (
              headlineEn: isDraw ? 'Disciplined Standoff' : 'Solid Defense',
              headlineZh: isDraw ? '穩健流局' : '防守紮實，毫無破綻',
              summaryEn:
                  'Zero deal-ins and clean tile choices — refine your 3-faan speed next hand.',
              summaryZh: '全場零放銃且打牌穩妥，下局可更早鎖定三番起糊方向。',
            ),
      'B' => (
          headlineEn: dealtIn ? 'Costly Deal-In to Review' : 'Room to Tighten Up',
          headlineZh: dealtIn ? '留意防守，避免關鍵放銃' : '穩中求進，留意細節',
          summaryEn:
              'Found $mistakeCount key improvement spot${mistakeCount == 1 ? '' : 's'} below to sharpen your next hand.',
          summaryZh: '本局發現 $mistakeCount 個關鍵改進位，參考下方實例即可立即進步。',
        ),
      _ => (
          headlineEn: triggeredBao
              ? 'High-Risk Bao Moment'
              : 'Key Lessons From This Hand',
          headlineZh: triggeredBao ? '警戒包牌風險' : '重點覆盤，快速修正',
          summaryEn:
              'Review these concrete decision moments — fixing them boosts win rate fast.',
          summaryZh: '細看以下幾個關鍵抉擇，避開常見失誤即可大幅提升勝率。',
        ),
    };
  }
}
