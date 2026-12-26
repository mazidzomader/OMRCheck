import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/omr/sheet_config.dart';
import '../core/pdf/pdf_text.dart';
import 'exam_stats.dart';
import 'models/class_list.dart';
import 'models/exam.dart';
import 'models/student_result.dart';

const _muted = PdfColor.fromInt(0xFF5B5E66);
const _rule = PdfColor.fromInt(0xFFD9D4C8);

/// Printable results list for one exam: summary, then one row per student,
/// sorted by roll (FEATURES.md V1: "CSV and PDF export").
Future<Uint8List> buildResultsPdf(
  Exam exam,
  List<StudentResult> results, {
  String Function(StudentResult)? nameOf,
  String className = '',
  PdfTextKit? text,
}) async {
  final kit = text ?? PdfTextKit();
  final stats = ExamStats.of(exam, results);
  final sorted = [...results]..sort((a, b) => compareRolls(a.studentId, b.studentId));
  String name(StudentResult r) => nameOf?.call(r) ?? r.studentName;
  final details = [exam.subtitle, className].where((s) => s.isNotEmpty).join(' · ');

  await kit.prepare([exam.displayName], fontSize: 18, heading: true);
  await kit.prepare([details], fontSize: 10);
  await kit.prepare([exam.displayName], fontSize: 8);
  await kit.prepare(sorted.map(name), fontSize: 9, maxWidth: 150);

  pw.Widget summary(String label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(right: 24),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        kit.text(value, fontSize: 14, heading: true),
        kit.text(label, fontSize: 8, color: _muted),
      ],
    ),
  );

  final out = formatScore(stats.maxScore);
  final doc = pw.Document(title: '${exam.displayName} results', creator: 'OMRCheck');
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      theme: kit.theme,
      margin: const pw.EdgeInsets.fromLTRB(40, 40, 40, 48),
      header: (context) => context.pageNumber == 1
          ? pw.SizedBox()
          : pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 8),
              child: kit.text(exam.displayName, fontSize: 8, color: _muted),
            ),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: kit.text('Page ${context.pageNumber} of ${context.pagesCount}', fontSize: 8, color: _muted),
      ),
      build: (context) => [
        kit.text(exam.displayName, fontSize: 18, heading: true),
        if (details.isNotEmpty) kit.text(details, fontSize: 10, color: _muted),
        pw.SizedBox(height: 14),
        pw.Row(
          children: [
            summary('Sheets', '${stats.count}'),
            summary('Average', '${formatScore(stats.average)} / $out'),
            summary('Highest', formatScore(stats.highest)),
            summary('Lowest', formatScore(stats.lowest)),
            summary('Pass rate', '${stats.passRate.round()}%'),
          ],
        ),
        pw.SizedBox(height: 18),
        pw.TableHelper.fromTextArray(
          border: const pw.TableBorder(horizontalInside: pw.BorderSide(color: _rule, width: 0.5)),
          headerStyle: pw.TextStyle(font: kit.semibold, fontSize: 9),
          cellStyle: pw.TextStyle(font: kit.regular, fontSize: 9),
          headerDecoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(width: 0.8))),
          cellAlignments: {
            for (var i = 0; i < 10; i++)
              i: i >= (exam.hasSets ? 3 : 2) ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
          },
          headers: [
            'Roll',
            'Name',
            if (exam.hasSets) 'Set',
            'Marks',
            '%',
            'Grade',
            'Result',
            'Right',
            'Wrong',
            'Blank',
          ],
          data: [
            for (final r in sorted)
              () {
                final g = exam.gradeResult(r);
                return [
                  r.studentId.isEmpty ? '-' : r.studentId,
                  kit.text(name(r), fontSize: 9),
                  if (exam.hasSets) r.setIndex == null ? '-' : setLabels[r.setIndex!],
                  '${formatScore(g.score)} / ${formatScore(g.maxScore)}',
                  g.percent.toStringAsFixed(1),
                  g.grade,
                  g.passed ? 'Pass' : 'Fail',
                  '${g.correct}',
                  '${g.wrong + g.multiple}',
                  '${g.blank}',
                ];
              }(),
          ],
        ),
      ],
    ),
  );
  return doc.save();
}
