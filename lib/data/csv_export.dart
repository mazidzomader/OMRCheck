import '../core/grading/answer_codes.dart';
import '../core/omr/sheet_config.dart';
import 'exam_stats.dart';
import 'models/exam.dart';
import 'models/student_result.dart';

String answerLabel(int a) => switch (a) {
  answerBlank => '',
  answerMultiple => '*',
  _ => a >= 0 && a < optionLabels.length ? optionLabels[a] : '?',
};

/// Results table, one row per student. Opens directly in Excel / Google Sheets.
String buildResultsCsv(Exam exam, List<StudentResult> results) {
  final n = exam.config.questionCount;
  final rows = <List<String>>[
    [
      'Student ID',
      'Name',
      'Score',
      'Out of',
      'Percent',
      'Correct',
      'Wrong',
      'Blank',
      'Multiple',
      for (var q = 1; q <= n; q++) 'Q$q',
      'Scanned at',
    ],
    ['KEY', '', '', '', '', '', '', '', '', for (final k in exam.answerKey) k == keyUnset ? '' : optionLabels[k], ''],
  ];
  final sorted = [...results]..sort((a, b) => a.studentId.compareTo(b.studentId));
  for (final r in sorted) {
    final g = exam.gradeAnswers(r.answers);
    rows.add([
      r.studentId,
      r.studentName,
      formatScore(g.score),
      formatScore(g.maxScore),
      g.percent.toStringAsFixed(1),
      '${g.correct}',
      '${g.wrong}',
      '${g.blank}',
      '${g.multiple}',
      for (var q = 0; q < n; q++) answerLabel(q < r.answers.length ? r.answers[q] : answerBlank),
      r.scannedAt.toIso8601String(),
    ]);
  }
  return '﻿${rows.map((r) => r.map(_escape).join(',')).join('\r\n')}\r\n';
}

String _escape(String v) {
  // Guard against spreadsheet formula injection from typed-in names.
  if (v.isNotEmpty && '=+-@'.contains(v[0])) v = "'$v";
  if (v.contains(RegExp(r'[",\r\n]'))) return '"${v.replaceAll('"', '""')}"';
  return v;
}
