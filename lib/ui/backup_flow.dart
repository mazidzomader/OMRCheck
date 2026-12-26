import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/backup.dart';
import '../data/exam_repository.dart';
import '../l10n/app_localizations.dart';
import 'share_util.dart';
import 'widgets/common.dart';

/// Saves every exam, answer key, class list and result into one `.omrcheck` file and opens
/// the share sheet, so the teacher can keep it in Drive, Files, email, etc.
Future<void> backUpData(BuildContext context) async {
  final repo = context.read<ExamRepository>();
  final data = repo.snapshot;
  if (data.exams.isEmpty && data.classes.isEmpty) {
    showMessage(context, context.l.nothingToBackUp);
    return;
  }
  final now = DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  final name = 'OMRCheck_backup_${now.year}-${two(now.month)}-${two(now.day)}.$backupExtension';
  try {
    await shareBytesFile(
      context,
      fileName: name,
      bytes: encodeBackup(data, now: now),
      mimeType: 'application/json',
    );
  } catch (e) {
    debugPrint('OMRCheck: backup failed: $e');
    if (context.mounted) showMessage(context, context.l.couldNotBackUp);
  }
}

/// Picks a `.omrcheck` file and restores it, after asking whether to replace
/// what is on the phone or add to it.
Future<void> restoreData(BuildContext context) async {
  final repo = context.read<ExamRepository>();
  final l = context.l;
  final StoredData backup;
  try {
    // Android doesn't know the .omrcheck type, so any file can be picked and
    // the content is checked instead.
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return;
    backup = decodeBackup(await files.first.readAsBytes());
  } on BackupException catch (e) {
    if (context.mounted) await inform(context, title: l.couldNotRestore, body: _reason(l, e.problem));
    return;
  } catch (_) {
    if (context.mounted) showMessage(context, l.couldNotOpenFile);
    return;
  }
  if (!context.mounted) return;

  final count = l.backupContents(backup.exams.length, backup.results.length, backup.classes.length);
  final hasData = repo.exams.isNotEmpty || repo.classes.isNotEmpty;
  final replace = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.restoreTitle),
      content: SingleChildScrollView(child: Text(hasData ? '$count\n\n${l.restoreChoices}' : count)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        if (hasData) TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l.replace)),
        FilledButton(onPressed: () => Navigator.pop(context, !hasData), child: Text(hasData ? l.add : l.restoreAction)),
      ],
    ),
  );
  if (replace == null || !context.mounted) return;

  if (replace && hasData) {
    final sure = await confirm(
      context,
      title: l.replaceAllTitle,
      body: l.replaceAllBody,
      action: l.replace,
      destructive: true,
    );
    if (!sure || !context.mounted) return;
  }

  try {
    await repo.restore(backup, replace: replace);
    if (context.mounted) showMessage(context, l.restored);
  } catch (e) {
    debugPrint('OMRCheck: restore failed: $e');
    if (context.mounted) await inform(context, title: l.couldNotRestore, body: l.restoreFailedBody);
  }
}

String _reason(AppLocalizations l, BackupProblem p) => switch (p) {
  BackupProblem.notABackup => l.backupNotABackup,
  BackupProblem.newerVersion => l.backupNewer,
  BackupProblem.damaged => l.backupDamaged,
};
