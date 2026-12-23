import 'package:flutter/material.dart';

import '../../models/mahjong_data.dart';
import '../../services/app_i18n.dart';
import '../../theme/ludi_theme.dart';
import '../mahjong_tile.dart';
import 'tile_markers.dart';

String _bi(String en, String zh) => AppI18n.current == DisplayLang.zh ? zh : en;

/// Everything a question widget needs from the screen: the current answer
/// state plus the callbacks that change it. Widgets stay stateless (except
/// where a text controller is unavoidable) so one submit path serves every
/// question type.
class QuestionInputConfig {
  /// Selected option indices (choice and tile-selection questions).
  final Set<int> selected;

  /// Current drag order of tiles (tile-ordering questions).
  final List<String> orderingTiles;

  /// Free text typed so far (fill-in-the-blank questions).
  final String answerText;

  /// Left item -> right item connected so far (matching questions).
  final Map<String, String> matches;

  /// True once the answer has been submitted and feedback is on screen.
  final bool feedbackActive;

  /// Whether the submitted answer was correct. Null while unanswered.
  final bool? feedbackCorrect;

  /// Index of the option currently pressed, for the press animation.
  final int? pressedOption;

  final ValueChanged<int> onOptionTap;
  final ValueChanged<int?> onPressedOption;
  final void Function(int oldIndex, int newIndex) onReorder;
  final ValueChanged<String> onTextChanged;
  final void Function(String left, String right) onMatch;
  final VoidCallback onSubmit;

  const QuestionInputConfig({
    required this.selected,
    required this.orderingTiles,
    required this.answerText,
    required this.matches,
    required this.feedbackActive,
    required this.feedbackCorrect,
    required this.pressedOption,
    required this.onOptionTap,
    required this.onPressedOption,
    required this.onReorder,
    required this.onTextChanged,
    required this.onMatch,
    required this.onSubmit,
  });
}

/// The shared contract of every question type's input area: it knows its
/// question, the answer state, and whether the answer is ready to submit.
abstract class QuestionInput {
  QuizQuestion get question;
  QuestionInputConfig get config;

  /// Whether the submit button should be enabled.
  bool get canSubmit;
}

/// Builds the input area for [question]'s type. The single place that maps a
/// [QuizType] to a widget, so adding a type means adding one line here.
Widget buildQuestionInput({
  required QuizQuestion question,
  required QuestionInputConfig config,
}) {
  switch (question.type) {
    case QuizType.tileOrdering:
      return TileOrderingInput(question: question, config: config);
    case QuizType.tileSelection:
      return ChoiceInput(question: question, config: config, showTiles: true);
    case QuizType.fillBlank:
      return FillBlankInput(question: question, config: config);
    case QuizType.matching:
      return MatchingInput(question: question, config: config);
    case QuizType.multiChoice:
      return ChoiceInput(question: question, config: config, multiSelect: true);
    case QuizType.singleChoice:
      return ChoiceInput(question: question, config: config);
  }
}

/// Options list shared by single choice, multi choice and tile selection.
class ChoiceInput extends StatelessWidget implements QuestionInput {
  @override
  final QuizQuestion question;
  @override
  final QuestionInputConfig config;

  /// Multi-select questions toggle options instead of replacing the choice.
  final bool multiSelect;

  /// Tile-selection questions render each option as a mahjong tile.
  final bool showTiles;

  const ChoiceInput({
    super.key,
    required this.question,
    required this.config,
    this.multiSelect = false,
    this.showTiles = false,
  });

  @override
  bool get canSubmit => config.selected.isNotEmpty && !config.feedbackActive;

  @override
  Widget build(BuildContext context) {
    final correctIndexes = question.allCorrectIndexes.toSet();

    return Column(
      children: [
        ...question.options.asMap().entries.map((entry) {
          final idx = entry.key;
          final option = entry.value;
          final isSelected = config.selected.contains(idx);
          final feedback = config.feedbackActive;
          final correct = config.feedbackCorrect;
          final isCorrectOption = correctIndexes.contains(idx);
          final isWrongSelected = feedback && isSelected && correct == false;
          final isPressed = config.pressedOption == idx && !feedback;

          Color bgColor;
          Color borderColor;
          Color lipColor;
          if (feedback) {
            if (isSelected && correct == true) {
              bgColor = LudiColors.jadeTint;
              borderColor = LudiColors.jade;
              lipColor = LudiColors.jadeLip;
            } else if (isWrongSelected) {
              bgColor = LudiColors.coralTint;
              borderColor = LudiColors.coral;
              lipColor = LudiColors.coralLip;
            } else if (isCorrectOption && correct == false) {
              bgColor = LudiColors.jadeTint;
              borderColor = LudiColors.jade;
              lipColor = LudiColors.jadeLip;
            } else {
              bgColor = LudiColors.ivoryElevated;
              borderColor = LudiColors.warmBorder;
              lipColor = LudiColors.warmBorder;
            }
          } else {
            bgColor = isSelected ? LudiColors.jadeTint : LudiColors.ivoryElevated;
            borderColor = isSelected ? LudiColors.jade : LudiColors.warmBorder;
            lipColor = isSelected
                ? LudiColors.jadeBorder
                : LudiColors.warmBorderStrong;
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: GestureDetector(
              onTapDown: feedback ? null : (_) => config.onPressedOption(idx),
              onTapUp: feedback ? null : (_) => config.onPressedOption(null),
              onTapCancel: () => config.onPressedOption(null),
              onTap: feedback ? null : () => config.onOptionTap(idx),
              child: AnimatedPadding(
                duration: const Duration(milliseconds: 70),
                curve: Curves.easeOut,
                padding: EdgeInsets.only(top: isPressed ? 2.5 : 0),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: lipColor,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  padding: EdgeInsets.only(bottom: isPressed ? 0 : 2.5),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: showTiles ? 12 : 15,
                    ),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: borderColor,
                        width: isSelected || feedback ? 1.8 : 1.25,
                      ),
                    ),
                    child: showTiles
                        ? Row(
                            children: [
                              _SelectionMark(
                                isSelected: isSelected,
                                multiSelect: multiSelect,
                                isWrong: isWrongSelected,
                              ),
                              const SizedBox(width: 14),
                              MahjongTile(tileId: option, size: 48),
                              const Spacer(),
                              if (feedback && isCorrectOption)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: LudiColors.jade,
                                  size: 22,
                                ),
                              if (isWrongSelected)
                                const Icon(
                                  Icons.cancel_rounded,
                                  color: LudiColors.coral,
                                  size: 22,
                                ),
                            ],
                          )
                        : _buildChoiceContentRow(
                            option: option,
                            isSelected: isSelected,
                            multiSelect: multiSelect,
                            isWrongSelected: isWrongSelected,
                            isCorrectOption: isCorrectOption,
                            feedback: feedback,
                          ),
                  ),
                ),
              ),
            ),
          );
        }),
        if (!config.feedbackActive) ...[
          const SizedBox(height: 10),
          SubmitButton(
            label: _bi('Submit Answer', '提交答案'),
            onPressed: canSubmit ? config.onSubmit : null,
          ),
        ],
      ],
    );
  }

  Widget _buildChoiceContentRow({
    required String option,
    required bool isSelected,
    required bool multiSelect,
    required bool isWrongSelected,
    required bool isCorrectOption,
    required bool feedback,
  }) {
    final pureTiles = extractOnlyTileCodes(option);
    return Row(
      children: [
        _SelectionMark(
          isSelected: isSelected,
          multiSelect: multiSelect,
          isWrong: isWrongSelected,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: pureTiles != null
              ? Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final code in pureTiles)
                      MahjongTile(
                        tileId: code,
                        size: pureTiles.length == 1 ? 44 : 36,
                      ),
                  ],
                )
              : Text.rich(
                  TextSpan(
                    children: parseTileMarkers(
                      option,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: feedback && !isSelected && !isCorrectOption
                          ? LudiColors.inkMuted
                          : isWrongSelected
                          ? LudiColors.coralText
                          : LudiColors.ink,
                    ),
                  ),
                ),
        ),
        if (feedback && isCorrectOption)
          const Icon(
            Icons.check_circle_rounded,
            color: LudiColors.jade,
            size: 22,
          ),
        if (isWrongSelected)
          const Icon(
            Icons.cancel_rounded,
            color: LudiColors.coral,
            size: 22,
          ),
      ],
    );
  }
}

/// Tick / radio circle shown before each option.
class _SelectionMark extends StatelessWidget {
  final bool isSelected;
  final bool multiSelect;
  final bool isWrong;

  const _SelectionMark({
    required this.isSelected,
    required this.multiSelect,
    this.isWrong = false,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = isWrong ? LudiColors.coral : LudiColors.jade;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: multiSelect ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: multiSelect ? BorderRadius.circular(6) : null,
        color: isSelected ? activeColor : Colors.transparent,
        border: Border.all(
          color: isSelected ? activeColor : LudiColors.warmBorderStrong,
          width: 2,
        ),
      ),
      child: isSelected
          ? Icon(
              isWrong ? Icons.close_rounded : Icons.check_rounded,
              color: Colors.white,
              size: 14,
            )
          : null,
    );
  }
}

/// Tactile 3D Jade submit button used by every question type.
class SubmitButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const SubmitButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Ludi3DButton(
      label: label,
      onPressed: onPressed,
      height: 50,
      fontSize: 15.5,
      borderRadius: 15,
    );
  }
}

/// Drag the tiles into the right order.
class TileOrderingInput extends StatelessWidget implements QuestionInput {
  @override
  final QuizQuestion question;
  @override
  final QuestionInputConfig config;

  const TileOrderingInput({
    super.key,
    required this.question,
    required this.config,
  });

  @override
  bool get canSubmit => !config.feedbackActive && config.orderingTiles.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final tiles = config.orderingTiles;
    final tileSize = tiles.length <= 3
        ? 86.0
        : tiles.length <= 4
        ? 78.0
        : 70.0;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: LudiColors.goldTint,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: LudiColors.goldBorder),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.drag_indicator_rounded,
                color: LudiColors.gold,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppI18n.t('quiz.tileOrdering.instruction'),
                  style: ludiFont(
                    fontSize: 13,
                    color: LudiColors.goldText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: LudiColors.ivorySurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: LudiColors.warmBorder, width: 1.5),
          ),
          child: config.feedbackActive
              ? _OrderingResult(question: question, userOrder: tiles)
              : ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: tiles.length,
                  onReorderItem: config.onReorder,
                  proxyDecorator: (child, index, animation) {
                    return AnimatedBuilder(
                      animation: animation,
                      builder: (context, child) {
                        final scale = 1.0 + (animation.value * 0.06);
                        return Transform.scale(
                          scale: scale,
                          child: Material(
                            elevation: 6,
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.transparent,
                            shadowColor: Colors.black26,
                            child: child,
                          ),
                        );
                      },
                      child: child,
                    );
                  },
                  buildDefaultDragHandles: true,
                  itemBuilder: (context, index) {
                    final tile = tiles[index];
                    return Container(
                      key: Key('tile_$tile'),
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: LudiColors.ivoryElevated,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: LudiColors.warmBorder),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: LudiColors.jade,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text(
                                '${index + 1}',
                                style: ludiFont(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          MahjongTile(tileId: tile, size: tileSize),
                        ],
                      ),
                    );
                  },
                ),
        ),
        if (!config.feedbackActive) ...[
          const SizedBox(height: 16),
          SubmitButton(
            label: AppI18n.t('quiz.tileOrdering.submit'),
            onPressed: config.onSubmit,
          ),
        ],
      ],
    );
  }
}

/// Shows the user's order against the correct one after submitting.
class _OrderingResult extends StatelessWidget {
  final QuizQuestion question;
  final List<String> userOrder;

  const _OrderingResult({required this.question, required this.userOrder});

  @override
  Widget build(BuildContext context) {
    final correctOrder = question.tiles ?? const <String>[];

    return Column(
      children: List.generate(userOrder.length, (index) {
        final userTile = userOrder[index];
        final correctTile = correctOrder.length > index
            ? correctOrder[index]
            : '';
        final isCorrect = userTile == correctTile;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isCorrect ? LudiColors.jadeTint : LudiColors.coralTint,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isCorrect ? LudiColors.jade : LudiColors.coral,
              width: 1.8,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isCorrect ? LudiColors.jade : LudiColors.coral,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: ludiFont(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              MahjongTile(tileId: userTile, size: 70, isCorrect: isCorrect),
              if (!isCorrect) ...[
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: LudiColors.inkSecondary,
                ),
                const SizedBox(width: 8),
                MahjongTile(tileId: correctTile, size: 70, isCorrect: true),
              ],
              const SizedBox(width: 10),
              Icon(
                isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: isCorrect ? LudiColors.jade : LudiColors.coral,
                size: 22,
              ),
            ],
          ),
        );
      }),
    );
  }
}

/// Type the answer into a text field; comparison ignores case and spacing.
class FillBlankInput extends StatefulWidget implements QuestionInput {
  @override
  final QuizQuestion question;
  @override
  final QuestionInputConfig config;

  const FillBlankInput({
    super.key,
    required this.question,
    required this.config,
  });

  @override
  bool get canSubmit =>
      !config.feedbackActive && config.answerText.trim().isNotEmpty;

  @override
  State<FillBlankInput> createState() => _FillBlankInputState();
}

class _FillBlankInputState extends State<FillBlankInput> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.config.answerText);
  }

  @override
  void didUpdateWidget(covariant FillBlankInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The screen clears the answer after each question; mirror that here
    // without fighting the user's cursor while they type.
    if (widget.config.answerText.isEmpty && _controller.text.isNotEmpty) {
      _controller.clear();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.config;
    final feedback = config.feedbackActive;
    final correct = config.feedbackCorrect;
    final accepted = widget.question.acceptedAnswers;
    final correctText = (accepted != null && accepted.isNotEmpty)
        ? accepted.first
        : (widget.question.correctIndex >= 0 &&
              widget.question.correctIndex < widget.question.options.length)
        ? widget.question.options[widget.question.correctIndex]
        : '';

    final feedbackBorderColor = correct == true
        ? LudiColors.jade
        : LudiColors.coral;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          enabled: !feedback,
          textInputAction: TextInputAction.done,
          onChanged: config.onTextChanged,
          onSubmitted: (_) {
            if (widget.canSubmit) config.onSubmit();
          },
          style: ludiFont(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: LudiColors.ink,
          ),
          decoration: InputDecoration(
            hintText: AppI18n.t('placement.typeAnswer'),
            hintStyle: ludiFont(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: LudiColors.inkMuted,
            ),
            filled: true,
            fillColor: feedback
                ? (correct == true ? LudiColors.jadeTint : LudiColors.coralTint)
                : LudiColors.ivoryElevated,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: feedback ? feedbackBorderColor : LudiColors.warmBorder,
                width: feedback ? 2 : 1.5,
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: feedback ? feedbackBorderColor : LudiColors.warmBorder,
                width: feedback ? 2 : 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: LudiColors.jade, width: 2),
            ),
          ),
        ),
        if (feedback && correct == false) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: LudiColors.jadeTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: LudiColors.jadeBorder),
            ),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: _bi('Correct answer: ', '正確答案：'),
                    style: ludiFont(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: LudiColors.jadeDeep,
                    ),
                  ),
                  ...parseTileMarkers(
                    correctText,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: LudiColors.ink,
                    tileSize: 24,
                  ),
                ],
              ),
            ),
          ),
        ],
        if (!feedback) ...[
          const SizedBox(height: 16),
          SubmitButton(
            label: _bi('Submit Answer', '提交答案'),
            onPressed: widget.canSubmit ? config.onSubmit : null,
          ),
        ],
      ],
    );
  }
}

/// Connect every left item with one right item.
class MatchingInput extends StatelessWidget implements QuestionInput {
  @override
  final QuizQuestion question;
  @override
  final QuestionInputConfig config;

  const MatchingInput({
    super.key,
    required this.question,
    required this.config,
  });

  List<String> get _rightItems {
    final seen = <String>[];
    for (final pair in question.pairs ?? const <QuestionPair>[]) {
      if (!seen.contains(pair.right)) seen.add(pair.right);
    }
    return seen;
  }

  @override
  bool get canSubmit {
    final pairs = question.pairs ?? const <QuestionPair>[];
    if (pairs.isEmpty || config.feedbackActive) return false;
    return pairs.every((p) => config.matches.containsKey(p.left));
  }

  Widget _buildLeftVisual(String raw) {
    final pureTiles = extractOnlyTileCodes(raw);
    if (pureTiles != null) {
      final tileSize = pureTiles.length == 1
          ? 42.0
          : pureTiles.length == 2
          ? 38.0
          : 34.0;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: LudiColors.ivoryCanvas,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: LudiColors.warmBorder, width: 1.3),
        ),
        child: Wrap(
          spacing: 4,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final code in pureTiles)
              MahjongTile(tileId: code, size: tileSize),
          ],
        ),
      );
    }

    return Text.rich(
      TextSpan(
        children: parseTileMarkers(
          raw,
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: LudiColors.ink,
          tileSize: 32,
        ),
      ),
    );
  }

  Widget _buildRightChoiceContent({
    required String raw,
    required Color textColor,
    required bool selected,
    required bool showCorrect,
    required bool showWrong,
  }) {
    final pureTiles = extractOnlyTileCodes(raw);
    final Widget content = pureTiles != null
        ? Wrap(
            spacing: 3,
            runSpacing: 3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final code in pureTiles)
                MahjongTile(
                  tileId: code,
                  size: pureTiles.length == 1 ? 38 : 30,
                ),
            ],
          )
        : Text.rich(
            TextSpan(
              children: parseTileMarkers(
                raw,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: textColor,
                tileSize: 28,
              ),
            ),
          );

    if (!selected && !showCorrect && !showWrong) {
      return content;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          showWrong ? Icons.close_rounded : Icons.check_rounded,
          size: 15,
          color: showWrong ? LudiColors.coral : LudiColors.jade,
        ),
        const SizedBox(width: 5),
        Flexible(child: content),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pairs = question.pairs ?? const <QuestionPair>[];
    final rights = _rightItems;
    final feedback = config.feedbackActive;
    final pairedCount = pairs
        .where((p) => config.matches.containsKey(p.left))
        .length;
    final allPaired = pairs.isNotEmpty && pairedCount == pairs.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: allPaired ? LudiColors.jadeTint : LudiColors.goldTint,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: allPaired ? LudiColors.jadeBorder : LudiColors.goldBorder,
            ),
          ),
          child: Row(
            children: [
              Icon(
                allPaired
                    ? Icons.check_circle_rounded
                    : Icons.compare_arrows_rounded,
                color: allPaired ? LudiColors.jade : LudiColors.gold,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _bi(
                    'Match each item with its pair below.',
                    '點擊每行對應的配對項目。',
                  ),
                  style: ludiFont(
                    fontSize: 13,
                    color: allPaired ? LudiColors.jadeDeep : LudiColors.goldText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              LudiBadge(
                label: '$pairedCount / ${pairs.length}',
                backgroundColor: LudiColors.ivoryElevated,
                foregroundColor: allPaired
                    ? LudiColors.jadeDeep
                    : LudiColors.goldText,
                borderColor: allPaired
                    ? LudiColors.jadeBorder
                    : LudiColors.goldBorder,
                fontSize: 11.5,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...pairs.map((pair) {
          final chosen = config.matches[pair.left];
          final isPaired = chosen != null;
          final isRight =
              chosen != null &&
              chosen.toLowerCase() == pair.right.toLowerCase();

          final Color borderColor;
          final Color lipColor;
          if (feedback) {
            borderColor = isRight ? LudiColors.jade : LudiColors.coral;
            lipColor = isRight ? LudiColors.jadeLip : LudiColors.coralLip;
          } else if (isPaired) {
            borderColor = LudiColors.jade;
            lipColor = LudiColors.jadeBorder;
          } else {
            borderColor = LudiColors.warmBorder;
            lipColor = LudiColors.warmBorderStrong;
          }

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: lipColor,
              borderRadius: BorderRadius.circular(17),
              boxShadow: isPaired && !feedback
                  ? [
                      BoxShadow(
                        color: LudiColors.jade.withAlpha(24),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : LudiShadows.soft,
            ),
            padding: const EdgeInsets.only(bottom: 2.5),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: feedback
                    ? (isRight
                          ? LudiColors.jadeTint.withAlpha(110)
                          : LudiColors.coralTint.withAlpha(110))
                    : LudiColors.ivoryElevated,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: borderColor,
                  width: feedback || isPaired ? 1.8 : 1.25,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(child: _buildLeftVisual(pair.left)),
                      const Spacer(),
                      if (feedback)
                        Icon(
                          isRight
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          size: 22,
                          color: isRight ? LudiColors.jade : LudiColors.coral,
                        )
                      else if (isPaired)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: LudiColors.jadeTint,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: LudiColors.jadeBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 15,
                                color: LudiColors.jade,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _bi('Paired', '已配對'),
                                style: ludiFont(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: LudiColors.jadeDeep,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        const Icon(
                          Icons.radio_button_unchecked_rounded,
                          size: 18,
                          color: LudiColors.warmBorderStrong,
                        ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: rights.map((right) {
                      final selected = chosen == right;
                      final showCorrect =
                          feedback &&
                          right.toLowerCase() == pair.right.toLowerCase();
                      final showWrong = feedback && selected && !showCorrect;

                      final Color pillBg = showCorrect
                          ? LudiColors.jadeTint
                          : showWrong
                          ? LudiColors.coralTint
                          : selected
                          ? LudiColors.jadeTint
                          : LudiColors.ivoryCanvas;
                      final Color pillBorder = showCorrect
                          ? LudiColors.jade
                          : showWrong
                          ? LudiColors.coral
                          : selected
                          ? LudiColors.jade
                          : LudiColors.warmBorder;
                      final Color pillLip = showCorrect
                          ? LudiColors.jadeLip
                          : showWrong
                          ? LudiColors.coralLip
                          : selected
                          ? LudiColors.jadeBorder
                          : LudiColors.warmBorderStrong;
                      final Color pillText = showCorrect
                          ? LudiColors.jadeDeep
                          : showWrong
                          ? LudiColors.coralText
                          : selected
                          ? LudiColors.jadeDeep
                          : LudiColors.ink;

                      return GestureDetector(
                        onTap: feedback
                            ? null
                            : () => config.onMatch(pair.left, right),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          decoration: BoxDecoration(
                            color: pillLip,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: selected && !feedback
                                ? [
                                    BoxShadow(
                                      color: LudiColors.jade.withAlpha(42),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          padding: const EdgeInsets.only(bottom: 2),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: pillBg,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: pillBorder,
                                width: showCorrect || showWrong || selected
                                    ? 1.8
                                    : 1.2,
                              ),
                            ),
                            child: _buildRightChoiceContent(
                              raw: right,
                              textColor: pillText,
                              selected: selected,
                              showCorrect: showCorrect,
                              showWrong: showWrong,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          );
        }),
        if (!feedback) ...[
          const SizedBox(height: 6),
          SubmitButton(
            label: _bi('Submit Answer', '提交答案'),
            onPressed: canSubmit ? config.onSubmit : null,
          ),
        ],
      ],
    );
  }
}
