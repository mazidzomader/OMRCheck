import 'package:material_ui/material_ui.dart';

import '../../core/grading/answer_codes.dart';
import '../../core/grading/grader.dart';
import '../../core/omr/sheet_config.dart';
import '../theme/app_theme.dart';

/// One row per question with tappable option circles.
///
/// Used for editing the answer key and for correcting a student's answers.
/// When [outcomes] is given, rows are tinted by result; [flagged] rows get a
/// "check" badge; [keyForHint] outlines the right answer on wrong rows.
class AnswerGrid extends StatelessWidget {
  const AnswerGrid({
    super.key,
    required this.optionCount,
    required this.values,
    required this.onChanged,
    this.outcomes,
    this.flagged = const {},
    this.keyForHint,
    this.multipleValue,
    this.shrinkWrap = true,
  });

  final int optionCount;

  /// Selected option per question, negative = none.
  final List<int> values;
  final void Function(int question, int value)? onChanged;
  final List<QuestionOutcome>? outcomes;
  final Set<int> flagged;
  final List<int>? keyForHint;

  /// [keyForHint] entries are key bitmasks (answer_codes.dart).
  /// Value representing "multiple marked" (rendered with a warning).
  final int? multipleValue;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      itemCount: values.length,
      itemExtent: 52,
      itemBuilder: (context, q) => _row(context, q),
    );
  }

  Widget _row(BuildContext context, int q) {
    final t = Theme.of(context);
    final s = context.status;
    final outcome = outcomes?[q];
    final isFlagged = flagged.contains(q);
    final isMultiple = multipleValue != null && values[q] == multipleValue;
    final rowColor = switch (outcome) {
      QuestionOutcome.correct => s.correct,
      QuestionOutcome.wrong => s.wrong,
      QuestionOutcome.multiple => s.review,
      _ => null,
    };
    return Container(
      decoration: BoxDecoration(
        color: isFlagged ? s.review.withValues(alpha: 0.10) : null,
        border: Border(bottom: BorderSide(color: t.colorScheme.outlineVariant.withValues(alpha: 0.5))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Text(
              '${q + 1}',
              textAlign: TextAlign.right,
              style: t.textTheme.titleSmall?.copyWith(
                color: rowColor ?? t.colorScheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 12),
          for (var o = 0; o < optionCount; o++) _option(context, q, o, isMultiple),
          const Spacer(),
          if (isMultiple) Icon(Icons.warning_amber_rounded, size: 20, color: s.review),
          if (isFlagged && !isMultiple) Icon(Icons.help_outline, size: 20, color: s.review),
          if (outcome == QuestionOutcome.correct) Icon(Icons.check_circle, size: 20, color: s.correct),
          if (outcome == QuestionOutcome.wrong) Icon(Icons.cancel, size: 20, color: s.wrong),
        ],
      ),
    );
  }

  Widget _option(BuildContext context, int q, int o, bool isMultiple) {
    final t = Theme.of(context);
    final s = context.status;
    final selected = values[q] == o;
    final isKeyHint = keyForHint != null && keyAccepts(keyForHint![q], o) && !selected;
    final outcome = outcomes?[q];
    final fill = !selected
        ? Colors.transparent
        : switch (outcome) {
            QuestionOutcome.correct => s.correct,
            QuestionOutcome.wrong => s.wrong,
            _ => t.colorScheme.primary,
          };
    final border = isKeyHint ? s.correct : (selected ? fill : t.colorScheme.outline);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: InkResponse(
        radius: 24,
        onTap: onChanged == null ? null : () => onChanged!(q, selected ? -1 : o),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fill,
            border: Border.all(color: border, width: isKeyHint ? 2.5 : 1.5),
          ),
          child: Text(
            optionLabels[o],
            style: t.textTheme.labelLarge?.copyWith(
              color: selected ? t.colorScheme.onPrimary : (isKeyHint ? s.correct : t.colorScheme.onSurface),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
