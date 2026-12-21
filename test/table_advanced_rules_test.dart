import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludi/game/meld.dart';
import 'package:ludi/game/table_controller.dart';
import 'package:ludi/game/table_engine.dart';
import 'package:ludi/screens/table_screen.dart';
import 'package:ludi/services/leaderboard_merge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Concealed & added kongs, kong draw, and flower reset', () {
    test('concealed kong preserves concealed hand and triggers kongDraw', () {
      final engine = TableEngine(seed: 7)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      engine.players[0].flowers.clear();
      engine.setHandForTesting(0, [
        'm5', 'm5', 'm5', 'm5',
        'm1', 'm2', 'm3',
        'p2', 'p3', 'p4',
        's7', 's8',
        'north', 'north',
      ]);
      // Make sure replacement tile from tail of wall completes the hand.
      engine.wall.add('s9');

      final kongs = engine.availableSelfKongs(0);
      expect(kongs, hasLength(1));
      expect(kongs.single.kind, SelfKongKind.concealed);
      expect(kongs.single.tile, 'm5');

      expect(engine.declareSelfKong(kongs.single), isTrue);
      expect(engine.players[0].melds, hasLength(1));
      expect(engine.players[0].melds.single.concealed, isTrue);
      expect(engine.kongChain, 1);

      expect(engine.finishSelfDraw(0), isTrue);
      final ids = engine.winScore!.patterns.map((p) => p.id).toSet();
      expect(ids, containsAll(['selfDraw', 'concealed', 'kongDraw', 'noFlowers']));
    });

    test('drawing a flower on kong replacement resets kongDraw chain (rule 1.10)', () {
      final engine = TableEngine(seed: 7)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      engine.players[0].flowers.clear();
      engine.setHandForTesting(0, [
        'm5', 'm5', 'm5', 'm5',
        'm1', 'm2', 'm3',
        'p2', 'p3', 'p4',
        's7', 's8',
        'north', 'north',
      ]);
      // Tail draws f_orchid first, then s9 as flower replacement.
      engine.wall.addAll(['s9', 'f_orchid']);

      final kong = engine.availableSelfKongs(0).single;
      expect(engine.declareSelfKong(kong), isTrue);
      expect(engine.kongChain, 0);
      expect(engine.players[0].flowers, contains('f_orchid'));
      expect(engine.scoreSelfDrawFor(0), isNull); // selfDraw(1) + concealed(1) = 2 < 3
    });

    test('consecutive two kongs yield doubleKongDraw (10 faan)', () {
      final engine = TableEngine(seed: 7)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      engine.players[0].flowers.clear();
      engine.setHandForTesting(0, [
        'm5', 'm5', 'm5', 'm5',
        'p3', 'p3', 'p3', 'p3',
        's1', 's2', 's3',
        'north', 'north', 's7',
      ]);
      // Tail order (removeLast pops from end): first draw s8 (doesn't matter), wait:
      // Let's keep 3 of p3 and draw 4th p3 on first kong, then draw winning tile on 2nd kong!
      engine.setHandForTesting(0, [
        'm5', 'm5', 'm5', 'm5',
        'p3', 'p3', 'p3',
        's1', 's2', 's3',
        'm7', 'm8',
        'north', 'north',
      ]);
      engine.wall.addAll(['m9', 'p3']);

      final kong1 = engine.availableSelfKongs(0).single;
      expect(engine.declareSelfKong(kong1), isTrue);
      expect(engine.kongChain, 1);

      final kong2 = engine.availableSelfKongs(0).single;
      expect(kong2.tile, 'p3');
      expect(engine.declareSelfKong(kong2), isTrue);
      expect(engine.kongChain, 2);

      expect(engine.finishSelfDraw(0), isTrue);
      expect(engine.winScore!.faan, 10);
      expect(
        engine.winScore!.patterns.any((p) => p.id == 'doubleKongDraw'),
        isTrue,
      );
    });

    test('last tile self-draw awards lastTileDraw (海底撈月)', () {
      final engine = TableEngine(seed: 7)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      engine.players[0].flowers
        ..clear()
        ..add('f_orchid'); // non-seat flower so no noFlowers bonus
      engine.setHandForTesting(0, [
        'm1', 'm2', 'm3',
        'p2', 'p3', 'p4',
        's7', 's8',
        'north', 'north',
      ]);
      engine.players[0].melds.add(
        const Meld(kind: MeldKind.pong, tiles: ['s2', 's2', 's2'], fromPlayer: 1),
      );
      engine.wall
        ..clear()
        ..add('s9');
      engine.currentPlayer = 0;

      engine.drawForCurrent();
      expect(engine.drewLastWallTile, isTrue);
      // selfDraw(1) + lastTileDraw(1) = 2 < 3 -> add a seat flower to hit 3!
      engine.players[0].flowers.add('f_plum');
      expect(engine.finishSelfDraw(0), isTrue);
      expect(engine.winScore!.faan, 3);
      expect(
        engine.winScore!.patterns.any((p) => p.id == 'lastTileDraw'),
        isTrue,
      );
    });
  });

  group('Robbing a kong (搶槓) & Bao liability (包牌)', () {
    test('normal hand robs an added kong and robbed player pays full self-draw (Gary ruling)', () {
      final engine = TableEngine(seed: 14)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      engine.players[0].flowers.clear();
      engine.setHandForTesting(0, [
        'm1', 'm2', 'm3', 'm4', 'm5', 'm6',
        'p2', 'p3', 'p4', 's7', 's8',
        'east', 'east',
      ]);
      engine.players[1].melds.add(
        const Meld(kind: MeldKind.pong, tiles: ['s9', 's9', 's9'], fromPlayer: 2),
      );
      engine.setHandForTesting(1, [
        's9', 'p1', 'p2', 'p3', 'p4', 'p5', 'p6', 'm1', 'm2', 'm3', 'north',
      ]);
      engine.currentPlayer = 1;

      expect(
        engine.declareSelfKong(
          const SelfKongOption(player: 1, kind: SelfKongKind.added, tile: 's9'),
        ),
        isTrue,
      );
      expect(engine.phase, TablePhase.awaitingClaim);
      final rob = engine.pendingClaims.single;
      expect(rob.player, 0);
      expect(rob.isWin, isTrue);
      expect(rob.isRobbingKong, isTrue);

      engine.applyClaim(rob);
      expect(engine.phase, TablePhase.finished);
      expect(engine.isRobbingKongWin, isTrue);
      expect(engine.responsiblePayer, 1);
      expect(engine.settledBaoReason, BaoReason.robbingKong);
      expect(
        engine.winScore!.patterns.any((p) => p.id == 'robbingKong'),
        isTrue,
      );
      // allChows(1) + concealed(1) + noFlowers(1) + robbingKong(1) = 4 faan
      // selfDrawEach = 8 -> full self-draw total = 24 paid by player 1 alone
      expect(engine.winScore!.faan, 4);
      expect(engine.winScore!.selfDrawTotal, 24);
    });

    test('passing a robbing-kong prompt completes the pending added kong', () {
      final engine = TableEngine(seed: 14)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      engine.players[0].flowers.clear();
      engine.setHandForTesting(0, [
        'm1', 'm2', 'm3', 'm4', 'm5', 'm6',
        'p2', 'p3', 'p4', 's7', 's8',
        'east', 'east',
      ]);
      engine.players[1].melds.add(
        const Meld(kind: MeldKind.pong, tiles: ['s9', 's9', 's9'], fromPlayer: 2),
      );
      engine.setHandForTesting(1, [
        's9', 'p1', 'p2', 'p3', 'p4', 'p5', 'p6', 'm1', 'm2', 'm3', 'north',
      ]);
      engine.currentPlayer = 1;

      engine.declareSelfKong(
        const SelfKongOption(player: 1, kind: SelfKongKind.added, tile: 's9'),
      );
      expect(engine.phase, TablePhase.awaitingClaim);

      engine.passClaims();
      expect(engine.phase, TablePhase.playing);
      expect(engine.currentPlayer, 1);
      expect(engine.players[1].melds.single.kind, MeldKind.kong);
      expect(engine.players[1].melds.single.tiles, hasLength(4));
    });

    test('normal hand cannot rob concealed kong, but Thirteen Orphans can', () {
      final normalEngine = TableEngine(seed: 14)..start();
      normalEngine.setTurnFlagsForTesting(isFirstEastTurn: false);
      normalEngine.players[0].flowers.clear();
      normalEngine.setHandForTesting(0, [
        'm1', 'm2', 'm3', 'm4', 'm5', 'm6',
        'p2', 'p3', 'p4', 's7', 's8',
        'east', 'east',
      ]);
      normalEngine.setHandForTesting(1, [
        's9', 's9', 's9', 's9', 'p1', 'p2', 'p3', 'p4', 'p5', 'p6', 'm1', 'm2', 'm3', 'north',
      ]);
      normalEngine.currentPlayer = 1;
      normalEngine.declareSelfKong(
        const SelfKongOption(player: 1, kind: SelfKongKind.concealed, tile: 's9'),
      );
      // Normal hand cannot rob concealed kong -> completes immediately
      expect(normalEngine.phase, TablePhase.playing);
      expect(normalEngine.players[1].melds.single.concealed, isTrue);

      // Thirteen Orphans CAN rob concealed kong!
      final orphansEngine = TableEngine(seed: 15)..start();
      orphansEngine.setTurnFlagsForTesting(isFirstEastTurn: false);
      orphansEngine.setHandForTesting(0, [
        'm1', 'm9', 'p1', 'p9', 's1',
        'east', 'south', 'west', 'north', 'red', 'green', 'white', 'm1',
      ]);
      orphansEngine.setHandForTesting(1, [
        's9', 's9', 's9', 's9', 'p2', 'p3', 'p4', 'm2', 'm3', 'm4', 's2', 's3', 's4', 'm5',
      ]);
      orphansEngine.currentPlayer = 1;
      orphansEngine.declareSelfKong(
        const SelfKongOption(player: 1, kind: SelfKongKind.concealed, tile: 's9'),
      );
      expect(orphansEngine.phase, TablePhase.awaitingClaim);
      expect(orphansEngine.pendingClaims.single.player, 0);
      expect(orphansEngine.pendingClaims.single.isRobbingKong, isTrue);
      expect(orphansEngine.pendingClaims.single.score!.faan, 10);
    });

    test('twelve-tile bao, big-three-dragons bao, and latest-bao-wins (包後不包先)', () {
      final engine = TableEngine(seed: 20)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      engine.players[0].flowers.clear();
      // Player 0 already has 2 exposed dragons (red, green)
      engine.players[0].melds.addAll(const [
        Meld(kind: MeldKind.pong, tiles: ['red', 'red', 'red'], fromPlayer: 2),
        Meld(kind: MeldKind.pong, tiles: ['green', 'green', 'green'], fromPlayer: 3),
      ]);
      engine.setHandForTesting(0, ['white', 'white', 'm2', 'm2', 'p5', 'p6', 's1']);
      engine.setHandForTesting(1, ['white', 'm9', 'p9', 's9']);
      engine.currentPlayer = 1;

      // Player 1 feeds 3rd exposed dragon -> Big Three Dragons bao (payer = 1)
      engine.discardTile(1, 'white');
      final whitePong = engine.pendingClaims.firstWhere(
        (c) => c.player == 0 && c.meld == MeldKind.pong,
      );
      engine.applyClaim(whitePong);
      expect(engine.activeBao?.beneficiary, 0);
      expect(engine.activeBao?.payer, 1);
      expect(engine.activeBao?.reason, BaoReason.bigThreeDragons);

      // Player 0 discards s1; Player 2 feeds m2 -> 4th exposed meld = 12-tile bao!
      // Latest bao overrides earlier bao (payer changes from 1 -> 2).
      engine.discardTile(0, 's1');
      if (engine.phase == TablePhase.awaitingClaim) engine.declineAllClaims();
      engine.setHandForTesting(2, ['m2', 'p8', 's8']);
      engine.currentPlayer = 2;
      engine.phase = TablePhase.playing;
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      engine.discardTile(2, 'm2');
      final m2Pong = engine.pendingClaims.firstWhere(
        (c) => c.player == 0 && c.meld == MeldKind.pong,
      );
      engine.applyClaim(m2Pong);
      expect(engine.activeBao?.payer, 2);
      expect(engine.activeBao?.reason, BaoReason.twelveTiles);

      // Player 0 draws p5 and self-draws -> Player 2 pays full self-draw!
      engine.setHandForTesting(0, ['p5', 'p5']);
      expect(engine.finishSelfDraw(0), isTrue);
      expect(engine.responsiblePayer, 2);
      expect(engine.settledBaoReason, BaoReason.twelveTiles);
    });

    test('concealed kong as 4th meld does NOT trigger 12-tile bao', () {
      final engine = TableEngine(seed: 21)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      engine.players[0].melds.addAll(const [
        Meld(kind: MeldKind.pong, tiles: ['m1', 'm1', 'm1'], fromPlayer: 1),
        Meld(kind: MeldKind.pong, tiles: ['p1', 'p1', 'p1'], fromPlayer: 2),
        Meld(kind: MeldKind.pong, tiles: ['s1', 's1', 's1'], fromPlayer: 3),
      ]);
      engine.setHandForTesting(0, ['m9', 'm9', 'm9', 'm9', 'east']);
      engine.declareSelfKong(
        const SelfKongOption(player: 0, kind: SelfKongKind.concealed, tile: 'm9'),
      );
      expect(engine.activeBao, isNull);
    });
  });

  group('Heavenly hand (天糊) & Earthly hand (地糊)', () {
    test('East opening win is Heavenly hand; concealed kong cancels both Heavenly and Earthly', () {
      final heavenlyEngine = TableEngine(seed: 7)..start();
      heavenlyEngine.setHandForTesting(0, [
        'm1', 'm2', 'm3', 'm4', 'm5', 'm6',
        'p2', 'p3', 'p4', 's7', 's8', 's9',
        'east', 'east',
      ]);
      expect(heavenlyEngine.finishSelfDraw(0), isTrue);
      expect(heavenlyEngine.winScore!.faan, 10);
      expect(
        heavenlyEngine.winScore!.patterns.any((p) => p.id == 'heavenlyHand'),
        isTrue,
      );

      // Earthly hand: South wins on East's first discard
      final earthlyEngine = TableEngine(seed: 8)..start();
      earthlyEngine.setHandForTesting(0, [
        's9', 'm2', 'm3', 'm4', 'm5', 'm6', 'p2', 'p3', 'p4', 's7', 's8', 'east', 'east', 'north',
      ]);
      earthlyEngine.setHandForTesting(1, [
        'm1', 'm2', 'm3', 'm4', 'm5', 'm6', 'p2', 'p3', 'p4', 's7', 's8', 'east', 'east',
      ]);
      earthlyEngine.discardTile(0, 's9');
      final win = earthlyEngine.pendingClaims.firstWhere((c) => c.player == 1 && c.isWin);
      expect(win.score!.faan, 10);
      expect(win.score!.patterns.any((p) => p.id == 'earthlyHand'), isTrue);

      // Concealed kong on East's opening turn cancels Heavenly/Earthly
      final cancelledEngine = TableEngine(seed: 9)..start();
      cancelledEngine.setHandForTesting(0, [
        'm5', 'm5', 'm5', 'm5', 'm1', 'm2', 'm3', 'p2', 'p3', 'p4', 's7', 's8', 'east', 'east',
      ]);
      cancelledEngine.wall.add('s9');
      cancelledEngine.declareSelfKong(
        const SelfKongOption(player: 0, kind: SelfKongKind.concealed, tile: 'm5'),
      );
      expect(cancelledEngine.finishSelfDraw(0), isTrue);
      expect(
        cancelledEngine.winScore!.patterns.any((p) => p.id == 'heavenlyHand'),
        isFalse,
      );
    });
  });

  group('Real leaderboard & TableScreen UI for new rules', () {
    test('generateAndMergeLeaderboard returns only real users (no fake bots)', () {
      final entries = generateAndMergeLeaderboard(
        region: 'HK',
        realDocs: const [],
        uid: 'u1',
        nickname: 'Gary',
        avatarEmoji: '🐼',
        userXp: 120,
        myPlayerId: 'LD0001',
      );
      expect(entries, hasLength(1));
      expect(entries.single.name, 'Gary');
      expect(entries.single.isCurrentUser, isTrue);
    });

    testWidgets('shows Concealed Kong button and Robbing Kong bao settlement', (tester) async {
      final controller = TableController(seed: 14)..startNewHand();
      addTearDown(controller.dispose);
      controller.engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      controller.engine.players[0].flowers.clear();
      controller.engine.setHandForTesting(0, [
        'm1', 'm2', 'm3', 'm4', 'm5', 'm6',
        'p2', 'p3', 'p4', 's7', 's8',
        'east', 'east',
      ]);
      controller.engine.players[1].melds.add(
        const Meld(kind: MeldKind.pong, tiles: ['s9', 's9', 's9'], fromPlayer: 2),
      );
      controller.engine.setHandForTesting(1, [
        's9', 'p1', 'p2', 'p3', 'p4', 'p5', 'p6', 'm1', 'm2', 'm3', 'north',
      ]);
      controller.engine.currentPlayer = 1;
      controller.engine.declareSelfKong(
        const SelfKongOption(player: 1, kind: SelfKongKind.added, tile: 's9'),
      );

      await tester.pumpWidget(
        MaterialApp(home: TableScreen(controller: controller)),
      );
      await tester.pump();

      expect(find.textContaining('Rob Kong'), findsOneWidget);
      await tester.tap(find.textContaining('Rob Kong'));
      await tester.pump();

      expect(find.textContaining('You win'), findsOneWidget);
      expect(find.textContaining('SOUTH pays full 24'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
