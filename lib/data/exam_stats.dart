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

  factory ExamStats.of(Exam exam, List<StudentResult> results) {
    final grades = [for (final r in results) exam.gradeAnswers(r.answers, setIndex: r.setIndex)];
    final scores = [for (final g in grades) g.score];
    final n = exam.config.questionCount;
    final rates = <double?>[];
    final counts = <List<int>>[];
    for (var q = 0; q < n; q++) {
      final c = List<int>.filled(exam.config.optionCount, 0);
      var correct = 0;
      for (var i = 0; i < results.length; i++) {
        final a = q < results[i].answers.length ? results[i].answers[q] : answerBlank;
        if (a >= 0 && a < c.length) c[a]++;
        if (grades[i].outcomes[q] == QuestionOutcome.correct) correct++;
      }
      counts.add(c);
      final graded = exam.keys.every((k) => keyIsSet(k[q]) && k[q] != keyCancelled);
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
    );
  }
}

String formatScore(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
