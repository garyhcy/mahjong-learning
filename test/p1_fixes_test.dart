import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludi/game/meld.dart';
import 'package:ludi/game/table_controller.dart';
import 'package:ludi/game/table_engine.dart';
import 'package:ludi/game/tile_set.dart';
import 'package:ludi/i18n/content_strings.dart';
import 'package:ludi/models/mahjong_data.dart';
import 'package:ludi/providers/game_state.dart';
import 'package:ludi/screens/more_screen.dart';
import 'package:ludi/screens/table_screen.dart';
import 'package:ludi/services/app_i18n.dart';
import 'package:ludi/widgets/mascot_widget.dart';

int _countAllTiles(TableEngine engine) {
  var total = engine.wall.length;
  for (final p in engine.players) {
    total += p.hand.length + p.flowers.length + p.discards.length;
    for (final m in p.melds) {
      total += m.tiles.length;
    }
  }
  return total;
}

List<String> _allNonFlowerTiles() => [
      for (final tile in TileSet.allTileCodes) ...List.filled(4, tile),
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('P1-1: Final wall tile completing 7/8 flowers wins instead of draw', () {
    test('drawing 7th flower as the very last wall tile triggers 小花糊 (3 faan)', () {
      final engine = TableEngine(seed: 101)..start();
      // Construct a valid 144-tile state where East (0) has 6 flowers,
      // 13 non-flower tiles, and the single remaining wall tile is the 7th flower.
      final sixFlowers = TileSet.flowers.take(6).toList();
      final seventhFlower = TileSet.flowers[6];
      final eighthFlower = TileSet.flowers[7];

      // Put all non-flower tiles into hands/discards so total tiles == 144.
      final nonFlowers = _allNonFlowerTiles();
      for (final p in engine.players) {
        p.hand.clear();
        p.melds.clear();
        p.flowers.clear();
        p.discards.clear();
      }
      engine.players[0].flowers.addAll(sixFlowers);
      engine.players[1].flowers.add(eighthFlower);
      var idx = 0;
      for (final p in engine.players) {
        p.hand.addAll(nonFlowers.sublist(idx, idx + 13));
        idx += 13;
      }
      engine.players[3].discards.addAll(nonFlowers.sublist(idx));
      engine.wall
        ..clear()
        ..add(seventhFlower);
      engine.currentPlayer = 0;
      engine.phase = TablePhase.playing;
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);

      expect(_countAllTiles(engine), 144);

      engine.drawForCurrent();

      expect(engine.phase, TablePhase.finished);
      expect(engine.isDraw, isFalse);
      expect(engine.winnerIndex, 0);
      expect(engine.selfDraw, isTrue);
      expect(engine.winScore, isNotNull);
      expect(engine.winScore!.faan, 3);
      expect(
        engine.winScore!.patterns.any((p) => p.id == 'smallFlowers'),
        isTrue,
      );
      expect(_countAllTiles(engine), 144);
    });

    test('drawing 8th flower as the very last wall tile triggers 大花糊 (10 faan)', () {
      final engine = TableEngine(seed: 102)..start();
      final sevenFlowers = TileSet.flowers.take(7).toList();
      final eighthFlower = TileSet.flowers[7];

      final nonFlowers = _allNonFlowerTiles();
      for (final p in engine.players) {
        p.hand.clear();
        p.melds.clear();
        p.flowers.clear();
        p.discards.clear();
      }
      engine.players[0].flowers.addAll(sevenFlowers);
      var idx = 0;
      for (final p in engine.players) {
        p.hand.addAll(nonFlowers.sublist(idx, idx + 13));
        idx += 13;
      }
      engine.players[3].discards.addAll(nonFlowers.sublist(idx));
      engine.wall
        ..clear()
        ..add(eighthFlower);
      engine.currentPlayer = 0;
      engine.phase = TablePhase.playing;
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);

      expect(_countAllTiles(engine), 144);

      engine.drawForCurrent();

      expect(engine.phase, TablePhase.finished);
      expect(engine.isDraw, isFalse);
      expect(engine.winnerIndex, 0);
      expect(engine.winScore, isNotNull);
      expect(engine.winScore!.faan, 10);
      expect(
        engine.winScore!.patterns.any((p) => p.id == 'bigFlowers'),
        isTrue,
      );
      expect(_countAllTiles(engine), 144);
    });

    test('drawing 6th flower on the very last wall tile still ends in a draw', () {
      final engine = TableEngine(seed: 103)..start();
      final fiveFlowers = TileSet.flowers.take(5).toList();
      final sixthFlower = TileSet.flowers[5];
      final otherFlowers = TileSet.flowers.skip(6).toList();

      final nonFlowers = _allNonFlowerTiles();
      for (final p in engine.players) {
        p.hand.clear();
        p.melds.clear();
        p.flowers.clear();
        p.discards.clear();
      }
      engine.players[0].flowers.addAll(fiveFlowers);
      engine.players[1].flowers.addAll(otherFlowers);
      var idx = 0;
      for (final p in engine.players) {
        p.hand.addAll(nonFlowers.sublist(idx, idx + 13));
        idx += 13;
      }
      engine.players[3].discards.addAll(nonFlowers.sublist(idx));
      engine.wall
        ..clear()
        ..add(sixthFlower);
      engine.currentPlayer = 0;
      engine.phase = TablePhase.playing;
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);

      engine.drawForCurrent();

      expect(engine.phase, TablePhase.finished);
      expect(engine.isDraw, isTrue);
      expect(engine.winnerIndex, isNull);
      expect(_countAllTiles(engine), 144);
    });
  });

  group('P1-3: Holding 3 copies of a discard offers both Kong and Pong', () {
    test('human with 3x m5 is offered both Kong and Pong and can choose Pong', () {
      final controller = TableController(
        seed: 201,
        aiDelay: const Duration(milliseconds: 1),
      )..startNewHand();
      addTearDown(controller.dispose);
      final e = controller.engine;
      e.setTurnFlagsForTesting(isFirstEastTurn: false);

      e.setHandForTesting(0, [
        'm5', 'm5', 'm5',
        'p1', 'p3', 'p7', 'p9',
        's1', 's3', 's7', 's9',
        'east', 'west',
      ]);
      e.setHandForTesting(1, [
        'm1', 'm2', 'm4', 'm7', 'm8', 'm9',
        'p2', 'p4', 'p6', 's2', 's4', 's6', 'north',
      ]);
      e.setHandForTesting(2, [
        'm5', 'm1', 'm3', 'm7', 'm9',
        'p1', 'p4', 'p7', 's1', 's4', 's7', 'south', 'south', 'white',
      ]);
      e.setHandForTesting(3, [
        'm2', 'm4', 'm6', 'm8',
        'p2', 'p5', 'p8', 's2', 's5', 's8', 'red', 'green', 'north',
      ]);
      e.currentPlayer = 2;
      expect(e.discardTile(2, 'm5'), isTrue);

      final humanClaims = controller.humanClaims;
      expect(humanClaims.any((c) => c.meld == MeldKind.kong), isTrue);
      expect(humanClaims.any((c) => c.meld == MeldKind.pong), isTrue);

      final pongOption = humanClaims.firstWhere((c) => c.meld == MeldKind.pong);
      controller.claim(pongOption);

      expect(e.players[0].melds, hasLength(1));
      expect(e.players[0].melds.single.kind, MeldKind.pong);
      // 3 copies in hand - 2 used for Pong = 1 copy remaining in hand.
      expect(e.players[0].hand.where((t) => t == 'm5').length, 1);
      expect(e.currentPlayer, 0);
      expect(e.phase, TablePhase.playing);
    });
  });

  group('P1-4: finishSelfDraw enforces turn and phase guards', () {
    test('rejects self-draw from non-current player and after hand finishes', () {
      final engine = TableEngine(seed: 301)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);

      // Give South (1) a valid 14-tile winning hand, while it is East (0)'s turn.
      engine.players[1].flowers.clear();
      engine.setHandForTesting(1, [
        'm1', 'm1', 'm1',
        'm2', 'm2', 'm2',
        'm3', 'm3', 'm3',
        'm4', 'm4', 'm4',
        'm9', 'm9',
      ]);
      engine.currentPlayer = 0;

      // Non-current player cannot declare self-draw.
      expect(engine.finishSelfDraw(1), isFalse);
      expect(engine.phase, TablePhase.playing);
      expect(engine.winnerIndex, isNull);

      // Once it IS South's turn, self-draw succeeds once...
      engine.currentPlayer = 1;
      expect(engine.finishSelfDraw(1), isTrue);
      expect(engine.phase, TablePhase.finished);
      expect(engine.winnerIndex, 1);

      // ...and a second call after finished is rejected.
      expect(engine.finishSelfDraw(1), isFalse);
    });
  });

  group('P1-5 & P1-6: TableScreen counter-clockwise seats & 320x568 layout', () {
    testWidgets('orders opponent panels NORTH (left), WEST (top), SOUTH (right)',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MaterialApp(home: TableScreen(seed: 1)));
      await tester.pump(const Duration(milliseconds: 50));

      // First occurrence of each wind label is inside _OpponentRow panels.
      final northX = tester.getCenter(find.text('NORTH').first).dx;
      final westX = tester.getCenter(find.text('WEST').first).dx;
      final southX = tester.getCenter(find.text('SOUTH').first).dx;

      expect(northX, lessThan(westX));
      expect(westX, lessThan(southX));

      // Second WEST label sits inside the top _RiverRow of _TableBoard (above center).
      final westRiverY = tester.getCenter(find.text('WEST').last).dy;
      final eastRiverY = tester.getCenter(find.text('EAST').last).dy;
      expect(westRiverY, lessThan(eastRiverY));
      expect(tester.takeException(), isNull);
    });

    testWidgets('fits 320x568 viewport with zero overflow and usable board height',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MaterialApp(home: TableScreen(seed: 4)));
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);

      // Verify the green table felt Container has generous vertical room (>= 120px).
      final boardFinder = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).color == const Color(0xFF2E6B50),
      );
      expect(boardFinder, findsOneWidget);
      final boardSize = tester.getSize(boardFinder);
      expect(boardSize.height, greaterThanOrEqualTo(120));
    });
  });

  group('P1-8: MoreScreen Pro Active card, OAuth guard & preference persistence', () {
    testWidgets('shows Ludi Pro Active when premium and hides Change Password without password auth',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      AppI18n.set(DisplayLang.en);
      final game = GameState();
      await game.loadFromStorage();
      game.setPremium(true);

      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: game,
          child: const MaterialApp(home: MoreScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text(AppI18n.t('settings.proActive')), findsOneWidget);
      expect(find.text(AppI18n.t('settings.upgradePro')), findsNothing);
      expect(find.text(AppI18n.t('settings.changePassword')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('persists notification toggle and mascot expression in SharedPreferences',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'pref_notifications_enabled': true,
        'pref_mascot_expression': MascotExpression.happy.name,
      });
      AppI18n.set(DisplayLang.en);
      final game = GameState();
      await game.loadFromStorage();

      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: game,
          child: const MaterialApp(home: MoreScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Toggle Notifications switch off.
      final notifSwitch = find.byType(Switch).first;
      expect(tester.widget<Switch>(notifSwitch).value, isTrue);
      await tester.tap(notifSwitch);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('pref_notifications_enabled'), isFalse);

      // Open avatar selector via palette icon and choose Wink.
      await tester.tap(find.byIcon(Icons.palette_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text(AppI18n.t('mascot.wink')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        prefs.getString('pref_mascot_expression'),
        MascotExpression.wink.name,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('P1-9: iOS Info.plist App Store compliance', () {
    test('removes unused remote-notification mode and sets ITSAppUsesNonExemptEncryption=false', () {
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist.contains('remote-notification'), isFalse);
      expect(plist.contains('UIBackgroundModes'), isFalse);
      expect(
        RegExp(
          r'<key>ITSAppUsesNonExemptEncryption</key>\s*<false/>',
        ).hasMatch(plist),
        isTrue,
      );
    });
  });

  group('P1-11: Curriculum bilingual copy matches Gary rulings', () {
    test('Lesson 4-4, 4-5, 6-1, 6-2, 6-3 EN & ZH align with rules and answer keys', () {
      final l44 = defaultLessons.firstWhere((l) => l.id == '4-4');
      final l45 = defaultLessons.firstWhere((l) => l.id == '4-5');
      final l61 = defaultLessons.firstWhere((l) => l.id == '6-1');
      final l62 = defaultLessons.firstWhere((l) => l.id == '6-2');
      final l63 = defaultLessons.firstWhere((l) => l.id == '6-3');

      // Concealed Kong preserves 門前清 in both EN & ZH.
      expect(l44.dialogues[1].text, contains('Concealed Kong'));
      expect(contentStringsZh['dialogue.4-4.d1.text'], contains('暗槓不破門前清'));
      expect(l62.dialogues[2].text, contains('門前清'));
      expect(contentStringsZh['dialogue.6-2.d2.text'], contains('暗槓不破門前清'));

      // 一台花 = 2 faan non-stacking in both EN & ZH.
      expect(l45.dialogues[3].text, contains('一台花'));
      expect(l45.dialogues[3].text, contains('2 Faan'));
      expect(l61.dialogues[3].text, contains('2 Faan'));
      expect(contentStringsZh['dialogue.4-5.d0.text'], contains('不額外累加門風花'));
      expect(contentStringsZh['dialogue.6-1.d3.text'], contains('不額外累加門風花'));

      // Robbing the kong = 包自摸 and Chinese answer options match English correctIndex.
      expect(l63.dialogues[3].text, contains('搶槓包自摸'));
      expect(contentStringsZh['dialogue.6-3.d3.text'], contains('搶槓包自摸'));

      // Lesson 4-5 q2 correctIndex == 0 -> ZH option_1 must be 0 番 (non-matching flower).
      expect(l45.questions[2].correctIndex, 0);
      expect(contentStringsZh['quiz.4-5.q2.option_1'], contains('0 番'));

      // Lesson 6-1 q2 correctIndex == 2 -> ZH option_3 must be 2 番.
      expect(l61.questions[2].correctIndex, 2);
      expect(contentStringsZh['quiz.6-1.q2.option_3'], contains('2 番'));

      // Lesson 6-3 q2 correctIndex == 0 -> ZH option_1 must be the kong declarer paying full self-draw.
      expect(l63.questions[2].correctIndex, 0);
      expect(contentStringsZh['quiz.6-3.q2.option_1'], contains('宣告槓的玩家'));
      expect(contentStringsZh['quiz.6-3.q2.option_1'], contains('全額自摸'));
    });
  });
}
