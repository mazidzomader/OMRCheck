import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/omr/sheet_config.dart';
import '../../core/omr/sheet_layout.dart';
import '../../data/exam_repository.dart';
import '../../data/models/saved_sheet.dart';
import '../../l10n/app_localizations.dart';
import '../scan_flow.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/sheet_bubbles.dart';
import 'page_corners_screen.dart';
import 'place_bubbles_screen.dart';

/// Adds a sheet the app didn't print, from a picture of a blank one
/// (FEATURES.md §5, Version 2: "existing board sheets through a template builder").
Future<SavedSheet?> addPrintedSheet(BuildContext context) async {
  final repo = context.read<ExamRepository>();
  final image = await pickBlankSheet(context);
  if (image == null || !context.mounted) return null;
  final photo = await compute(PagePhoto.prepare, image);
  if (!context.mounted) return null;
  final page = await push<FlatPage>(context, PageCornersScreen(photo: photo));
  if (page == null || !context.mounted) return null;
  final template = await push<SheetTemplate>(context, PlaceBubblesScreen(page: page));
  if (template == null) return null;
  final sheet = SavedSheet(id: ExamRepository.newId(), createdAt: DateTime.now(), template: template);
  await repo.upsertSheet(sheet);
  return sheet;
}

/// "60 questions · A–D · 6 digits · Set code (A–D)"
String sheetFacts(AppLocalizations l, SheetConfig c) => [
  l.nQuestions(c.questionCount),
  'A–${optionLabels[c.optionCount - 1]}',
  if (c.hasIdBlock) l.blockRollLine(c.idDigits),
  if (c.hasSetCode) l.setCode,
].join(' · ');

/// The sheets added so far.
class PrintedSheetsScreen extends StatelessWidget {
  const PrintedSheetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final sheets = context.watch<ExamRepository>().sheets;
    return Scaffold(
      appBar: AppBar(title: Text(l.printedSheets)),
      body: ListView(
        children: [
          if (sheets.isEmpty) EmptyNote(title: l.noPrintedSheets, message: l.noPrintedSheetsBody),
          for (final s in sheets)
            RegisterRow(
              title: s.name,
              subtitle: sheetFacts(l, s.template.config),
              onTap: () => push<void>(context, _PrintedSheetScreen(sheet: s)),
            ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        child: FilledButton(onPressed: () => addPrintedSheet(context), child: Text(l.addSheet)),
      ),
    );
  }
}

class _PrintedSheetScreen extends StatelessWidget {
  const _PrintedSheetScreen({required this.sheet});
  final SavedSheet sheet;

  Future<void> _delete(BuildContext context) async {
    final l = context.l, repo = context.read<ExamRepository>();
    final go = await confirm(
      context,
      title: l.deleteClassTitle(sheet.name),
      body: l.deleteSheetBody,
      action: l.delete,
      destructive: true,
    );
    if (!go || !context.mounted) return;
    Navigator.of(context).pop();
    await repo.deleteSheet(sheet.id);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(sheet.name),
      actions: [
        TextButton(onPressed: () => _delete(context), child: Text(context.l.deleteSheet)),
        const SizedBox(width: 8),
      ],
    ),
    body: ListView(
      padding: EdgeInsets.fromLTRB(AppTheme.gutter, 0, AppTheme.gutter, listEnd(context)),
      children: [
        Text(sheetFacts(context.l, sheet.template.config), style: context.text.bodyMedium),
        const SizedBox(height: 16),
        PrintedSheetPreview(sheet.template),
      ],
    ),
  );
}
