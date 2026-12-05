import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../core/pdf/sheet_pdf.dart';
import '../../data/models/exam.dart';
import '../share_util.dart';

/// Preview of the printable answer sheet, with print and share actions.
class SheetPreviewScreen extends StatelessWidget {
  const SheetPreviewScreen({super.key, required this.exam});
  final Exam exam;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Answer sheet')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: t.colorScheme.secondaryContainer,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              'Print on plain white A4 at 100% ("Actual size") — do not use "Fit to page". '
              'Photocopies work if the four corner squares stay sharp and black.',
              style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSecondaryContainer),
            ),
          ),
          Expanded(
            child: PdfPreview(
              build: (_) => buildSheetPdf(config: exam.config, title: exam.name, subtitle: exam.subtitle),
              initialPageFormat: PdfPageFormat.a4,
              canChangePageFormat: false,
              canChangeOrientation: false,
              canDebug: false,
              pdfFileName: '${safeFileName(exam.displayName)}_answer_sheet.pdf',
            ),
          ),
        ],
      ),
    );
  }
}
