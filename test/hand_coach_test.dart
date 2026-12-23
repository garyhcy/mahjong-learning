import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludi/game/hand_coach.dart';
import 'package:ludi/game/meld.dart';
import 'package:ludi/game/table_controller.dart';
import 'package:ludi/game/table_engine.dart';
import 'package:ludi/game/tile_set.dart';
import 'package:ludi/screens/table_screen.dart';
import 'package:ludi/services/app_i18n.dart';
import 'package:ludi/widgets/mahjong_tile.dart';
import 'package:ludi/widgets/table_coach_card.dart';

final _leakedCodePattern = RegExp(
  r'\b([msp][1-9]|east|south|west|north|red|green|white|f_plum|f_orchid|f_chrys|f_bamboo|f_spring|f_summer|f_autumn|f_winter)\b',
);

void _expectNoLeakedCodes(HandCoachReport report) {
  final allTexts = <String>[
    report.headlineEn,
    report.headlineZh,
    report.summaryEn,
    report.summaryZh,
    for (final tip in report.tips) ...[
      tip.titleEn,
      tip.titleZh,
      tip.bodyEn,
      tip.bodyZh,
    ],
  ];
  for (final text in allTexts) {
    // Exclude standard English words like East/South/West/North when capitalized
    // (seat names / compass directions) — only flag lowercase raw tile codes.
    final match = _leakedCodePattern.firstMatch(text);
    expect(
      match,
      isNull,
      reason: 'Raw internal tile code "${match?.group(0)}" leaked in: "$text"',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    AppI18n.set(DisplayLang.en);
  });

  group('HandCoach — Deal-In & Bao Coaching', () {
    test('detects deal-in into opponent flush and suggests safer tile', () {
      final engine = TableEngine(seed: 13)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      // South (1) has 2 exposed Characters melds (signalling Characters flush).
      engine.players[1].flowers.clear();
      engine.players[1].melds.addAll(const [
        Meld(kind: MeldKind.pong, tiles: ['m1', 'm1', 'm1'], fromPlayer: 2),
        Meld(kind: MeldKind.pong, tiles: ['m9', 'm9', 'm9'], fromPlayer: 3),
      ]);
      engine.players[1].discards.add('north');
      engine.setHandForTesting(1, [
        'm2', 'm3', 'm4', 'm5', 'm6', 'east', 'east',
      ]);
      engine.setHandForTesting(0, [
        'm7', 'north', 'p1', 'p2', 'p3', 's1', 's2', 's3',
        'p7', 'p8', 'p9', 's7', 's8', 's9',
      ]);

      expect(engine.discardTile(0, 'm7'), isTrue);
      final winClaim = engine.pendingClaims.firstWhere(
        (c) => c.player == 1 && c.isWin,
      );
      engine.applyClaim(winClaim);

      expect(engine.phase, TablePhase.finished);
      final report = HandCoach.analyze(engine, engine.humanDecisionHistory);
      expect(report.tips.length, inInclusiveRange(2, 4));

      final dealInTip = report.tips.firstWhere(
        (t) => t.severity == CoachSeverity.mistake && t.playedTile == 'm7',
      );
      expect(dealInTip.titleEn, contains('Deal-In'));
      expect(dealInTip.titleZh, contains('放銃'));
      expect(dealInTip.bodyZh, contains('混一色'));
      expect(dealInTip.suggestedTile, isNotNull);
      expect(dealInTip.suggestedTile, isNot('m7'));
      // North was already discarded by South, so it should be chosen as safest.
      expect(dealInTip.suggestedTile, 'north');
      _expectNoLeakedCodes(report);
    });

    test('detects Big Three Dragons Bao triggered by human discard', () {
      final engine = TableEngine(seed: 20)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      // South (1) already exposed Red & Green Dragon pongs.
      engine.players[1].melds.addAll(const [
        Meld(kind: MeldKind.pong, tiles: ['red', 'red', 'red'], fromPlayer: 2),
        Meld(kind: MeldKind.pong, tiles: ['green', 'green', 'green'], fromPlayer: 3),
      ]);
      engine.setHandForTesting(1, [
        'white', 'white', 'm2', 'm3', 'm4', 'p5', 'p5',
      ]);
      engine.setHandForTesting(0, [
        'white', 'north', 'p1', 'p2', 'p3', 's1', 's2', 's3',
        'm1', 'm2', 'm3', 's7', 's8', 's9',
      ]);

      expect(engine.discardTile(0, 'white'), isTrue);
      final pongWhite = engine.pendingClaims.firstWhere(
        (c) => c.player == 1 && c.meld == MeldKind.pong,
      );
      engine.applyClaim(pongWhite);
      // Finish as draw/loss to run coach report.
      engine.phase = TablePhase.finished;
      engine.isDraw = true;

      final report = HandCoach.analyze(engine, engine.humanDecisionHistory);
      expect(report.grade, 'C');
      final baoTip = report.tips.first;
      expect(baoTip.severity, CoachSeverity.mistake);
      expect(baoTip.playedTile, 'white');
      expect(baoTip.suggestedTile, isNotNull);
      expect(baoTip.suggestedTile, isNot('white'));
      expect(baoTip.titleZh, contains('大三元包'));
      expect(baoTip.titleEn, contains('Big Three Dragons Bao'));
      _expectNoLeakedCodes(report);
    });

    test('detects Robbing Kong Bao liability (搶槓包自摸)', () {
      final engine = TableEngine(seed: 14)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      engine.players[0].melds.add(
        const Meld(kind: MeldKind.pong, tiles: ['s9', 's9', 's9'], fromPlayer: 2),
      );
      engine.setHandForTesting(0, [
        's9', 'north', 'm1', 'm2', 'm3', 'p1', 'p2', 'p3', 'p5', 'p6', 'west',
      ]);
      engine.players[1].flowers.clear();
      engine.setHandForTesting(1, [
        'm1', 'm2', 'm3', 'm4', 'm5', 'm6',
        'p2', 'p3', 'p4', 's7', 's8', 'east', 'east',
      ]);

      expect(
        engine.declareSelfKong(
          const SelfKongOption(player: 0, kind: SelfKongKind.added, tile: 's9'),
        ),
        isTrue,
      );
      final robClaim = engine.pendingClaims.firstWhere(
        (c) => c.player == 1 && c.isRobbingKong,
      );
      engine.applyClaim(robClaim);

      final report = HandCoach.analyze(engine, engine.humanDecisionHistory);
      expect(report.grade, 'C');
      expect(report.tips.first.severity, CoachSeverity.mistake);
      expect(report.tips.first.playedTile, 's9');
      expect(report.tips.first.bodyZh, contains('搶槓當包自摸'));
      expect(report.tips.first.bodyEn, contains('full self-draw'));
      _expectNoLeakedCodes(report);
    });
  });

  group('HandCoach — Discard Efficiency Coaching', () {
    test('catches breaking two-sided ryanmen (m4-m5) while holding isolated north', () {
      final engine = TableEngine(seed: 31)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      engine.setHandForTesting(0, [
        'm4', 'm5',
        'p2', 'p3', 'p4',
        's6', 's7', 's8',
        'm8', 'm9',
        'p7', 'p7',
        'east',
        'north',
      ]);
      // Human breaks ryanmen m4-m5 instead of discarding isolated north!
      expect(engine.discardTile(0, 'm5'), isTrue);
      engine.phase = TablePhase.finished;
      engine.isDraw = true;

      final report = HandCoach.analyze(engine, engine.humanDecisionHistory);
      final effTip = report.tips.firstWhere(
        (t) => t.severity == CoachSeverity.mistake && t.playedTile == 'm5',
      );
      expect(effTip.suggestedTile, 'north');
      expect(effTip.turn, 1);
      expect(effTip.titleZh, contains('拆開好搭'));
      expect(effTip.bodyZh, contains('五萬'));
      expect(effTip.bodyZh, contains('北風'));
      expect(effTip.bodyEn, contains('5 Characters'));
      expect(effTip.bodyEn, contains('North Wind'));
      _expectNoLeakedCodes(report);
    });

    test('praises discard discipline when shedding isolated honors first', () {
      final engine = TableEngine(seed: 32)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      engine.setHandForTesting(0, [
        'm4', 'm5',
        'p2', 'p3', 'p4',
        's6', 's7', 's8',
        'm8', 'm9',
        'p7', 'p7',
        'west',
        'north',
      ]);
      // Turn 1: discard isolated north.
      expect(engine.discardTile(0, 'north'), isTrue);
      if (engine.phase == TablePhase.awaitingClaim) {
        engine.declineAllClaims();
      }
      // Prepare turn 2 cleanly for human: discard isolated west.
      engine.currentPlayer = 0;
      engine.phase = TablePhase.playing;
      engine.setHandForTesting(0, [
        'm4', 'm5', 'm6',
        'p2', 'p3', 'p4',
        's6', 's7', 's8',
        'm8', 'm9',
        'p7', 'p7',
        'west',
      ]);
      engine.drawForCurrent();
      if (engine.phase == TablePhase.playing) {
        engine.discardTile(0, 'west');
      }
      engine.phase = TablePhase.finished;
      engine.isDraw = true;

      final report = HandCoach.analyze(engine, engine.humanDecisionHistory);
      expect(
        report.tips.any((t) => t.severity == CoachSeverity.mistake),
        isFalse,
      );
      expect(
        report.tips.any(
          (t) =>
              t.severity == CoachSeverity.praise &&
              t.titleEn.contains('Discard Discipline'),
        ),
        isTrue,
      );
      expect(report.grade, 'A');
      _expectNoLeakedCodes(report);
    });
  });

  group('HandCoach — Missed Claims, Concealed Kong & 3-Faan Routes', () {
    test('catches missed legal win claim when human passes', () {
      final controller = TableController(
        seed: 41,
        aiDelay: const Duration(milliseconds: 1),
      )..startNewHand();
      addTearDown(controller.dispose);
      final e = controller.engine;
      e.setTurnFlagsForTesting(isFirstEastTurn: false);
      e.players[0].flowers.clear();
      e.setHandForTesting(0, [
        'm1', 'm2', 'm3', 'm4', 'm5', 'm6',
        'p2', 'p3', 'p4', 's7', 's8', 'east', 'east',
      ]);
      e.setHandForTesting(3, [
        's9', 'p1', 'p2', 'p3', 'm1', 'm2', 'm3', 's1', 's2', 's3',
        'red', 'red', 'red', 'white',
      ]);
      e.currentPlayer = 3;
      expect(e.discardTile(3, 's9'), isTrue);
      expect(controller.humanClaims.any((c) => c.isWin), isTrue);

      // Human passes the winning tile!
      controller.passClaim();
      e.phase = TablePhase.finished;
      e.isDraw = true;

      final report = controller.coachReport!;
      expect(report.grade, 'C');
      final missedWin = report.tips.firstWhere(
        (t) => t.severity == CoachSeverity.mistake,
      );
      expect(missedWin.titleEn, contains('Missed a Legal Win'));
      expect(missedWin.titleZh, contains('錯過食糊'));
      expect(missedWin.suggestedTile, 's9');
      _expectNoLeakedCodes(report);
    });

    test('catches passing a Red Dragon Pong when below 3 guaranteed faan', () {
      final controller = TableController(
        seed: 42,
        aiDelay: const Duration(milliseconds: 1),
      )..startNewHand();
      addTearDown(controller.dispose);
      final e = controller.engine;
      e.setTurnFlagsForTesting(isFirstEastTurn: false);
      e.players[0].flowers
        ..clear()
        ..add('f_orchid'); // Non-matching flower for East -> 0 faan
      e.setHandForTesting(0, [
        'red', 'red',
        'm2', 'm3', 'm4', 'p5', 'p6', 'p7', 's2', 's3', 's4', 'm8', 'm9',
      ]);
      e.setHandForTesting(2, [
        'red', 'p1', 'p2', 'p3', 's1', 's2', 's3', 'm1', 'm2', 'm3',
        'south', 'south', 'west', 'north',
      ]);
      e.currentPlayer = 2;
      expect(e.discardTile(2, 'red'), isTrue);
      expect(
        controller.humanClaims.any((c) => c.meld == MeldKind.pong),
        isTrue,
      );

      controller.passClaim();
      e.phase = TablePhase.finished;
      e.isDraw = true;

      final report = controller.coachReport!;
      final tip = report.tips.firstWhere(
        (t) => t.suggestedTile == 'red',
      );
      expect(tip.severity, CoachSeverity.suggestion);
      expect(tip.titleEn, contains('Valuable Honor Pong'));
      expect(tip.titleZh, contains('番子碰牌'));
      _expectNoLeakedCodes(report);
    });

    test('praises Concealed Kong preserving 門前清 and awards S grade on clean win', () {
      final controller = TableController(
        seed: 43,
        aiDelay: const Duration(milliseconds: 1),
      )..startNewHand();
      addTearDown(controller.dispose);
      final e = controller.engine;
      e.setTurnFlagsForTesting(isFirstEastTurn: false);
      e.players[0].flowers.clear();
      e.setHandForTesting(0, [
        'm1', 'm1', 'm1', 'm1',
        'm2', 'm3', 'm4',
        'p2', 'p3', 'p4',
        's7', 's8', 's9',
        'east',
      ]);
      // Ensure replacement draw from tail of wall gives second east to win.
      e.wall.add('east');
      expect(controller.hasHumanSelfKong, isTrue);
      controller.declareSelfKong(
        const SelfKongOption(
          player: 0,
          kind: SelfKongKind.concealed,
          tile: 'm1',
        ),
      );
      expect(controller.canDeclareWin, isTrue);
      controller.declareSelfDraw();

      final report = controller.coachReport;
      expect(report, isNotNull);
      expect(report!.grade, 'S');
      final praise = report.tips.firstWhere(
        (t) => t.severity == CoachSeverity.praise,
      );
      expect(praise.titleZh, contains('暗槓保留門前清'));
      expect(praise.bodyZh, contains('暗槓不破門前清'));
      expect(praise.suggestedTile, 'm1');
      _expectNoLeakedCodes(report);
    });

    test('catches skipped Concealed Kong and explains 暗槓不破門前清', () {
      final engine = TableEngine(seed: 46)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      engine.setHandForTesting(0, [
        'm2', 'm2', 'm2', 'm2',
        'p1', 'p2', 'p3',
        's4', 's5', 's6',
        'm7', 'm8',
        'east',
        'north',
      ]);
      // Human discards north instead of declaring Concealed Kong on m2.
      expect(engine.discardTile(0, 'north'), isTrue);
      engine.phase = TablePhase.finished;
      engine.isDraw = true;

      final report = HandCoach.analyze(engine, engine.humanDecisionHistory);
      final kongTip = report.tips.firstWhere(
        (t) => t.suggestedTile == 'm2',
      );
      expect(kongTip.severity, CoachSeverity.suggestion);
      expect(kongTip.titleEn, contains('Concealed Kong'));
      expect(kongTip.bodyZh, contains('暗槓不破門前清'));
      _expectNoLeakedCodes(report);
    });

    test('does not scold off-suit discard when intentionally building 混一色', () {
      final engine = TableEngine(seed: 47)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      // 11 tiles in Characters + honors, plus a 2-sided Bamboo shape (s4-s5).
      engine.setHandForTesting(0, [
        'm1', 'm2', 'm3', 'm5', 'm6', 'm7', 'm9', 'm9',
        'east', 'east', 'red', 'white',
        's4', 's5',
      ]);
      // Discarding s5 to pursue Mixed One Suit (混一色) is smart HK play!
      expect(engine.discardTile(0, 's5'), isTrue);
      engine.phase = TablePhase.finished;
      engine.isDraw = true;

      final report = HandCoach.analyze(engine, engine.humanDecisionHistory);
      expect(
        report.tips.any(
          (t) => t.severity == CoachSeverity.mistake && t.playedTile == 's5',
        ),
        isFalse,
      );
      _expectNoLeakedCodes(report);
    });

    test('warns about Exposed-Chow trap & respects 一台花 2-faan non-stacking ruling', () {
      final engine = TableEngine(seed: 44)..start();
      engine.setTurnFlagsForTesting(isFirstEastTurn: false);
      engine.players[0].flowers
        ..clear()
        ..add('f_orchid'); // 0 faan for East
      engine.players[0].melds.add(
        const Meld(
          kind: MeldKind.chow,
          tiles: ['m1', 'm2', 'm3'],
          fromPlayer: 3,
        ),
      );
      engine.setHandForTesting(0, [
        'p2', 'p3', 'p4', 's5', 's6', 's7', 'm8', 'm9', 'p8', 's2', 'north',
      ]);
      engine.phase = TablePhase.finished;
      engine.isDraw = true;

      final chowReport = HandCoach.analyze(engine, engine.humanDecisionHistory);
      expect(
        chowReport.tips.any((t) => t.titleZh.contains('上牌斷門清')),
        isTrue,
      );
      _expectNoLeakedCodes(chowReport);

      // Now verify full flower bouquet (一台花) note reflects Gary's 2-faan non-stacking ruling.
      final bouquetEngine = TableEngine(seed: 45)..start();
      bouquetEngine.players[0].flowers
        ..clear()
        ..addAll(TileSet.plantFlowers);
      bouquetEngine.players[0].melds.clear();
      bouquetEngine.setHandForTesting(0, [
        'm1', 'm2', 'm4', 'p1', 'p3', 'p5', 's2', 's4', 's6', 's8', 'east', 'south', 'west',
      ]);
      bouquetEngine.phase = TablePhase.finished;
      bouquetEngine.isDraw = true;

      final bouquetReport = HandCoach.analyze(bouquetEngine, const []);
      expect(
        bouquetReport.tips.any(
          (t) =>
              t.bodyZh.contains('一台花（2 番，不另累加同組門風花）') &&
              t.bodyEn.contains('non-stacking'),
        ),
        isTrue,
      );
      _expectNoLeakedCodes(bouquetReport);
    });

    test('zero leaked internal tile codes across 20 full simulated hands', () {
      for (var seed = 1; seed <= 20; seed++) {
        final controller = TableController(
          seed: seed,
          aiDelay: const Duration(milliseconds: 1),
        )..startNewHand();
        expect(controller.coachReport, isNull);

        var steps = 0;
        while (!controller.finished && steps < 400) {
          steps++;
          final e = controller.engine;
          if (e.phase == TablePhase.awaitingClaim) {
            final claims = controller.humanClaims;
            if (claims.isNotEmpty && claims.first.isWin) {
              controller.claim(claims.first);
            } else {
              controller.passClaim();
            }
          } else if (controller.isHumanTurn) {
            if (controller.canDeclareWin) {
              controller.declareSelfDraw();
            } else if (controller.canDiscard) {
              controller.selectTile(e.players[0].hand.first);
              controller.discardSelected();
            }
          } else {
            if (!e.canCurrentDiscard) {
              e.drawForCurrent();
              if (e.phase == TablePhase.finished) break;
            }
            if (e.canCurrentDiscard) {
              final p = e.currentPlayer;
              if (e.scoreSelfDrawFor(p) != null) {
                e.finishSelfDraw(p);
              } else {
                e.discardTile(p, e.players[p].hand.first);
              }
              if (e.phase == TablePhase.awaitingClaim && !controller.hasHumanClaim) {
                controller.passClaim();
              }
            }
          }
        }

        expect(controller.finished, isTrue);
        final report = controller.coachReport;
        expect(report, isNotNull);
        expect(report!.grade, anyOf('S', 'A', 'B', 'C'));
        expect(report.tips.length, inInclusiveRange(2, 4));
        _expectNoLeakedCodes(report);
        controller.dispose();
      }
    });
  });

  group('TableCoachCard & TableScreen Widget & Layout Verification', () {
    const sampleReport = HandCoachReport(
      grade: 'B',
      headlineEn: 'Costly Deal-In to Review',
      headlineZh: '留意防守，避免關鍵放銃',
      summaryEn: 'Found 2 key improvement spots below.',
      summaryZh: '本局發現 2 個關鍵改進位，參考下方實例即可立即進步。',
      totalTurns: 5,
      mistakeCount: 2,
      tips: [
        CoachTip(
          severity: CoachSeverity.mistake,
          turn: 3,
          playedTile: 'm5',
          suggestedTile: 'north',
          titleEn: 'Broke Strong Shape Early',
          titleZh: '過早拆開好搭，損失牌效',
          bodyEn: 'Discarding 5 Characters broke a two-sided wait while holding North Wind.',
          bodyZh: '第 3 巡打出五萬拆開了兩面好搭，應先清孤張北風。',
        ),
        CoachTip(
          severity: CoachSeverity.praise,
          titleEn: 'Zero Deal-Ins Defense',
          titleZh: '防守穩健，全場零放銃',
          bodyEn: 'You avoided dealing into any opponent win.',
          bodyZh: '全場零放銃亦無觸發任何包牌。',
        ),
      ],
    );

    testWidgets('TableCoachCard renders bilingual EN & ZH with real MahjongTile chips', (
      tester,
    ) async {
      AppI18n.set(DisplayLang.en);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: TableCoachCard(report: sampleReport),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('AI Hand Coach'), findsOneWidget);
      expect(find.text('B'), findsOneWidget);
      expect(find.text('Broke Strong Shape Early'), findsOneWidget);
      expect(find.text('5 Characters'), findsOneWidget);
      expect(find.text('North Wind'), findsOneWidget);
      expect(find.byType(MahjongTile), findsNWidgets(2));
      expect(tester.takeException(), isNull);

      // Switch to Traditional Chinese (HK) and verify bilingual UI.
      AppI18n.set(DisplayLang.zh);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: TableCoachCard(report: sampleReport),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('牌局教練覆盤'), findsOneWidget);
      expect(find.text('過早拆開好搭，損失牌效'), findsOneWidget);
      expect(find.text('五萬'), findsOneWidget);
      expect(find.text('北風'), findsOneWidget);
      expect(find.byType(MahjongTile), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('TableScreen ResultView shows TableCoachCard & Play again on 320x568 with zero overflow', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = TableController(seed: 7)..startNewHand();
      addTearDown(controller.dispose);
      controller.engine.setHandForTesting(0, [
        'm1', 'm2', 'm3', 'm4', 'm5', 'm6',
        'p2', 'p3', 'p4', 's7', 's8', 's9', 'east', 'east',
      ]);
      controller.declareSelfDraw();

      await tester.pumpWidget(
        MaterialApp(home: TableScreen(controller: controller)),
      );
      await tester.pump();

      expect(find.byType(TableCoachCard), findsOneWidget);
      expect(find.text('AI Hand Coach'), findsOneWidget);
      expect(find.text('Play again'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Play again must remain immediately tappable even on compact 320x568!
      await tester.tap(find.text('Play again'));
      await tester.pump();
      expect(controller.finished, isFalse);
      expect(controller.coachReport, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TableScreen live board preserves tap-again-to-discard and 320x568/390x844/1400x900 invariants', (
      tester,
    ) async {
      for (final size in const [
        Size(320, 568),
        Size(390, 844),
        Size(1400, 900),
      ]) {
        await tester.binding.setSurfaceSize(size);
        final controller = TableController(
          seed: 5,
          aiDelay: const Duration(seconds: 10),
        )..startNewHand();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(home: TableScreen(controller: controller)),
        );
        await tester.pump(const Duration(milliseconds: 50));

        expect(tester.takeException(), isNull, reason: 'Overflow on $size');

        // Exact emerald felt Container invariant.
        final feltFinder = find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color == const Color(0xFF2E6B50),
        );
        expect(feltFinder, findsOneWidget);
        expect(
          tester.getSize(feltFinder).height,
          greaterThanOrEqualTo(120),
          reason: 'Felt too short on $size',
        );

        // Counter-clockwise seat order: NORTH (left) < WEST (top) < SOUTH (right).
        final northX = tester.getCenter(find.text('NORTH').first).dx;
        final westX = tester.getCenter(find.text('WEST').first).dx;
        final southX = tester.getCenter(find.text('SOUTH').first).dx;
        expect(northX, lessThan(westX));
        expect(westX, lessThan(southX));

        // Tap-once selects tile, tap-again discards it immediately.
        final firstHandTile = controller.engine.players[0].hand.first;
        final tileFinder = find.byWidgetPredicate(
          (w) => w is MahjongTile && w.tileId == firstHandTile,
        );
        await tester.tap(tileFinder.last);
        await tester.pump(const Duration(milliseconds: 50));
        expect(controller.selectedTile, firstHandTile);

        await tester.tap(tileFinder.last);
        await tester.pump(const Duration(milliseconds: 50));
        expect(controller.engine.players[0].discards, contains(firstHandTile));
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);
    });
  });
}
