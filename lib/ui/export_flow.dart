import 'dart:convert';
import 'dart:typed_data';

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/csv_export.dart';
import '../data/exam_repository.dart';
import '../data/files/xlsx.dart';
import '../data/models/exam.dart';
import '../data/models/student_result.dart';
import '../data/report_card_pdf.dart';
import '../data/results_pdf.dart';
import '../data/results_table.dart';
import '../core/omr/sheet_config.dart';
import 'pdf_fonts.dart';
import 'share_util.dart';
import 'widgets/common.dart';

enum _Format { excel, csv, pdf, cards }

/// Exports the checked results of [exam] (FEATURES.md §3.7).
Future<void> exportResults(BuildContext context, Exam exam) async {
  final repo = context.read<ExamRepository>();
  final results = repo.checkedResultsFor(exam.id);
  final waiting = repo.pendingResultsFor(exam.id).length;
  if (results.isEmpty) {
    showMessage(context, waiting > 0 ? context.l.checkSheetsFirst : context.l.markSheetsFirst);
    return;
  }
  final format = await showModalBottomSheet<_Format>(
    context: context,
    isScrollControlled: true,
    builder: (context) {
      final l = context.l;
      ChoiceTile tile(_Format f, IconData icon, String title, String subtitle) =>
          ChoiceTile(icon: icon, title: title, subtitle: subtitle, onTap: () => Navigator.pop(context, f));
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (waiting > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Align(alignment: Alignment.centerLeft, child: CheckNote(l.exportLeavesOut(waiting))),
                ),
              tile(_Format.excel, Symbols.table_view, 'Excel', l.exportExcelHelp),
              tile(_Format.csv, Symbols.table_view, 'CSV', l.exportCsvHelp),
              tile(_Format.pdf, Symbols.picture_as_pdf, 'PDF', l.exportPdfHelp),
              tile(_Format.cards, Symbols.description, l.reportCards, l.reportCardsHelp),
            ],
          ),
        ),
      );
    },
  );
  if (format == null || !context.mounted) return;
  if (format == _Format.cards) return shareReportCards(context, exam, results);

  String nameOf(StudentResult r) => repo.studentName(exam, r);
  await _share(context, () async {
    final base = '${safeFileName(exam.name, fallback: 'exam')}_results';
    return switch (format) {
      _Format.csv => (
        '$base.csv',
        'text/csv',
        Uint8List.fromList(utf8.encode(buildResultsCsv(exam, results, nameOf: nameOf))),
      ),
      _Format.excel => (
        '$base.xlsx',
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        encodeXlsx([
          XlsxSheet('Results', buildResultsTable(exam, results, nameOf: nameOf), columnWidths: const {0: 14, 1: 26}),
          if (exam.hasSets)
            for (var s = 0; s < exam.keys.length; s++)
              XlsxSheet('Questions, set ${setLabels[s]}', buildQuestionTable(exam, results, setIndex: s))
          else
            XlsxSheet('Questions', buildQuestionTable(exam, results)),
        ]),
      ),
      _ => (
        '$base.pdf',
        'application/pdf',
        await buildResultsPdf(
          exam,
          results,
          nameOf: nameOf,
          className: repo.classById(exam.classId)?.name ?? '',
          text: await loadPdfText(),
        ),
      ),
    };
  });
}

/// Shares one PDF with a report card page for each of [students].
Future<void> shareReportCards(BuildContext context, Exam exam, List<StudentResult> students) async {
  final repo = context.read<ExamRepository>();
  await _share(context, () async {
    final one = students.length == 1 ? '_${safeFileName(students.single.studentId, fallback: 'student')}' : 's';
    return (
      '${safeFileName(exam.name, fallback: 'exam')}_report_card$one.pdf',
      'application/pdf',
      await buildReportCardsPdf(
        exam,
        students,
        all: repo.checkedResultsFor(exam.id),
        nameOf: (r) => repo.studentName(exam, r),
        className: repo.classById(exam.classId)?.name ?? '',
        text: await loadPdfText(),
      ),
    );
  });
}

Future<void> _share(BuildContext context, Future<(String, String, Uint8List)> Function() build) async {
  try {
    final (name, mime, bytes) = await build();
    if (!context.mounted) return;
    await shareBytesFile(context, fileName: name, bytes: bytes, mimeType: mime);
  } catch (e) {
    debugPrint('OMRCheck: export failed: $e');
    if (context.mounted) showMessage(context, context.l.couldNotExport);
  }
}
