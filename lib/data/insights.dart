import '../core/grading/answer_codes.dart';
import 'exam_stats.dart';
import 'models/exam.dart';
import 'models/student_result.dart';

/// Findings about how a class did, worked out on the device by plain rules
/// (FEATURES.md §3.7). The UI turns each one into a sentence, so the wording
/// follows the interface language and every number can be traced to the marks.
sealed class Insight {
  const Insight();
}

/// "32 sheets marked. The average is 61%, and 27 students passed."
class OverviewInsight extends Insight {
  const OverviewInsight({required this.count, required this.averagePercent, required this.passed});
  final int count;
  final int averagePercent;
  final int passed;
}

/// "Half of the class scored between 52% and 74%."
class MiddleHalfInsight extends Insight {
  const MiddleHalfInsight(this.low, this.high);
  final int low;
  final int high;
}

/// Students just under the pass mark, who need the least help to pass.
class NearPassInsight extends Insight {
  const NearPassInsight(this.count, this.withinPercent);
  final int count;
  final int withinPercent;
}

/// The strongest and weakest parts of the paper.
class SectionInsight extends Insight {
  const SectionInsight({
    required this.best,
    required this.bestPercent,
    required this.weakest,
    required this.weakestPercent,
  });
  final String best;
  final int bestPercent;
  final String weakest;
  final int weakestPercent;
}

/// Insights about question numbers belong to one set when the exam has sets.
sealed class QuestionInsight extends Insight {
  const QuestionInsight(this.setIndex);
  final int? setIndex;
}

/// Questions fewer than 40% got right, hardest first.
class HardQuestionsInsight extends QuestionInsight {
  const HardQuestionsInsight(super.setIndex, this.questions, this.total);

  /// 0-based, at most five.
  final List<int> questions;
  final int total;
}

/// Questions at least 90% got right.
class EasyQuestionsInsight extends QuestionInsight {
  const EasyQuestionsInsight(super.setIndex, this.count);
  final int count;
}

/// More students chose one wrong option than the right one: either a common
/// misunderstanding, or a mistake in the answer key.
class PopularWrongInsight extends QuestionInsight {
  const PopularWrongInsight(
    super.setIndex, {
    required this.question,
    required this.option,
    required this.percent,
    required this.key,
  });
  final int question;
  final int option;
  final int percent;
  final int key;
}

/// Questions many students left empty.
class BlankQuestionsInsight extends QuestionInsight {
  const BlankQuestionsInsight(super.setIndex, this.questions);
  final List<int> questions;
}

/// With fewer sheets than this, percentages say more about chance than teaching.
const int minSheetsForInsights = 5;

List<Insight> buildInsights(Exam exam, List<StudentResult> results) {
  if (results.length < minSheetsForInsights) return const [];
  final grades = [for (final r in results) exam.gradeResult(r)];
  if (grades.every((g) => g.maxScore <= 0)) return const [];
  final percents = [for (final g in grades) g.percent]..sort();
  final passed = grades.where((g) => g.passed).length;

  final out = <Insight>[
    OverviewInsight(
      count: results.length,
      averagePercent: (percents.reduce((a, b) => a + b) / percents.length).round(),
      passed: passed,
    ),
  ];

  final low = _quantile(percents, 0.25).round(), high = _quantile(percents, 0.75).round();
  if (results.length >= 10 && high > low) out.add(MiddleHalfInsight(low, high));

  const near = 5;
  final nearPass = grades
      .where((g) => !g.passed && g.percent >= exam.passPercent - near && exam.passPercent > near)
      .length;
  if (nearPass > 0) out.add(NearPassInsight(nearPass, near));

  final section = _sections(exam, results);
  if (section != null) out.add(section);

  if (exam.hasSets) {
    for (var s = 0; s < exam.keys.length; s++) {
      out.addAll(_questions(exam, results, s));
    }
  } else {
    out.addAll(_questions(exam, results, null));
  }
  return out;
}

Iterable<Insight> _questions(Exam exam, List<StudentResult> all, int? set) sync* {
  final stats = ExamStats.of(exam, all, setIndex: set);
  if (stats.count < minSheetsForInsights) return;
  final n = stats.count;
  final key = exam.keyFor(set);

  final popularWrong = <PopularWrongInsight>[];
  for (final q in stats.mostMissed) {
    final counts = stats.optionCounts[q];
    final right = acceptedOptions(key[q]).fold(0, (sum, o) => sum + (o < counts.length ? counts[o] : 0));
    var worst = -1;
    for (var o = 0; o < counts.length; o++) {
      if (!keyAccepts(key[q], o) && (worst < 0 || counts[o] > counts[worst])) worst = o;
    }
    if (worst >= 0 && counts[worst] > right && counts[worst] / n >= 0.4) {
      popularWrong.add(
        PopularWrongInsight(set, question: q, option: worst, percent: (counts[worst] / n * 100).round(), key: key[q]),
      );
    }
  }
  popularWrong.sort((a, b) => b.percent.compareTo(a.percent));

  final hard = stats.mostMissed.where((q) => stats.questionCorrectRate[q]! < 0.4).toList();
  if (hard.isNotEmpty) yield HardQuestionsInsight(set, hard.take(5).toList(), hard.length);
  yield* popularWrong.take(3);

  final blank = [
    for (var q = 0; q < stats.blankCounts.length; q++)
      if (keyIsSet(key[q]) && key[q] != keyCancelled && stats.blankCounts[q] / n >= 0.3) q,
  ]..sort((a, b) => stats.blankCounts[b].compareTo(stats.blankCounts[a]));
  if (blank.isNotEmpty) yield BlankQuestionsInsight(set, blank.take(5).toList()..sort());

  final easy = stats.questionCorrectRate.where((r) => r != null && r >= 0.9).length;
  if (easy > 0) yield EasyQuestionsInsight(set, easy);
}

SectionInsight? _sections(Exam exam, List<StudentResult> results) {
  final named = exam.sections.where((s) => s.name.isNotEmpty).toList();
  if (named.length < 2) return null;
  final rates = <(String, int)>[];
  for (final s in named) {
    var right = 0, asked = 0;
    for (final r in results) {
      final key = exam.keyFor(r.setIndex);
      for (var q = s.from - 1; q < s.to && q < key.length; q++) {
        if (key[q] <= keyUnset) continue;
        asked++;
        if (q < r.answers.length && keyAccepts(key[q], r.answers[q])) right++;
      }
    }
    if (asked > 0) rates.add((s.name, (right / asked * 100).round()));
  }
  if (rates.length < 2) return null;
  rates.sort((a, b) => a.$2.compareTo(b.$2));
  if (rates.last.$2 - rates.first.$2 < 5) return null;
  return SectionInsight(
    best: rates.last.$1,
    bestPercent: rates.last.$2,
    weakest: rates.first.$1,
    weakestPercent: rates.first.$2,
  );
}

double _quantile(List<double> sorted, double q) {
  final pos = (sorted.length - 1) * q;
  final i = pos.floor();
  final j = i + 1 < sorted.length ? i + 1 : i;
  return sorted[i] + (sorted[j] - sorted[i]) * (pos - i);
}
