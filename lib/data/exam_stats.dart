import '../core/grading/answer_codes.dart';
import '../core/grading/grader.dart';
import 'models/exam.dart';
import 'models/student_result.dart';

class ExamStats {
  ExamStats._({
    required this.count,
    required this.average,
    required this.highest,
    required this.lowest,
    required this.maxScore,
    required this.passCount,
    required this.questionCorrectRate,
    required this.optionCounts,
    required this.blankCounts,
    required this.multipleCounts,
    required this.distribution,
  });

  final int count;
  final double average;
  final double highest;
  final double lowest;
  final double maxScore;
  final int passCount;

  double get passRate => count == 0 ? 0 : passCount / count * 100;

  /// Fraction of students who answered each question correctly (null if ungraded).
  final List<double?> questionCorrectRate;

  /// How many students chose each option, per question.
  final List<List<int>> optionCounts;

  /// How many students left each question empty, or marked more than one option.
  final List<int> blankCounts;
  final List<int> multipleCounts;

  /// Students per ten-percent band: 0–9 %, 10–19 % … 90–100 %.
  final List<int> distribution;

  /// Graded questions, most-missed first (FEATURES.md §3.7).
  List<int> get mostMissed {
    final graded = [
      for (var q = 0; q < questionCorrectRate.length; q++)
        if (questionCorrectRate[q] != null) q,
    ];
    return graded..sort((a, b) {
      final c = questionCorrectRate[a]!.compareTo(questionCorrectRate[b]!);
      return c != 0 ? c : a.compareTo(b);
    });
  }

  /// Statistics over [results]. Question numbers mean different questions in
  /// different sets, so per-question figures need [setIndex] when the exam has
  /// sets: only that set's sheets are counted, against that set's key.
  factory ExamStats.of(Exam exam, List<StudentResult> results, {int? setIndex}) {
    if (setIndex != null) results = results.where((r) => r.setIndex == setIndex).toList();
    final keys = setIndex == null ? exam.keys : [exam.keys[setIndex]];
    final grades = [for (final r in results) exam.gradeResult(r)];
    final distribution = List<int>.filled(10, 0);
    for (final g in grades) {
      distribution[(g.percent.clamp(0, 100) / 10).floor().clamp(0, 9)]++;
    }
    final scores = [for (final g in grades) g.score];
    final n = exam.config.questionCount;
    final rates = <double?>[];
    final counts = <List<int>>[];
    final blanks = <int>[];
    final multiples = <int>[];
    for (var q = 0; q < n; q++) {
      final c = List<int>.filled(exam.config.optionCount, 0);
      var correct = 0, blank = 0, multiple = 0;
      for (var i = 0; i < results.length; i++) {
        final a = q < results[i].answers.length ? results[i].answers[q] : answerBlank;
        if (a >= 0 && a < c.length) c[a]++;
        if (a == answerBlank) blank++;
        if (a == answerMultiple) multiple++;
        if (grades[i].outcomes[q] == QuestionOutcome.correct) correct++;
      }
      counts.add(c);
      blanks.add(blank);
      multiples.add(multiple);
      final graded = keys.every((k) => keyIsSet(k[q]) && k[q] != keyCancelled);
      rates.add(!graded || results.isEmpty ? null : correct / results.length);
    }
    return ExamStats._(
      count: results.length,
      average: scores.isEmpty ? 0 : scores.reduce((a, b) => a + b) / scores.length,
      highest: scores.isEmpty ? 0 : scores.reduce((a, b) => a > b ? a : b),
      lowest: scores.isEmpty ? 0 : scores.reduce((a, b) => a < b ? a : b),
      maxScore: exam.maxScore,
      passCount: grades.where((g) => g.passed).length,
      questionCorrectRate: rates,
      optionCounts: counts,
      blankCounts: blanks,
      multipleCounts: multiples,
      distribution: distribution,
    );
  }
}

/// An average, short enough for a summary line: 27.9.
String formatAverage(double v) {
  final rounded = (v * 10).round() / 10;
  return rounded.toStringAsFixed(rounded == rounded.roundToDouble() ? 0 : 1);
}

String formatScore(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
