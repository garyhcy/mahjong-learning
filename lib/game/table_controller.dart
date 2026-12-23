import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/analytics_service.dart';
import 'hand_coach.dart';
import 'table_ai.dart';
import 'table_engine.dart';

class TableController extends ChangeNotifier {
  TableController({
    int? seed,
    this.aiDelay = const Duration(milliseconds: 550),
  }) : _baseSeed = seed;

  final int? _baseSeed;
  final Duration aiDelay;
  final TableAI _ai = const TableAI();
  late TableEngine engine;
  Timer? _aiTimer;
  String? selectedTile;
  HandCoachReport? _coachReport;
  bool _disposed = false;

  int get humanSeat => 0;
  bool get isHumanTurn =>
      engine.phase == TablePhase.playing && engine.currentPlayer == humanSeat;
  bool get canDiscard => isHumanTurn && engine.canCurrentDiscard;
  bool get canDeclareWin =>
      canDiscard && engine.scoreSelfDrawFor(humanSeat) != null;
  List<SelfKongOption> get humanSelfKongs =>
      canDiscard ? engine.availableSelfKongs(humanSeat) : const [];
  bool get hasHumanSelfKong => humanSelfKongs.isNotEmpty;
  ClaimOption? get _bestAiClaim {
    if (engine.phase != TablePhase.awaitingClaim) return null;
    final aiOptions = engine.pendingClaims
        .where((c) => !engine.players[c.player].isHuman)
        .toList();
    return _ai.chooseClaim(aiOptions);
  }

  List<ClaimOption> get humanClaims => engine.eligibleClaimsFor(
        humanSeat,
        competingClaim: _bestAiClaim,
      );
  bool get hasHumanClaim => humanClaims.isNotEmpty;
  String get lastMessage => engine.log.isEmpty ? '' : engine.log.last;
  bool get finished => engine.phase == TablePhase.finished;

  /// Deterministic post-hand coaching report computed automatically once the
  /// hand reaches [TablePhase.finished].
  HandCoachReport? get coachReport {
    if (engine.phase != TablePhase.finished) return null;
    return _coachReport ??= HandCoach.analyze(
      engine,
      engine.humanDecisionHistory,
    );
  }

  void startNewHand() {
    _aiTimer?.cancel();
    selectedTile = null;
    _coachReport = null;
    final seed = _baseSeed ?? (DateTime.now().millisecondsSinceEpoch & 0x7fffffff);
    engine = TableEngine(seed: seed)..start();
    AnalyticsService.instance.log('table_start', {'seed': seed});
    _afterTransition();
  }

  void selectTile(String tile) {
    if (!canDiscard) return;
    selectedTile = selectedTile == tile ? null : tile;
    notifyListeners();
  }

  void discardSelected() {
    final tile = selectedTile;
    if (tile == null || !canDiscard) return;
    selectedTile = null;
    engine.discardTile(humanSeat, tile);
    _afterTransition();
  }

  void declareSelfDraw() {
    if (!canDeclareWin) return;
    engine.finishSelfDraw(humanSeat);
    _syncCoachReport();
    AnalyticsService.instance.log('table_win', {
      'method': 'self_draw',
      'faan': engine.winScore?.faan ?? 0,
    });
    _notify();
  }

  void declareSelfKong(SelfKongOption option) {
    if (!canDiscard) return;
    selectedTile = null;
    if (!engine.declareSelfKong(option)) return;
    _afterTransition();
  }

  void claim(ClaimOption option) {
    if (engine.phase != TablePhase.awaitingClaim) return;
    if (!humanClaims.contains(option)) return;
    engine.applyClaim(option);
    selectedTile = null;
    if (engine.phase == TablePhase.finished && engine.winnerIndex == humanSeat) {
      AnalyticsService.instance.log('table_win', {
        'method': option.isRobbingKong ? 'robbing_kong' : 'discard',
        'faan': engine.winScore?.faan ?? 0,
      });
    }
    _afterTransition();
  }

  void passClaim() {
    if (engine.phase != TablePhase.awaitingClaim) return;
    final offered = humanClaims;
    if (offered.isNotEmpty) {
      engine.recordHumanClaimPass(offered);
    }
    _resolveAiClaim();
  }

  void _syncCoachReport() {
    if (engine.phase == TablePhase.finished) {
      _coachReport ??= HandCoach.analyze(engine, engine.humanDecisionHistory);
    }
  }

  void _afterTransition() {
    if (_disposed) return;
    if (engine.phase == TablePhase.finished) {
      _syncCoachReport();
      _notify();
      return;
    }
    if (engine.phase == TablePhase.awaitingClaim) {
      if (hasHumanClaim) {
        _notify();
      } else {
        _resolveAiClaim();
      }
      return;
    }
    if (engine.currentPlayer == humanSeat) {
      _notify();
      return;
    }
    _scheduleAi();
    _notify();
  }

  void _resolveAiClaim() {
    final choice = _bestAiClaim;
    if (choice == null) {
      engine.declineAllClaims();
    } else {
      engine.applyClaim(choice);
      if (engine.phase == TablePhase.finished) {
        AnalyticsService.instance.log('table_lose', {
          'faan': engine.winScore?.faan ?? 0,
        });
      }
    }
    _afterTransition();
  }

  void _scheduleAi() {
    _aiTimer?.cancel();
    _aiTimer = Timer(aiDelay, _runAiTurn);
  }

  void _runAiTurn() {
    if (_disposed) return;
    if (engine.phase == TablePhase.awaitingClaim) {
      _resolveAiClaim();
      return;
    }
    if (engine.phase != TablePhase.playing || engine.currentPlayer == humanSeat) {
      _notify();
      return;
    }
    if (!engine.canCurrentDiscard) {
      engine.drawForCurrent();
      if (engine.phase == TablePhase.finished) {
        _syncCoachReport();
        _notify();
        return;
      }
    }
    if (engine.canCurrentDiscard) {
      final player = engine.currentPlayer;
      if (engine.scoreSelfDrawFor(player) != null) {
        engine.finishSelfDraw(player);
        _syncCoachReport();
        AnalyticsService.instance.log('table_lose', {
          'faan': engine.winScore?.faan ?? 0,
        });
        _notify();
        return;
      }
      final selfKong = _ai.chooseSelfKong(engine.availableSelfKongs(player));
      if (selfKong != null) {
        engine.declareSelfKong(selfKong);
        _afterTransition();
        return;
      }
      final tile = _ai.chooseDiscard(engine.current.hand);
      if (tile.isEmpty) {
        _notify();
        return;
      }
      engine.discardTile(player, tile);
      _afterTransition();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _aiTimer?.cancel();
    super.dispose();
  }
}
