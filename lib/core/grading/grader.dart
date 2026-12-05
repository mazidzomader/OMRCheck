import 'answer_codes.dart';

/// A run of questions worth a different number of marks (section weights).
class Section {
  const Section({required this.name, required this.from, required this.to, required this.marks});

  final String name;

  /// First and last question, 1-based, inclusive.
  final int from;
  final int to;

  /// Marks for each correct answer in this section.
  final double marks;

  bool contains(int questionIndex) => questionIndex + 1 >= from && questionIndex + 1 <= to;

  Map<String, dynamic> toJson() => {'name': name, 'from': from, 'to': to, 'marks': marks};
  factory Section.fromJson(Map<String, dynamic> j) => Section(
    name: j['name'] as String? ?? '',
    from: j['from'] as int,
    to: j['to'] as int,
    marks: (j['marks'] as num).toDouble(),
  );
}

/// A grade band: percentages at or above [minPercent] get [label].
class GradeBand {
  const GradeBand(this.label, this.minPercent);
  final String label;
  final double minPercent;

  Map<String, dynamic> toJson() => {'label': label, 'min': minPercent};
  factory GradeBand.fromJson(Map<String, dynamic> j) =>
      GradeBand(j['label'] as String, (j['min'] as num).toDouble());
}

/// Provisional defaults (FEATURES.md §6 open decision 3, not yet confirmed by the user).
const List<GradeBand> defaultGradeBands = [
  GradeBand('A+', 80),
  GradeBand('A', 70),
  GradeBand('A-', 60),
  GradeBand('B', 50),
  GradeBand('C', 40),
  GradeBand('D', 33),
  GradeBand('F', 0),
];
const double defaultPassPercent = 33;

/// How an exam awards marks.
class MarkingScheme {
  const MarkingScheme({
    this.marksPerCorrect = 1,
    this.negativeMark = 0,
    this.sections = const [],
    this.gradeBands = defaultGradeBands,
    this.passPercent = defaultPassPercent,
  });

  /// Marks for a correct answer outside any section.
  final double marksPerCorrect;

  /// Marks deducted for each wrong (or multiple-marked) answer, e.g. 0.25.
  final double negativeMark;

  final List<Section> sections;
  final List<GradeBand> gradeBands;
  final double passPercent;

  double marksFor(int questionIndex) {
    for (final s in sections) {
      if (s.contains(questionIndex)) return s.marks;
    }
    return marksPerCorrect;
  }

  String gradeFor(double percent) {
    final bands = [...gradeBands]..sort((a, b) => b.minPercent.compareTo(a.minPercent));
    for (final b in bands) {
      if (percent >= b.minPercent) return b.label;
    }
    return bands.isEmpty ? '' : bands.last.label;
  }
}

enum QuestionOutcome { correct, wrong, blank, multiple, cancelled, ungraded }

class GradeSummary {
  const GradeSummary({
    required this.outcomes,
    required this.correct,
    required this.wrong,
    required this.blank,
    required this.multiple,
    required this.cancelled,
    required this.score,
    required this.maxScore,
    required this.grade,
    required this.passed,
  });

  final List<QuestionOutcome> outcomes;
  final int correct;
  final int wrong;
  final int blank;
  final int multiple;
  final int cancelled;
  final double score;
  final double maxScore;
  final String grade;
  final bool passed;

  double get percent => maxScore <= 0 ? 0 : (score / maxScore * 100);
}

/// Grades [answers] against [key] (bitmask entries, see answer_codes.dart).
///  * Multiple marks count as wrong and take the negative mark.
///  * A cancelled question gives everyone its full marks.
///  * Unset questions are not graded and don't count towards the maximum.
GradeSummary grade(List<int> answers, List<int> key, MarkingScheme scheme) {
  final outcomes = <QuestionOutcome>[];
  var correct = 0, wrong = 0, blank = 0, multiple = 0, cancelled = 0;
  var score = 0.0, maxScore = 0.0;
  for (var i = 0; i < key.length; i++) {
    final k = key[i];
    final a = i < answers.length ? answers[i] : answerBlank;
    final marks = scheme.marksFor(i);
    if (k == keyUnset) {
      outcomes.add(QuestionOutcome.ungraded);
      continue;
    }
    maxScore += marks;
    if (k == keyCancelled) {
      cancelled++;
      score += marks;
      outcomes.add(QuestionOutcome.cancelled);
    } else if (a == answerBlank) {
      blank++;
      outcomes.add(QuestionOutcome.blank);
    } else if (a == answerMultiple) {
      multiple++;
      score -= scheme.negativeMark;
      outcomes.add(QuestionOutcome.multiple);
    } else if (keyAccepts(k, a)) {
      correct++;
      score += marks;
      outcomes.add(QuestionOutcome.correct);
    } else {
      wrong++;
      score -= scheme.negativeMark;
      outcomes.add(QuestionOutcome.wrong);
    }
  }
  final percent = maxScore <= 0 ? 0.0 : score / maxScore * 100;
  return GradeSummary(
    outcomes: outcomes,
    correct: correct,
    wrong: wrong,
    blank: blank,
    multiple: multiple,
    cancelled: cancelled,
    score: score,
    maxScore: maxScore,
    grade: maxScore <= 0 ? '' : scheme.gradeFor(percent),
    passed: maxScore > 0 && percent >= scheme.passPercent,
  );
}
