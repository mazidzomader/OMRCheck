import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/omr/sheet_config.dart';
import 'exam_stats.dart';
import 'models/exam.dart';
import 'models/student_result.dart';

/// Printable results list for one exam: summary, then one row per student,
/// sorted by roll (FEATURES.md V1: "CSV and PDF export").
Future<Uint8List> buildResultsPdf(Exam exam, List<StudentResult> results) async {
  final stats = ExamStats.of(exam, results);
  final sorted = [...results]..sort((a, b) => a.studentId.compareTo(b.studentId));
  const muted = PdfColor.fromInt(0xFF5B5E66);
  const rule = PdfColor.fromInt(0xFFD9D4C8);
  const small = pw.TextStyle(fontSize: 9);
  final bold = pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold);

  pw.Widget summary(String label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(right: 24),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: muted)),
        pw.Text(value, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
      ],
    ),
  );

  final out = formatScore(stats.maxScore);
  final doc = pw.Document(title: '${exam.displayName} results', creator: 'OMRCheck');
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 40, 40, 48),
      header: (context) => context.pageNumber == 1
          ? pw.SizedBox()
          : pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 8),
              child: pw.Text('${exam.displayName}: results', style: const pw.TextStyle(fontSize: 8, color: muted)),
            ),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'Page ${context.pageNumber} of ${context.pagesCount}',
          style: const pw.TextStyle(fontSize: 8, color: muted),
        ),
      ),
      build: (context) => [
        pw.Text(exam.displayName, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        if (exam.subtitle.isNotEmpty) pw.Text(exam.subtitle, style: const pw.TextStyle(fontSize: 10, color: muted)),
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
          border: const pw.TableBorder(horizontalInside: pw.BorderSide(color: rule, width: 0.5)),
          headerStyle: bold,
          cellStyle: small,
          headerDecoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(width: 0.8)),
          ),
          cellAlignments: {
            for (var i = 0; i < 10; i++) i: i >= (exam.hasSets ? 3 : 2) ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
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
                final g = exam.gradeAnswers(r.answers, setIndex: r.setIndex);
                return [
                  r.studentId.isEmpty ? '-' : r.studentId,
                  r.studentName,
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
