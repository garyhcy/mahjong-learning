import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludi/models/mahjong_data.dart';
import 'package:ludi/models/quiz_answer.dart';
import 'package:ludi/providers/game_state.dart';
import 'package:ludi/screens/learn_screen.dart';
import 'package:ludi/services/app_i18n.dart';
import 'package:ludi/widgets/mahjong_tile.dart';
import 'package:ludi/widgets/quiz/question_inputs.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

QuizQuestion _singleChoiceQ(String stem, {String? explanation}) => QuizQuestion(
  question: stem,
  options: const ['Wrong A', 'Correct B', 'Wrong C'],
  correctIndex: 1,
  type: QuizType.singleChoice,
  explanation: explanation,
);

QuestionInputConfig _matchingConfig(
  QuizQuestion q, {
  Map<String, String> matches = const {},
  bool feedback = false,
  bool? correct,
  void Function(String, String)? onMatch,
}) {
  return QuestionInputConfig(
    selected: const {},
    orderingTiles: const [],
    answerText: '',
    matches: matches,
    feedbackActive: feedback,
    feedbackCorrect: correct,
    pressedOption: null,
    onOptionTap: (_) {},
    onPressedOption: (_) {},
    onReorder: (_, _) {},
    onTextChanged: (_) {},
    onMatch: onMatch ?? (_, _) {},
    onSubmit: () {},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppI18n.set(DisplayLang.en);
  });

  Future<GameState> buildState() async {
    final state = GameState();
    await state.loadFromStorage();
    return state;
  }

  group('Hearts system end-to-end invariants', () {
    test(
      'wrong answers immediately deduct hearts 3 -> 2 -> 1 -> 0 and trigger failure at 0',
      () async {
        final game = await buildState();
        final questions = [
          _singleChoiceQ('Q1'),
          _singleChoiceQ('Q2'),
          _singleChoiceQ('Q3'),
          _singleChoiceQ('Q4'),
        ];
        expect(game.hearts, 3);
        expect(game.loadLesson('1-1'), isTrue);
        game.startQuiz(questions);

        // Wrong #1: heart drops immediately BEFORE advanceAfterAnswer.
        expect(
          game.submitAnswer(
            const QuizAnswer.choice([0]),
            questions[0],
            autoAdvance: false,
          ),
          isFalse,
        );
        expect(game.hearts, 2);
        expect(game.currentQuestionIndex, 0);
        expect(game.showFailure, isFalse);

        // Guard: duplicate submission while awaiting advance must NOT double-deduct.
        expect(
          game.submitAnswer(
            const QuizAnswer.choice([0]),
            questions[0],
            autoAdvance: false,
          ),
          isFalse,
        );
        expect(game.hearts, 2);

        game.advanceAfterAnswer();
        expect(game.currentQuestionIndex, 1);

        // Wrong #2: 2 -> 1 immediately.
        expect(
          game.submitAnswer(
            const QuizAnswer.choice([0]),
            questions[1],
            autoAdvance: false,
          ),
          isFalse,
        );
        expect(game.hearts, 1);
        game.advanceAfterAnswer();
        expect(game.currentQuestionIndex, 2);
        expect(game.showFailure, isFalse);

        // Wrong #3: 1 -> 0 immediately; advancing triggers showFailure.
        expect(
          game.submitAnswer(
            const QuizAnswer.choice([0]),
            questions[2],
            autoAdvance: false,
          ),
          isFalse,
        );
        expect(game.hearts, 0);
        expect(game.canStartLesson, isFalse);
        game.advanceAfterAnswer();
        expect(game.showFailure, isTrue);

        // Starting a new lesson while at 0 hearts is blocked.
        game.clearLesson();
        expect(game.loadLesson('1-1'), isFalse);
        expect(game.currentLessonId, isNull);
      },
    );

    test(
      'review mode never deducts hearts and never silently refills lost hearts',
      () async {
        final game = await buildState();
        expect(game.loadLesson('1-1'), isTrue);
        final lessonQuestions = game.currentQuestions;
        final singleIdx = lessonQuestions.indexWhere(
          (q) => q.type == QuizType.singleChoice,
        );
        final q = lessonQuestions[singleIdx];
        game.startQuiz(lessonQuestions);

        // Lose 2 hearts so user has 1 heart remaining and a wrong answer in the book.
        final wrongIdx = q.correctIndex == 0 ? 1 : 0;
        game.submitAnswer(QuizAnswer.choice([wrongIdx]), q);
        game.submitAnswer(QuizAnswer.choice([wrongIdx]), q);
        expect(game.hearts, 1);
        expect(game.wrongAnswerCount, greaterThanOrEqualTo(1));

        // Entering review mode MUST preserve hearts == 1 (never silently refill to 3).
        game.startWrongAnswerReview();
        expect(game.isReviewMode, isTrue);
        expect(game.hearts, 1);

        // Answering wrong in review mode MUST NOT deduct hearts.
        final reviewQ = game.reviewQuestions.first;
        final reviewWrong = reviewQ.correctIndex == 0 ? 1 : 0;
        expect(
          game.submitAnswer(QuizAnswer.choice([reviewWrong]), reviewQ),
          isFalse,
        );
        expect(game.hearts, 1);
        expect(game.showFailure, isFalse);
      },
    );

    test('isPremium never deducts hearts on wrong answers', () async {
      final game = await buildState();
      game.setPremium(true);
      final q = _singleChoiceQ('Pro Q');
      game.loadLesson('1-1');
      game.startQuiz([q, q, q, q]);

      for (var i = 0; i < 4; i++) {
        expect(game.submitAnswer(const QuizAnswer.choice([0]), q), isFalse);
      }
      expect(game.hearts, 3);
      expect(game.showFailure, isFalse);
      expect(game.canStartLesson, isTrue);
    });
  });

  Future<void> pumpUi(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  group('LearnScreen quiz layout & immediate heart deduction UX', () {
    testWidgets(
      'top-aligns short fillBlank question and stretches prompt card full width on 1000x800',
      (tester) async {
        AppI18n.set(DisplayLang.zh);
        final game = await buildState();
        expect(game.loadLesson('1-2'), isTrue);
        game.startQuiz([
          QuizQuestion(
            question: '萬子有多少種不同的牌？',
            options: const ['4', '7', '9', '13'],
            correctIndex: 2,
            type: QuizType.fillBlank,
            acceptedAnswers: const ['9', '九'],
            explanation: '萬子編號從 1 至 9，共有 9 種牌。',
          ),
        ]);

        await tester.binding.setSurfaceSize(const Size(1000, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: game,
            child: const MaterialApp(home: LearnScreen()),
          ),
        );
        await pumpUi(tester);

        expect(tester.takeException(), isNull);
        expect(find.text('填空題'), findsOneWidget);
        expect(find.text('萬子有多少種不同的牌？'), findsOneWidget);

        final promptFinder = find.byKey(const Key('quiz_prompt_card'));
        expect(promptFinder, findsOneWidget);

        final rect = tester.getRect(promptFinder);
        // Must sit cleanly near the top (no ~250px+ centered blank void).
        expect(
          rect.top,
          lessThan(180.0),
          reason: 'Prompt card should start near the top, got top=${rect.top}',
        );
        // Must stretch across the full 640px constrained column minus 40px padding.
        expect(
          rect.width,
          greaterThanOrEqualTo(580.0),
          reason:
              'Prompt card should stretch full width, got width=${rect.width}',
        );
      },
    );

    testWidgets(
      'wrong answer immediately drops hearts on tap, shows -1 badge & tile explanation, and hits failure at 0',
      (tester) async {
        final game = await buildState();
        final questions = [
          _singleChoiceQ('Q1', explanation: '{{m3}} is 3 of Characters.'),
          _singleChoiceQ('Q2', explanation: 'Second explanation.'),
          _singleChoiceQ('Q3', explanation: 'Third explanation.'),
          _singleChoiceQ('Q4', explanation: 'Fourth explanation.'),
        ];
        expect(game.loadLesson('1-1'), isTrue);
        game.startQuiz(questions);

        await tester.binding.setSurfaceSize(const Size(1000, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: game,
            child: const MaterialApp(home: LearnScreen()),
          ),
        );
        await pumpUi(tester);

        expect(game.hearts, 3);

        // Wrong #1
        await tester.tap(find.text('Wrong A'));
        await tester.pump();
        await tester.tap(find.text('Submit Answer'));
        // Single pump — heart MUST drop immediately with ZERO delay!
        await tester.pump();
        expect(game.hearts, 2);
        await tester.pump(const Duration(milliseconds: 250));

        // Feedback drawer shows -1 heart pill and renders {{m3}} as MahjongTile.
        expect(
          find.byKey(const Key('feedback_heart_loss_badge')),
          findsOneWidget,
        );
        expect(find.byType(MahjongTile), findsOneWidget);
        expect(find.textContaining('{{m3}}'), findsNothing);

        // Advance to Q2
        await tester.tap(find.byKey(const Key('quiz_continue_button')));
        await pumpUi(tester);
        expect(game.currentQuestionIndex, 1);

        // Wrong #2 (2 -> 1)
        await tester.tap(find.text('Wrong A'));
        await tester.pump();
        await tester.tap(find.text('Submit Answer'));
        await tester.pump();
        expect(game.hearts, 1);
        await pumpUi(tester);
        await tester.tap(find.byKey(const Key('quiz_continue_button')));
        await pumpUi(tester);
        expect(game.currentQuestionIndex, 2);

        // Wrong #3 (1 -> 0) -> triggers failure view on Continue
        await tester.tap(find.text('Wrong A'));
        await tester.pump();
        await tester.tap(find.text('Submit Answer'));
        await tester.pump();
        expect(game.hearts, 0);
        await pumpUi(tester);
        await tester.tap(find.byKey(const Key('quiz_continue_button')));
        await pumpUi(tester);

        expect(game.showFailure, isTrue);
        expect(
          find.byKey(const Key('out_of_hearts_failure_view')),
          findsOneWidget,
        );
        expect(find.text('Out of Hearts!'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'blocks tapping a lesson card when hearts == 0 and shows Out-of-Hearts sheet',
      (tester) async {
        final game = await buildState();
        game.loseHeart();
        game.loseHeart();
        game.loseHeart();
        expect(game.hearts, 0);
        expect(game.canStartLesson, isFalse);

        await tester.binding.setSurfaceSize(const Size(1000, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: game,
            child: const MaterialApp(home: LearnScreen()),
          ),
        );
        await pumpUi(tester);

        // Open Stage 1 and tap Lesson 1-1 while at 0 hearts.
        await tester.tap(find.text(game.stages.first.localizedTitle));
        await pumpUi(tester);
        final firstLesson = game.allLessons.firstWhere(
          (l) => l.stageId == game.stages.first.id,
        );
        await tester.tap(find.text(firstLesson.localizedTitle));
        await pumpUi(tester);

        expect(game.currentLessonId, isNull);
        expect(find.text('No Hearts Left'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'displays streak flame combo badge after 2 consecutive correct answers',
      (tester) async {
        final game = await buildState();
        final questions = [
          _singleChoiceQ('Q1'),
          _singleChoiceQ('Q2'),
          _singleChoiceQ('Q3'),
        ];
        expect(game.loadLesson('1-1'), isTrue);
        game.startQuiz(questions);

        await tester.binding.setSurfaceSize(const Size(1000, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: game,
            child: const MaterialApp(home: LearnScreen()),
          ),
        );
        await pumpUi(tester);

        expect(find.byKey(const Key('quiz_streak_badge')), findsNothing);

        // Correct #1
        await tester.tap(find.text('Correct B'));
        await tester.pump();
        await tester.tap(find.text('Submit Answer'));
        await pumpUi(tester);
        await tester.tap(find.byKey(const Key('quiz_continue_button')));
        await pumpUi(tester);

        // Correct #2 -> streak reaches 2x immediately!
        await tester.tap(find.text('Correct B'));
        await tester.pump();
        await tester.tap(find.text('Submit Answer'));
        await pumpUi(tester);

        expect(find.byKey(const Key('quiz_streak_badge')), findsOneWidget);
        expect(find.text('2x'), findsOneWidget);
      },
    );
  });

  group('MatchingInput & ChoiceInput MahjongTile graphic rendering', () {
    testWidgets(
      'MatchingInput renders MahjongTile graphics for bare tile codes (m1, p1, s1, east) with zero raw ASCII text',
      (tester) async {
        final q = QuizQuestion(
          question: 'Match each tile to its suit.',
          options: const [],
          correctIndex: 0,
          type: QuizType.matching,
          pairs: const [
            QuestionPair(left: 'm1', right: 'Characters (Wan)'),
            QuestionPair(left: 'p1', right: 'Circles (Tong)'),
            QuestionPair(left: 's1', right: 'Bamboo (Suo)'),
            QuestionPair(left: 'east', right: 'Wind'),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: buildQuestionInput(
                  question: q,
                  config: _matchingConfig(q),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final tiles = tester
            .widgetList<MahjongTile>(find.byType(MahjongTile))
            .map((t) => t.tileId)
            .toList();
        expect(tiles, equals(['m1', 'p1', 's1', 'east']));

        // Zero raw internal tile codes rendered as visible Text widgets.
        expect(find.text('m1'), findsNothing);
        expect(find.text('p1'), findsNothing);
        expect(find.text('s1'), findsNothing);
        expect(find.text('east'), findsNothing);
      },
    );

    testWidgets(
      'MatchingInput renders MahjongTile graphics for {{tileId}} markers and multi-tile runs',
      (tester) async {
        final q = QuizQuestion(
          question: 'Match each tile pattern.',
          options: const [],
          correctIndex: 0,
          type: QuizType.matching,
          pairs: const [
            QuestionPair(left: '{{m1}}', right: 'One of Characters'),
            QuestionPair(left: '{{f_spring}}', right: 'Spring Flower'),
            QuestionPair(left: '{{s3}}{{s4}}{{s5}}', right: 'Valid Sequence'),
            QuestionPair(left: 'East', right: 'Seat 1'),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: buildQuestionInput(
                  question: q,
                  config: _matchingConfig(q),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final tiles = tester
            .widgetList<MahjongTile>(find.byType(MahjongTile))
            .map((t) => t.tileId)
            .toList();
        expect(tiles, equals(['m1', 'f_spring', 's3', 's4', 's5']));
        expect(find.text('{{m1}}'), findsNothing);
        expect(find.text('{{f_spring}}'), findsNothing);
        // Capitalized English prose word 'East' stays readable text.
        expect(find.text('East'), findsOneWidget);
      },
    );

    testWidgets(
      'ChoiceInput renders MahjongTile widgets for {{tileId}} and bare tile options',
      (tester) async {
        final q = QuizQuestion(
          question: 'Select all Characters.',
          options: const ['{{m1}}', '{{p1}}', 'm5'],
          correctIndex: 0,
          correctIndexes: const [0, 2],
          type: QuizType.multiChoice,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: buildQuestionInput(
                  question: q,
                  config: _matchingConfig(q),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final tiles = tester
            .widgetList<MahjongTile>(find.byType(MahjongTile))
            .map((t) => t.tileId)
            .toList();
        expect(tiles, equals(['m1', 'p1', 'm5']));
        expect(find.text('m5'), findsNothing);
        expect(find.text('{{m1}}'), findsNothing);
      },
    );

    testWidgets(
      'closing lesson during wrong-answer feedback preserves heart loss and 0-heart free review opens cleanly',
      (tester) async {
        final game = await buildState();
        expect(game.loadLesson('1-1'), isTrue);
        final q = game.currentQuestions.firstWhere(
          (item) => item.type == QuizType.singleChoice,
        );
        game.startQuiz([q, q, q]);

        await tester.binding.setSurfaceSize(const Size(1000, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: game,
            child: const MaterialApp(home: LearnScreen()),
          ),
        );
        await pumpUi(tester);

        final wrongIdx = q.correctIndex == 0 ? 1 : 0;
        await tester.tap(find.text(q.options[wrongIdx]));
        await tester.pump();
        await tester.tap(find.text('Submit Answer'));
        await tester.pump();
        expect(game.hearts, 2);

        // User closes the lesson mid-feedback — deducted heart MUST stick!
        await tester.tap(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.byIcon(Icons.close_rounded),
          ),
        );
        await pumpUi(tester);
        expect(game.currentLessonId, isNull);
        expect(game.hearts, 2);

        // Drain remaining 2 hearts to 0 and launch Review Mistakes from 0 hearts.
        game.loseHeart();
        game.loseHeart();
        expect(game.hearts, 0);
        expect(game.wrongAnswerCount, greaterThanOrEqualTo(1));

        game.startWrongAnswerReview();
        await pumpUi(tester);
        expect(game.isReviewMode, isTrue);
        expect(game.hearts, 0);
        expect(find.text('Free Review'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'LearnScreen matching quiz with real tiles fits narrow 320x568 phone with zero overflow',
      (tester) async {
        final game = await buildState();
        expect(game.loadLesson('1-2'), isTrue);
        game.startQuiz([
          QuizQuestion(
            question: 'Match each tile to its suit.',
            options: const [],
            correctIndex: 0,
            type: QuizType.matching,
            pairs: const [
              QuestionPair(left: 'm1', right: 'Characters'),
              QuestionPair(left: 'p1', right: 'Circles'),
              QuestionPair(left: 's1', right: 'Bamboo'),
              QuestionPair(left: 'east', right: 'Wind'),
            ],
          ),
        ]);

        await tester.binding.setSurfaceSize(const Size(320, 568));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: game,
            child: const MaterialApp(home: LearnScreen()),
          ),
        );
        await pumpUi(tester);

        expect(find.byType(MahjongTile), findsNWidgets(4));
        expect(find.text('Matching'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
