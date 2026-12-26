import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/grading/answer_codes.dart';
import '../../core/grading/grader.dart';
import '../theme/app_theme.dart';
import 'bubble_row.dart';
import 'common.dart';

/// A student's answers, one row per question, marked against the key.
/// Tap a bubble to correct a reading; tap it again to clear it.
class AnswerGrid extends StatelessWidget {
  const AnswerGrid({
    super.key,
    required this.optionCount,
    required this.answers,
    required this.answerKey,
    required this.outcomes,
    required this.onChanged,
    this.flagged = const {},
    this.padding = EdgeInsets.zero,
  });

  final int optionCount;

  /// Option per question, or answerBlank / answerMultiple.
  final List<int> answers;

  /// Key bitmasks (answer_codes.dart).
  final List<int> answerKey;
  final List<QuestionOutcome> outcomes;
  final Set<int> flagged;
  final void Function(int question, int answer) onChanged;
  final EdgeInsets padding;

  BubbleLook _look(int q, int o) {
    if (answers[q] == o) {
      return switch (outcomes[q]) {
        QuestionOutcome.correct => BubbleLook.correct,
        QuestionOutcome.wrong => BubbleLook.wrong,
        _ => BubbleLook.chosen,
      };
    }
    return keyAccepts(answerKey[q], o) && outcomes[q] != QuestionOutcome.correct ? BubbleLook.missed : BubbleLook.empty;
  }

  @override
  Widget build(BuildContext context) => ListView.builder(
    padding: padding,
    itemCount: answers.length,
    itemBuilder: (context, q) => BubbleRow(
      number: q + 1,
      looks: [for (var o = 0; o < optionCount; o++) _look(q, o)],
      highlight: flagged.contains(q),
      onTap: (o) => onChanged(q, answers[q] == o ? answerBlank : o),
      trailing: _mark(context, q),
    ),
  );

  Widget _mark(BuildContext context, int q) {
    final c = context.colors;
    final l = context.l;
    if (flagged.contains(q)) {
      return Text(
        answers[q] == answerMultiple ? l.twoMarks : l.check,
        textAlign: TextAlign.right,
        style: context.text.labelMedium?.copyWith(color: c.ochre),
      );
    }
    final (icon, color, label) = switch (outcomes[q]) {
      QuestionOutcome.correct => (Symbols.check, c.correct, l.correct),
      QuestionOutcome.wrong => (Symbols.close, c.redPen, l.wrong),
      QuestionOutcome.blank => (Symbols.remove, c.graphite, l.blank),
      QuestionOutcome.multiple => (null, c.redPen, l.twoMarks),
      QuestionOutcome.cancelled => (null, c.textMuted, l.cancelled),
      QuestionOutcome.ungraded => (null, c.textMuted, l.noKey),
    };
    return Align(
      alignment: Alignment.centerRight,
      widthFactor: 1,
      child: icon == null
          ? Text(label, style: context.text.labelMedium?.copyWith(color: color))
          : Icon(icon, size: 22, color: color, semanticLabel: label),
    );
  }
}
