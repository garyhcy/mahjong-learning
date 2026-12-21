import 'package:flutter_test/flutter_test.dart';
import 'package:ludi/game/faan_calculator.dart';
import 'package:ludi/game/meld.dart';

void main() {
  const winningHand = [
    'm1', 'm2', 'm3', 'm4', 'm5', 'm6',
    'p2', 'p3', 'p4', 's7', 's8', 's9',
    'east', 'east',
  ];

  test('all chows self draw with no flowers is four faan', () {
    final score = scoreWin(
      concealed: winningHand,
      melds: const [],
      flowers: const [],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: true,
    );
    expect(score, isNotNull);
    expect(score!.faan, 4);
    expect(score.selfDrawEach, 8);
    expect(score.patterns.map((p) => p.id), contains('allChows'));
  });

  test('same all-chow hand off a discard pays eight', () {
    final score = scoreWin(
      concealed: winningHand,
      melds: const [],
      flowers: const [],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: false,
    );
    expect(score!.faan, 3);
    expect(score.discardPayout, 8);
  });

  test('clear one suit is seven faan', () {
    final score = scoreWin(
      concealed: [
        'm1', 'm2', 'm3', 'm1', 'm2', 'm3',
        'm7', 'm8', 'm9', 'm4', 'm5', 'm6',
        'm5', 'm5',
      ],
      melds: const [],
      flowers: const ['f_orchid'],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: false,
    );
    expect(score!.patterns.map((p) => p.id), contains('clearSuit'));
    expect(score.faan, greaterThanOrEqualTo(7));
  });

  test('a valid hand with only two faan cannot win', () {
    final score = scoreWin(
      concealed: [
        'm1', 'm2', 'm3', 'm4', 'm5', 'm6',
        'p2', 'p3', 'p4', 'east', 'east',
      ],
      melds: const [
        Meld(
          kind: MeldKind.pong,
          tiles: ['red', 'red', 'red'],
          fromPlayer: 1,
        ),
      ],
      flowers: const ['f_plum'],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: false,
    );
    expect(score, isNull);
  });

  test('payout table is not exponential', () {
    expect(payoutForFaan(3), 8);
    expect(payoutForFaan(5), 24);
    expect(payoutForFaan(7), 48);
    expect(payoutForFaan(10), 128);
    expect(selfDrawShareForFaan(10), 64);
  });

  test('each seat matches both its plant and season flower', () {
    final score = scoreWin(
      concealed: winningHand,
      melds: const [],
      flowers: const ['f_plum', 'f_spring'],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: false,
    );
    // allChows(1) + concealed(1) + 2 seat flowers(2) = 4 faan
    expect(score, isNotNull);
    expect(score!.faan, 4);
    expect(score.patterns.where((p) => p.id == 'seatFlower').single.faan, 2);
  });

  test('Gary ruling 1: complete bouquet is 2 faan without stacking its seat flower', () {
    final onlySeasons = scoreWin(
      concealed: winningHand,
      melds: const [],
      flowers: const ['f_spring', 'f_summer', 'f_autumn', 'f_winter'],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: false,
    );
    // allChows(1) + concealed(1) + season bouquet(2) = 4 faan (no extra f_spring)
    expect(onlySeasons, isNotNull);
    expect(onlySeasons!.faan, 4);
    expect(onlySeasons.patterns.any((p) => p.id == 'seatFlower'), isFalse);
    expect(onlySeasons.patterns.where((p) => p.id == 'flowerBouquet').single.faan, 2);

    // Full seasons (2) + uncompleted plant seat flower f_plum (1) = 3 flower faan.
    final seasonsPlusPlum = scoreWin(
      concealed: winningHand,
      melds: const [],
      flowers: const ['f_spring', 'f_summer', 'f_autumn', 'f_winter', 'f_plum'],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: false,
    );
    // allChows(1) + concealed(1) + bouquet(2) + plum(1) = 5 faan
    expect(seasonsPlusPlum!.faan, 5);
  });

  test('Gary ruling 2: concealed kong preserves concealed hand (門前清)', () {
    final score = scoreWin(
      concealed: [
        'm1', 'm2', 'm3',
        'p2', 'p3', 'p4',
        's7', 's8', 's9',
        'north', 'north',
      ],
      melds: const [
        Meld(
          kind: MeldKind.kong,
          tiles: ['m5', 'm5', 'm5', 'm5'],
          concealed: true,
        ),
      ],
      flowers: const [],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: true,
    );
    // selfDraw(1) + concealed(1) + noFlowers(1) = 3 faan
    expect(score, isNotNull);
    expect(score!.faan, 3);
    expect(score.patterns.any((p) => p.id == 'concealed'), isTrue);
  });

  test('small flower hand (7 flowers) scores 3 faan without self-draw bonus', () {
    final score = scoreWin(
      concealed: const [
        'm1', 'm4', 'm7', 'p2', 'p5', 'p8', 's1', 's4', 's7',
        'east', 'south', 'west', 'north', 'red',
      ],
      melds: const [],
      flowers: const [
        'f_plum', 'f_orchid', 'f_chrys', 'f_bamboo',
        'f_spring', 'f_summer', 'f_autumn',
      ],
      seatWind: 'north',
      roundWind: 'east',
      selfDraw: true,
    );
    expect(score, isNotNull);
    expect(score!.faan, 3);
    expect(score.patterns.map((p) => p.id), ['smallFlowers']);
  });

  test('big flower hand (8 flowers) scores 10 faan', () {
    final score = scoreWin(
      concealed: const [
        'm1', 'm4', 'm7', 'p2', 'p5', 'p8', 's1', 's4', 's7',
        'east', 'south', 'west', 'north', 'red',
      ],
      melds: const [],
      flowers: const [
        'f_plum', 'f_orchid', 'f_chrys', 'f_bamboo',
        'f_spring', 'f_summer', 'f_autumn', 'f_winter',
      ],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: true,
    );
    expect(score, isNotNull);
    expect(score!.faan, 10);
    expect(score.patterns.map((p) => p.id), ['bigFlowers']);
  });

  test('mixed terminals (花么) adds 1 faan on top of all pungs', () {
    final score = scoreWin(
      concealed: const ['m1', 'm1', 'm1', 's9', 's9'],
      melds: const [
        Meld(kind: MeldKind.pong, tiles: ['p1', 'p1', 'p1'], fromPlayer: 1),
        Meld(kind: MeldKind.pong, tiles: ['p9', 'p9', 'p9'], fromPlayer: 2),
        Meld(kind: MeldKind.pong, tiles: ['west', 'west', 'west'], fromPlayer: 3),
      ],
      flowers: const ['f_orchid'], // non-seat flower for east
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: false,
    );
    // allPungs(3) + mixedTerminals(1) = 4 faan
    expect(score, isNotNull);
    expect(score!.faan, 4);
    expect(score.patterns.map((p) => p.id), containsAll(['allPungs', 'mixedTerminals']));
  });

  test('four concealed pungs (坎坎糊): self-draw or single pair wait only, no kongs', () {
    const hand = [
      'm2', 'm2', 'm2',
      'p4', 'p4', 'p4',
      's6', 's6', 's6',
      'm8', 'm8', 'm8',
      'north', 'north',
    ];
    // Self-draw -> 10 faan
    final selfDrawScore = scoreWin(
      concealed: hand,
      melds: const [],
      flowers: const ['f_orchid'],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: true,
      winningTile: 'm8',
    );
    expect(selfDrawScore!.faan, 10);
    expect(selfDrawScore.patterns.any((p) => p.id == 'fourConcealedPungs'), isTrue);

    // Discard single pair wait -> 10 faan
    final singleWait = scoreWin(
      concealed: hand,
      melds: const [],
      flowers: const ['f_orchid'],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: false,
      winningTile: 'north',
    );
    expect(singleWait!.faan, 10);
    expect(singleWait.patterns.any((p) => p.id == 'fourConcealedPungs'), isTrue);

    // Discard dual-pung wait -> NOT four concealed pungs (allPungs 3 + concealed 1 = 4)
    final dualWait = scoreWin(
      concealed: hand,
      melds: const [],
      flowers: const ['f_orchid'],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: false,
      winningTile: 'm8',
    );
    expect(dualWait!.faan, 4);
    expect(dualWait.patterns.any((p) => p.id == 'fourConcealedPungs'), isFalse);

    // Concealed kong disqualifies four concealed pungs (rule 6.4: 不可有槓)
    final withConcealedKong = scoreWin(
      concealed: const [
        'm2', 'm2', 'm2',
        'p4', 'p4', 'p4',
        's6', 's6', 's6',
        'north', 'north',
      ],
      melds: const [
        Meld(kind: MeldKind.kong, tiles: ['m8', 'm8', 'm8', 'm8'], concealed: true),
      ],
      flowers: const ['f_orchid'],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: true,
      winningTile: 'north',
    );
    expect(withConcealedKong!.patterns.any((p) => p.id == 'fourConcealedPungs'), isFalse);
  });

  test('nine gates (九蓮寶燈): discard win requires pure nine-way wait', () {
    const nineGatesHand = [
      'm1', 'm1', 'm1', 'm2', 'm3', 'm4', 'm5', 'm5',
      'm6', 'm7', 'm8', 'm9', 'm9', 'm9',
    ];
    // Winning on m5 leaves exact 1112345678999 -> nine gates on discard!
    final nineWayDiscard = scoreWin(
      concealed: nineGatesHand,
      melds: const [],
      flowers: const ['f_orchid'],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: false,
      winningTile: 'm5',
    );
    expect(nineWayDiscard!.patterns.any((p) => p.id == 'nineGates'), isTrue);

    // Winning on m8 does NOT leave 1112345678999 -> NOT nine gates on discard!
    final nonNineWayDiscard = scoreWin(
      concealed: nineGatesHand,
      melds: const [],
      flowers: const ['f_orchid'],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: false,
      winningTile: 'm8',
    );
    expect(nonNineWayDiscard!.patterns.any((p) => p.id == 'nineGates'), isFalse);

    // Self-draw on m8 STILL qualifies as nine gates!
    final selfDrawNineGates = scoreWin(
      concealed: nineGatesHand,
      melds: const [],
      flowers: const ['f_orchid'],
      seatWind: 'east',
      roundWind: 'east',
      selfDraw: true,
      winningTile: 'm8',
    );
    expect(selfDrawNineGates!.patterns.any((p) => p.id == 'nineGates'), isTrue);
  });
}
