import 'answer_codes.dart';

/// How an exam awards marks.
class MarkingScheme {
  const MarkingScheme({this.marksPerCorrect = 1, this.negativeMark = 0});

  final double marksPerCorrect;

  /// Marks deducted for each wrong (or multiple-marked) answer, e.g. 0.25.
  final double negativeMark;
}

enum QuestionOutcome { correct, wrong, blank, multiple, ungraded }

class GradeSummary {
  const GradeSummary({
    required this.outcomes,
    required this.correct,
    required this.wrong,
    required this.blank,
    required this.multiple,
    required this.score,
    required this.maxScore,
  });

  final List<QuestionOutcome> outcomes;
  final int correct;
  final int wrong;
  final int blank;
  final int multiple;
  final double score;
  final double maxScore;

  double get percent => maxScore <= 0 ? 0 : (score / maxScore * 100);
}

/// Grades [answers] against [key]. Multiple marks count as wrong (and take the
/// negative mark), as on board and admission exams.
GradeSummary grade(List<int> answers, List<int> key, MarkingScheme scheme) {
  final outcomes = <QuestionOutcome>[];
  var correct = 0, wrong = 0, blank = 0, multiple = 0, graded = 0;
  for (var i = 0; i < key.length; i++) {
    final k = key[i];
    final a = i < answers.length ? answers[i] : answerBlank;
    if (k == keyUnset) {
      outcomes.add(QuestionOutcome.ungraded);
      continue;
    }
    graded++;
    if (a == answerBlank) {
      blank++;
      outcomes.add(QuestionOutcome.blank);
    } else if (a == answerMultiple) {
      multiple++;
      outcomes.add(QuestionOutcome.multiple);
    } else if (a == k) {
      correct++;
      outcomes.add(QuestionOutcome.correct);
    } else {
      wrong++;
      outcomes.add(QuestionOutcome.wrong);
    }
  }
  final score = correct * scheme.marksPerCorrect - (wrong + multiple) * scheme.negativeMark;
  return GradeSummary(
    outcomes: outcomes,
    correct: correct,
    wrong: wrong,
    blank: blank,
    multiple: multiple,
    score: score,
    maxScore: graded * scheme.marksPerCorrect,
  );
}
