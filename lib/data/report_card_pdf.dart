import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/grading/answer_codes.dart';
import '../core/grading/grader.dart';
import '../core/omr/sheet_config.dart';
import '../core/pdf/pdf_text.dart';
import 'exam_stats.dart';
import 'models/class_list.dart';
import 'models/exam.dart';
import 'models/student_result.dart';
import 'results_table.dart';

const _muted = PdfColor.fromInt(0xFF5B5E66);
const _rule = PdfColor.fromInt(0xFFD9D4C8);
const _red = PdfColor.fromInt(0xFFB3261E);
const _green = PdfColor.fromInt(0xFF2E6B3F);

/// Per-student report cards, one A4 page each, in roll order (FEATURES.md §3.7).
/// [all] is every counted result of the exam, for the class average.
Future<Uint8List> buildReportCardsPdf(
  Exam exam,
  List<StudentResult> students, {
  required List<StudentResult> all,
  String Function(StudentResult)? nameOf,
  String className = '',
  PdfTextKit? text,
}) async {
  final kit = text ?? PdfTextKit();
  final stats = ExamStats.of(exam, all);
  final sorted = [...students]..sort((a, b) => compareRolls(a.studentId, b.studentId));
  String name(StudentResult r) => nameOf?.call(r) ?? r.studentName;
  final details = [exam.subtitle, className].where((s) => s.isNotEmpty).join(' · ');

  await kit.prepare([exam.displayName], fontSize: 13);
  await kit.prepare([details], fontSize: 10);
  await kit.prepare(sorted.map(name), fontSize: 20, heading: true, maxWidth: 480);
  await kit.prepare(exam.sections.map((s) => s.name), fontSize: 10, maxWidth: 200);

  final doc = pw.Document(title: '${exam.displayName} report cards', creator: 'OMRCheck');
  for (final r in sorted) {
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: kit.theme,
        margin: const pw.EdgeInsets.fromLTRB(48, 44, 48, 40),
        build: (_) => _card(kit, exam, r, name(r), details, stats),
      ),
    );
  }
  return doc.save();
}

pw.Widget _card(PdfTextKit kit, Exam exam, StudentResult r, String name, String details, ExamStats stats) {
  final g = exam.gradeResult(r);
  final roll = r.studentId.isEmpty ? '' : 'Roll ${r.studentId}';
  final set = exam.hasSets && r.setIndex != null ? 'Set ${setLabels[r.setIndex!]}' : '';
  final under = [if (name.isNotEmpty) roll, set].where((s) => s.isNotEmpty).join(' · ');
  final sections = _sectionMarks(exam, r, g);

  pw.Widget figure(String value, String label, {PdfColor? color, double size = 16}) => pw.Padding(
    padding: const pw.EdgeInsets.only(right: 28),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        kit.text(value, fontSize: size, heading: true, color: color),
        kit.text(label, fontSize: 8, color: _muted),
      ],
    ),
  );

  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      kit.text(exam.displayName, fontSize: 13),
      if (details.isNotEmpty) kit.text(details, fontSize: 10, color: _muted),
      pw.SizedBox(height: 10),
      pw.Container(height: 0.8, color: PdfColors.black),
      pw.SizedBox(height: 14),
      kit.text(name.isNotEmpty ? name : (roll.isEmpty ? 'Student' : roll), fontSize: 20, heading: true),
      if (under.isNotEmpty) kit.text(under, fontSize: 10, color: _muted),
      pw.SizedBox(height: 14),
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          figure('${formatScore(g.score)} / ${formatScore(g.maxScore)}', 'Marks', size: 24),
          figure('${g.percent.toStringAsFixed(1)}%', 'Percentage'),
          if (g.grade.isNotEmpty) figure(g.grade, 'Grade'),
          figure(g.passed ? 'Pass' : 'Fail', 'Result', color: g.passed ? null : _red),
          if (stats.count > 1) figure(formatScore(stats.average), 'Class average'),
        ],
      ),
      pw.SizedBox(height: 10),
      kit.text(
        '${g.correct} correct · ${g.wrong + g.multiple} wrong · ${g.blank} blank'
        '${g.cancelled > 0 ? ' · ${g.cancelled} cancelled (marks given)' : ''}',
        fontSize: 10,
      ),
      if (sections.isNotEmpty) ...[
        pw.SizedBox(height: 14),
        for (final s in sections)
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 3),
            decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: _rule, width: 0.5)),
            ),
            child: pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Align(alignment: pw.Alignment.centerLeft, child: kit.text(s.$1, fontSize: 10)),
                ),
                kit.text('${formatScore(s.$2)} / ${formatScore(s.$3)}', fontSize: 10),
              ],
            ),
          ),
      ],
      pw.SizedBox(height: 16),
      _answers(kit, exam, r, g),
      pw.Spacer(),
      kit.text(
        'Marks are as recorded in OMRCheck. "*" means more than one option was marked.',
        fontSize: 7.5,
        color: _muted,
      ),
    ],
  );
}

/// Marks earned and available in each section.
List<(String, double, double)> _sectionMarks(Exam exam, StudentResult r, GradeSummary g) => [
  for (final s in exam.sections)
    () {
      var got = 0.0, max = 0.0;
      for (var q = s.from - 1; q < s.to && q < g.outcomes.length; q++) {
        // Overlapping sections: a question belongs to the first one, as in grading.
        if (exam.sections.firstWhere((x) => x.contains(q)) != s) continue;
        switch (g.outcomes[q]) {
          case QuestionOutcome.ungraded:
            continue;
          case QuestionOutcome.correct || QuestionOutcome.cancelled:
            got += s.marks;
          case QuestionOutcome.wrong || QuestionOutcome.multiple:
            got -= exam.negativeMark;
          case QuestionOutcome.blank:
            break;
        }
        max += s.marks;
      }
      return (s.name.isEmpty ? 'Questions ${s.from} to ${s.to}' : s.name, got, max);
    }(),
];

/// Question · marked · key · result, in up to five columns so 100 questions fit.
pw.Widget _answers(PdfTextKit kit, Exam exam, StudentResult r, GradeSummary g) {
  final key = exam.keyFor(r.setIndex);
  final n = exam.config.questionCount;
  final columns = (n / 30).ceil().clamp(2, 5);
  final perColumn = (n / columns).ceil();

  pw.Widget cell(String t, double width, {PdfColor? color, bool bold = false, bool right = false}) => pw.SizedBox(
    width: width,
    child: kit.text(t, fontSize: 8, color: color, bold: bold, align: right ? pw.TextAlign.right : pw.TextAlign.left),
  );

  pw.Widget row(int q) {
    final o = g.outcomes[q];
    final (mark, color) = switch (o) {
      QuestionOutcome.correct || QuestionOutcome.cancelled => (kit.hasFonts ? '✓' : 'ok', _green),
      QuestionOutcome.wrong || QuestionOutcome.multiple => (kit.hasFonts ? '×' : 'x', _red),
      _ => ('', _muted),
    };
    final answer = q < r.answers.length ? answerLabel(r.answers[q]) : '';
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: _rule, width: 0.4)),
      ),
      child: pw.Row(
        children: [
          cell('${q + 1}', 16, color: _muted, right: true),
          pw.SizedBox(width: 6),
          cell(answer.isEmpty ? '-' : answer, 20, bold: true),
          cell(key[q] == keyCancelled ? 'all' : keyLabel(key[q]), 24, color: _muted),
          cell(mark, 10, color: color, bold: true),
        ],
      ),
    );
  }

  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      for (var c = 0; c < columns; c++)
        pw.Expanded(
          child: pw.Padding(
            padding: const pw.EdgeInsets.only(right: 12),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                if (c * perColumn < n)
                  pw.Row(
                    children: [
                      cell('Q', 16, color: _muted, right: true),
                      pw.SizedBox(width: 6),
                      cell('Ans', 20, color: _muted),
                      cell('Key', 24, color: _muted),
                    ],
                  ),
                for (var q = c * perColumn; q < (c + 1) * perColumn && q < n; q++) row(q),
              ],
            ),
          ),
        ),
    ],
  );
}
