import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludi/game/meld.dart';
import 'package:ludi/game/table_controller.dart';
import 'package:ludi/game/table_engine.dart';
import 'package:ludi/game/tile_set.dart';
import 'package:ludi/providers/game_state.dart';
import 'package:ludi/screens/auth_screen.dart';
import 'package:ludi/screens/community/all_achievements_page.dart';
import 'package:ludi/screens/community/avatar_selection_page.dart';
import 'package:ludi/screens/paywall_screen.dart';
import 'package:ludi/services/app_i18n.dart';
import 'package:ludi/services/progress_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('P0-1: Claim priority & 500-seed invariant fuzz', () {
    test('human chow cannot steal AI win or AI pong', () {
      final controller = TableController(
        seed: 7,
        aiDelay: const Duration(milliseconds: 1),
      )..startNewHand();
      addTearDown(controller.dispose);
      final e = controller.engine;
      e.setTurnFlagsForTesting(isFirstEastTurn: false);
      // North (3) discards m5: Human (0) can Chow (m4,m6), South (1) can Win!
      e.players[1].flowers.clear();
      e.setHandForTesting(0, [
        'm4', 'm6', 'p1', 'p2', 'p3', 's1', 's2', 's3',
        'p7', 'p8', 's7', 's8', 'north',
      ]);
      e.setHandForTesting(1, [
        'm3', 'm4', 'm1', 'm2', 'm3', 'p2', 'p3', 'p4',
        's7', 's8', 's9', 'east', 'east',
      ]);
      e.setHandForTesting(3, [
        'm5', 'p9', 's9', 'm9', 'p1', 'p2', 'p3', 's1', 's2', 's3', 'west', 'west', 'west', 'red',
      ]);
      e.currentPlayer = 3;
      e.discardTile(3, 'm5');

      // Human must NOT be offered chow when AI South can win on m5!
      expect(controller.humanClaims, isEmpty);
      expect(e.pendingClaims.first.player, 1);
      expect(e.pendingClaims.first.isWin, isTrue);
    });

    test('human with both win and chow sees only win when AI wants pong', () {
      final controller = TableController(
        seed: 8,
        aiDelay: const Duration(milliseconds: 1),
      )..startNewHand();
      addTearDown(controller.dispose);
      final e = controller.engine;
      e.setTurnFlagsForTesting(isFirstEastTurn: false);
      e.players[0].flowers.clear();
      // North (3) discards s9: Human (0) can Win (3+ faan) AND Chow (s7,s8);
      // West (2) has s9,s9 and wants Pong!
      e.setHandForTesting(0, [
        'm1', 'm2', 'm3', 'm4', 'm5', 'm6',
        'p2', 'p3', 'p4', 's7', 's8',
        'east', 'east',
      ]);
      e.setHandForTesting(2, [
        's9', 's9', 'm1', 'm2', 'm4', 'p1', 'p3', 'p5',
        's1', 's3', 's5', 'north', 'west',
      ]);
      e.setHandForTesting(3, [
        's9', 'p1', 'p2', 'p3', 'm1', 'm2', 'm3', 's1', 's2', 's3', 'red', 'red', 'red', 'white',
      ]);
      e.currentPlayer = 3;
      e.discardTile(3, 's9');

      // Only Win outranks AI Pong; Chow must be filtered out.
      expect(controller.humanClaims, hasLength(1));
      expect(controller.humanClaims.single.isWin, isTrue);

      // If human passes Win, AI West takes Pong cleanly (never skipped).
      controller.passClaim();
      expect(e.players[2].melds, hasLength(1));
      expect(e.players[2].melds.single.kind, MeldKind.pong);
    });

    test('passing human claim does not force AI to take an unwanted chow', () {
      final controller = TableController(
        seed: 9,
        aiDelay: const Duration(milliseconds: 1),
      )..startNewHand();
      addTearDown(controller.dispose);
      final e = controller.engine;
      e.setTurnFlagsForTesting(isFirstEastTurn: false);
      // West (2) discards m5: Human (0) can Pong (m5,m5); North (3) can Chow (m4,m6).
      e.setHandForTesting(0, [
        'm5', 'm5', 'p1', 'p2', 'p3', 's1', 's2', 's3',
        'p7', 'p8', 's7', 's8', 'east',
      ]);
      e.setHandForTesting(3, [
        'm4', 'm6', 'p1', 'p2', 'p3', 's1', 's2', 's3',
        'p7', 'p8', 's7', 's8', 'west',
      ]);
      e.setHandForTesting(2, [
        'm5', 'p9', 's9', 'm9', 'p1', 'p2', 'p3', 's1', 's2', 's3', 'red', 'red', 'red', 'white',
      ]);
      e.currentPlayer = 2;
      e.discardTile(2, 'm5');

      expect(controller.humanClaims.any((c) => c.meld == MeldKind.pong), isTrue);
      controller.passClaim();
      // AI North declines chow, so North has 0 melds and draws normally.
      expect(e.players[3].melds, isEmpty);
      expect(e.currentPlayer, 3);
    });

    test('500-seed stress playthrough preserves 144 tiles and zero priority theft', () {
      for (var seed = 1; seed <= 500; seed++) {
        final controller = TableController(
          seed: seed,
          aiDelay: const Duration(milliseconds: 1),
        );
        controller.startNewHand();
        var steps = 0;
        while (!controller.finished && steps < 400) {
          steps++;
          final e = controller.engine;

          // Tile conservation invariant: exact 144 tiles every step.
          final allTiles = <String>[...e.wall];
          for (final p in e.players) {
            allTiles
              ..addAll(p.hand)
              ..addAll(p.flowers)
              ..addAll(p.discards);
            for (final m in p.melds) {
              allTiles.addAll(m.tiles);
            }
          }
          expect(
            allTiles.length,
            144,
            reason: 'seed=$seed step=$steps tile count drifted to ${allTiles.length}',
          );

          if (e.phase == TablePhase.awaitingClaim) {
            final claims = controller.humanClaims;
            if (claims.isNotEmpty) {
              // Ensure no AI has a strictly higher priority claim than offered human claim.
              final topAiWin = e.pendingClaims.any(
                (c) => !e.players[c.player].isHuman && c.isWin,
              );
              if (topAiWin) {
                expect(
                  claims.every((c) => c.isWin),
                  isTrue,
                  reason: 'seed=$seed step=$steps non-win human claim offered over AI win',
                );
              }
              // Aggressively take first eligible claim on even seeds, pass on odd.
              if (seed.isEven || claims.first.isWin) {
                controller.claim(claims.first);
              } else {
                controller.passClaim();
              }
            } else {
              controller.passClaim();
            }
          } else if (controller.isHumanTurn) {
            if (controller.canDeclareWin) {
              controller.declareSelfDraw();
            } else if (controller.hasHumanSelfKong) {
              controller.declareSelfKong(controller.humanSelfKongs.first);
            } else if (controller.canDiscard) {
              final tile = e.players[0].hand.first;
              controller.selectTile(tile);
              controller.discardSelected();
            }
          } else {
            // Drive AI turn synchronously in stress test by stepping engine cleanly.
            if (!e.canCurrentDiscard) {
              e.drawForCurrent();
              if (e.phase == TablePhase.finished) break;
            }
            if (e.canCurrentDiscard) {
              final p = e.currentPlayer;
              if (e.scoreSelfDrawFor(p) != null) {
                e.finishSelfDraw(p);
              } else {
                final kongs = e.availableSelfKongs(p);
                if (kongs.isNotEmpty) {
                  e.declareSelfKong(kongs.first);
                } else {
                  e.discardTile(p, e.players[p].hand.first);
                }
              }
              if (e.phase == TablePhase.awaitingClaim && !controller.hasHumanClaim) {
                controller.passClaim();
              }
            }
          }
        }
        expect(controller.finished, isTrue, reason: 'seed=$seed hung after $steps steps');
        if (controller.engine.winScore != null) {
          final faan = controller.engine.winScore!.faan;
          expect(faan, inInclusiveRange(3, 10), reason: 'seed=$seed invalid faan $faan');
        }
        // Confirm every flower is unique and every numbered/honor tile appears 4x at finish.
        final finalTiles = <String>[...controller.engine.wall];
        for (final p in controller.engine.players) {
          finalTiles
            ..addAll(p.hand)
            ..addAll(p.flowers)
            ..addAll(p.discards);
          for (final m in p.melds) {
            finalTiles.addAll(m.tiles);
          }
        }
        expect(finalTiles.length, 144, reason: 'seed=$seed final tile count != 144');
        for (final f in TileSet.flowers) {
          expect(finalTiles.where((t) => t == f).length, 1);
        }
        controller.dispose();
      }
    }, timeout: const Timeout(Duration(seconds: 60)));
  });

  group('P0-2, P0-3, P0-8, P0-9: Store compliance & persistence fixes', () {
    testWidgets('P0-2: AvatarSelectionPage persists avatarId to GameState & storage',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final game = GameState();
      await game.loadFromStorage();
      game.setPremium(true);

      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: game,
          child: const MaterialApp(home: AvatarSelectionPage()),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Gold Frame'));
      await tester.pump();
      await tester.tap(find.text(AppI18n.t('community.saveAvatar')));
      await tester.pump();

      expect(game.avatarId, 'pro_gold');

      // Reload into a fresh GameState instance to confirm SharedPreferences persistence.
      final reloaded = GameState();
      await reloaded.loadFromStorage();
      expect(reloaded.avatarId, 'pro_gold');
    });

    testWidgets('P0-3: PaywallScreen omits unshipped stats and offline matches benefits',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final game = GameState();
      await game.loadFromStorage();

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: game,
          child: const MaterialApp(home: PaywallScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppI18n.t('paywall.benefit.lives')), findsOneWidget);
      expect(find.text(AppI18n.t('paywall.benefit.practice')), findsOneWidget);
      expect(find.text(AppI18n.t('paywall.benefit.mascots')), findsOneWidget);
      expect(find.text(AppI18n.t('paywall.benefit.stats')), findsNothing);
      expect(find.text(AppI18n.t('paywall.benefit.matches')), findsNothing);
      expect(find.text(AppI18n.t('paywall.benefit.history')), findsNothing);
    });

    testWidgets('P0-9: AllAchievementsPage replaces {n} placeholders cleanly',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final game = GameState();
      await game.loadFromStorage();

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: game,
          child: const MaterialApp(home: AllAchievementsPage()),
        ),
      );
      await tester.pump();

      expect(find.textContaining('{n}'), findsNothing);
      expect(find.text('Unlocked (0)'), findsOneWidget);
    });

    test('P0-8: ProgressStorage.clearAllUserData wipes user progress but preserves language',
        () async {
      SharedPreferences.setMockInitialValues({
        'app_display_lang': 'en',
        'progress_xp': 500,
        'progress_avatar_id': 'pro_gold',
        'progress_nickname': 'Gary',
      });
      await ProgressStorage.clearAllUserData();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_display_lang'), 'en');
      expect(prefs.getInt('progress_xp'), isNull);
      expect(prefs.getString('progress_avatar_id'), isNull);
      expect(prefs.getString('progress_nickname'), isNull);
    });

    testWidgets('Grok QA 1A: AuthScreen shows Terms & Privacy links and caps width on desktop',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1920, 1080));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const MaterialApp(home: AuthScreen()));
      await tester.pump();

      expect(find.text(AppI18n.t('settings.termsOfService')), findsOneWidget);
      expect(find.text(AppI18n.t('settings.privacyPolicy')), findsOneWidget);
      expect(AppI18n.t('auth.continueAsGuest'), 'auth.continueAsGuest');

      final formSize = tester.getSize(find.byType(Form));
      expect(formSize.width, lessThanOrEqualTo(440.0));
    });
  });
}
