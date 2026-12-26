import 'dart:typed_data';

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../core/pdf/sheet_pdf.dart';
import '../../data/models/exam.dart';
import '../messages.dart';
import '../pdf_fonts.dart';
import '../share_util.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/sheet_live_preview.dart';

/// The printable answer sheet, with print and share.
class SheetPreviewScreen extends StatelessWidget {
  const SheetPreviewScreen({super.key, required this.exam});
  final Exam exam;

  Future<Uint8List> _pdf() async =>
      buildSheetPdf(config: exam.config, title: exam.name, subtitle: exam.subtitle, text: await loadPdfText());

  String get _fileName => '${safeFileName(exam.name, fallback: 'exam')}_answer_sheet.pdf';

  Future<void> _print(BuildContext context) async {
    try {
      await Printing.layoutPdf(name: _fileName, format: PdfPageFormat.a4, onLayout: (_) => _pdf());
    } catch (_) {
      if (context.mounted) showMessage(context, context.l.couldNotPrint);
    }
  }

  Future<void> _share(BuildContext context) async {
    try {
      final bytes = await _pdf();
      if (context.mounted) {
        await shareBytesFile(context, fileName: _fileName, bytes: bytes, mimeType: 'application/pdf');
      }
    } catch (_) {
      if (context.mounted) showMessage(context, context.l.couldNotExport);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.answerSheet),
        actions: [IconButton(tooltip: l.share, icon: const Icon(Symbols.ios_share), onPressed: () => _share(context))],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 0, AppTheme.gutter, 24),
        children: [
          Text(l.examName(exam), style: context.text.bodySmall),
          const SizedBox(height: 12),
          Text(l.printAdvice, style: context.text.bodyMedium),
          const SizedBox(height: 16),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SheetLivePreview(config: exam.config, title: exam.name, subtitle: exam.subtitle),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        child: FilledButton(onPressed: () => _print(context), child: Text(l.print)),
      ),
    );
  }
}
