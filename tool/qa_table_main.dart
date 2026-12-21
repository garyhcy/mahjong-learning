import 'package:flutter/material.dart';

import 'package:ludi/game/meld.dart';
import 'package:ludi/game/table_controller.dart';
import 'package:ludi/game/table_engine.dart';
import 'package:ludi/screens/table_screen.dart';

/// Local-only QA entry point; never used by the production app.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final scenario = Uri.base.queryParameters['scenario'] ?? 'selfdraw';
  final controller = switch (scenario) {
    'kong' => _kongScenario(),
    'concealedkong' => _concealedKongScenario(),
    'robkong' => _robKongScenario(),
    'draw' => _drawScenario(),
    _ => _selfDrawScenario(),
  };

  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: TableScreen(controller: controller),
    ),
  );
}

TableController _selfDrawScenario() {
  final controller = TableController(seed: 7)..startNewHand();
  controller.engine.setTurnFlagsForTesting(isFirstEastTurn: false);
  controller.engine.setHandForTesting(0, [
    'm1',
    'm2',
    'm3',
    'm4',
    'm5',
    'm6',
    'p2',
    'p3',
    'p4',
    's7',
    's8',
    's9',
    'east',
    'east',
  ]);
  return controller;
}

TableController _kongScenario() {
  final controller = TableController(seed: 8)..startNewHand();
  controller.engine.setHandForTesting(0, [
    'm1',
    'm1',
    'm1',
    'p2',
    'p3',
    'p4',
    's2',
    's3',
    's4',
    'east',
    'east',
  ]);
  controller.engine.setHandForTesting(1, ['m1']);
  controller.engine.currentPlayer = 1;
  controller.engine.discardTile(1, 'm1');
  return controller;
}

TableController _concealedKongScenario() {
  final controller = TableController(seed: 12)..startNewHand();
  controller.engine.setTurnFlagsForTesting(isFirstEastTurn: false);
  controller.engine.setHandForTesting(0, [
    'm5',
    'm5',
    'm5',
    'm5',
    'p2',
    'p3',
    'p4',
    's2',
    's3',
    's4',
    'm7',
    'm8',
    'east',
    'east',
  ]);
  return controller;
}

TableController _robKongScenario() {
  final controller = TableController(seed: 14)..startNewHand();
  controller.engine.setTurnFlagsForTesting(isFirstEastTurn: false);
  controller.engine.players[0].flowers.clear();
  controller.engine.setHandForTesting(0, [
    'm1',
    'm2',
    'm3',
    'm4',
    'm5',
    'm6',
    'p2',
    'p3',
    'p4',
    's7',
    's8',
    'east',
    'east',
  ]);
  controller.engine.players[1].melds.add(
    const Meld(
      kind: MeldKind.pong,
      tiles: ['s9', 's9', 's9'],
      fromPlayer: 2,
    ),
  );
  controller.engine.setHandForTesting(1, [
    's9',
    'p1',
    'p2',
    'p3',
    'p4',
    'p5',
    'p6',
    'm1',
    'm2',
    'm3',
    'north',
  ]);
  controller.engine.currentPlayer = 1;
  controller.engine.declareSelfKong(
    const SelfKongOption(player: 1, kind: SelfKongKind.added, tile: 's9'),
  );
  return controller;
}

TableController _drawScenario() {
  final controller = TableController(seed: 9)..startNewHand();
  controller.engine
    ..phase = TablePhase.finished
    ..isDraw = true
    ..winnerIndex = null;
  return controller;
}
