import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/backup.dart';
import '../data/exam_repository.dart';
import 'share_util.dart';
import 'widgets/common.dart';

/// Saves every exam, answer key and result into one `.omrcheck` file and opens
/// the share sheet, so the teacher can keep it in Drive, Files, email, etc.
Future<void> backUpData(BuildContext context) async {
  final repo = context.read<ExamRepository>();
  final data = repo.snapshot;
  if (data.exams.isEmpty) {
    showMessage(context, 'There is nothing to back up yet.');
    return;
  }
  final now = DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  final name = 'OMRCheck_backup_${now.year}-${two(now.month)}-${two(now.day)}.$backupExtension';
  try {
    await shareBytesFile(context, fileName: name, bytes: encodeBackup(data, now: now), mimeType: 'application/json');
  } catch (e) {
    if (context.mounted) showMessage(context, 'Could not create the backup: $e');
  }
}

/// Picks a `.omrcheck` file and restores it, after asking whether to replace
/// what is on the phone or add to it.
Future<void> restoreData(BuildContext context) async {
  final repo = context.read<ExamRepository>();
  final List<PlatformFile> files;
  try {
    // Android doesn't know the .omrcheck type, so any file can be picked and
    // the content is checked instead.
    files = await FilePicker.pickFiles();
  } catch (e) {
    if (context.mounted) showMessage(context, 'Could not open the file: $e');
    return;
  }
  if (files.isEmpty || !context.mounted) return;

  final StoredData backup;
  try {
    backup = decodeBackup(await files.first.readAsBytes());
  } on BackupException catch (e) {
    if (context.mounted) await _info(context, "Couldn't restore", e.message);
    return;
  }
  if (!context.mounted) return;

  final count = '${backup.exams.length} exam${backup.exams.length == 1 ? '' : 's'} and '
      '${backup.results.length} result${backup.results.length == 1 ? '' : 's'}';
  final hasData = repo.exams.isNotEmpty;
  final choice = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Restore backup?'),
      content: Text(
        hasData
            ? 'The backup has $count.\n\n'
                  'Replace: the phone will hold exactly what is in the backup.\n'
                  'Add: the backup is added to what is already here; matching items are updated.'
            : 'The backup has $count.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        if (hasData) TextButton(onPressed: () => Navigator.pop(context, 'merge'), child: const Text('Add')),
        FilledButton(
          onPressed: () => Navigator.pop(context, 'replace'),
          child: Text(hasData ? 'Replace' : 'Restore'),
        ),
      ],
    ),
  );
  if (choice == null || !context.mounted) return;

  if (choice == 'replace' && hasData) {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace everything on this phone?'),
        content: const Text('Exams and results that are not in the backup will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Replace')),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
  }

  try {
    await repo.restore(backup, replace: choice == 'replace');
    if (context.mounted) showMessage(context, 'Restored $count.');
  } catch (e) {
    if (context.mounted) await _info(context, "Couldn't restore", 'Something went wrong: $e');
  }
}

Future<void> _info(BuildContext context, String title, String message) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(title),
    content: Text(message),
    actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
  ),
);
