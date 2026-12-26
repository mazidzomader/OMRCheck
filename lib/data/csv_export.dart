import 'models/exam.dart';
import 'models/student_result.dart';
import 'results_table.dart';

export 'results_table.dart' show answerLabel, keyLabel;

/// Results as CSV, one row per student. Opens directly in Excel or Google Sheets.
String buildResultsCsv(Exam exam, List<StudentResult> results, {String Function(StudentResult)? nameOf}) =>
    encodeCsv(buildResultsTable(exam, results, nameOf: nameOf));

/// The byte-order mark makes Excel read the file as UTF-8 (needed for Bangla names).
String encodeCsv(List<TableRow> rows) => '\uFEFF${rows.map((r) => r.map(_cell).join(',')).join('\r\n')}\r\n';

String _cell(Object? value) {
  if (value == null) return '';
  if (value is num) return '$value';
  var v = value as String;
  // Guard against spreadsheet formula injection from typed-in names.
  if (v.isNotEmpty && '=+-@'.contains(v[0])) v = "'$v";
  if (v.contains(RegExp(r'[",\r\n]'))) return '"${v.replaceAll('"', '""')}"';
  return v;
}
