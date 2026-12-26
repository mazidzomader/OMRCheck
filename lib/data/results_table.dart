import '../core/grading/answer_codes.dart';
import '../core/omr/sheet_config.dart';
import 'exam_stats.dart';
import 'models/class_list.dart';
import 'models/exam.dart';
import 'models/student_result.dart';

/// Rows and columns for an export. Cells are [String], [num] or null (empty),
/// so numbers stay numbers in Excel.
typedef TableRow = List<Object?>;

String answerLabel(int a) => switch (a) {
  answerBlank => '',
  answerMultiple => '*',
  _ => a >= 0 && a < optionLabels.length ? optionLabels[a] : '?',
};

/// Key entry as text: "B", "A/C" for several accepted answers, "Cancelled", or empty.
String keyLabel(int k) {
  if (k == keyCancelled) return 'Cancelled';
  return acceptedOptions(k).map((o) => optionLabels[o]).join('/');
}

/// A score rounded to what is shown on screen.
num _mark(double v) => v == v.roundToDouble() ? v.round() : double.parse(v.toStringAsFixed(2));

/// Results table: header, one KEY row per set, then one row per student by roll.
/// [nameOf] resolves a student's name (typed in, or from the class list).
List<TableRow> buildResultsTable(Exam exam, List<StudentResult> results, {String Function(StudentResult)? nameOf}) {
  final n = exam.config.questionCount;
  final sorted = [...results]..sort((a, b) => compareRolls(a.studentId, b.studentId));
  return [
    [
      'Student ID',
      'Name',
      if (exam.hasSets) 'Set',
      'Score',
      'Out of',
      'Percent',
      'Correct',
      'Wrong',
      'Blank',
      'Multiple',
      'Grade',
      'Result',
      for (var q = 1; q <= n; q++) 'Q$q',
      'Scanned at',
    ],
    for (var s = 0; s < exam.keys.length; s++)
      [
        exam.hasSets ? 'KEY ${setLabels[s]}' : 'KEY',
        null,
        if (exam.hasSets) setLabels[s],
        for (var i = 0; i < 9; i++) null,
        for (final k in exam.keys[s]) keyLabel(k),
        null,
      ],
    for (final r in sorted)
      () {
        final g = exam.gradeResult(r);
        return <Object?>[
          r.studentId,
          nameOf?.call(r) ?? r.studentName,
          if (exam.hasSets) r.setIndex == null ? null : setLabels[r.setIndex!],
          _mark(g.score),
          _mark(g.maxScore),
          double.parse(g.percent.toStringAsFixed(1)),
          g.correct,
          g.wrong,
          g.blank,
          g.multiple,
          g.grade,
          g.passed ? 'Pass' : 'Fail',
          for (var q = 0; q < n; q++) answerLabel(q < r.answers.length ? r.answers[q] : answerBlank),
          _dateTime(r.scannedAt),
        ];
      }(),
  ];
}

/// Item analysis table: how many students got each question right and what they
/// chose. Give [setIndex] for an exam with set codes.
List<TableRow> buildQuestionTable(Exam exam, List<StudentResult> results, {int? setIndex}) {
  final stats = ExamStats.of(exam, results, setIndex: setIndex);
  return [
    [
      'Question',
      'Key',
      'Correct %',
      for (var o = 0; o < exam.config.optionCount; o++) 'Chose ${optionLabels[o]}',
      'Blank',
      'Multiple',
    ],
    for (var q = 0; q < exam.config.questionCount; q++)
      [
        q + 1,
        keyLabel(exam.keyFor(setIndex)[q]),
        stats.questionCorrectRate[q] == null ? null : (stats.questionCorrectRate[q]! * 100).round(),
        ...stats.optionCounts[q],
        stats.blankCounts[q],
        stats.multipleCounts[q],
      ],
  ];
}

String _dateTime(DateTime d) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
}
