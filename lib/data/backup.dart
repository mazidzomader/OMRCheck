import 'dart:convert';
import 'dart:typed_data';

import 'models/class_list.dart';
import 'models/exam.dart';
import 'models/saved_sheet.dart';
import 'models/student_result.dart';
import 'stores.dart';

/// Backup file format (`.omrcheck`): UTF-8 JSON
///
/// ```json
/// { "format": "omrcheck-backup", "formatVersion": 1, "createdAt": "...",
///   "exams": [ ...Exam.toJson() ], "results": [ ...StudentResult.toJson() ],
///   "classes": [ ...ClassList.toJson() ], "sheets": [ ...SavedSheet.toJson() ] }
/// ```
///
/// Version 2 added `classes` and version 3 `sheets`; older files are still read. Sheet photos are
/// not included: they would make the file hundreds of megabytes.
///
/// It holds every exam (settings, sheet layout, answer keys, marking), every
/// class list and every result, so a teacher can move to a new phone or reinstall the app and get
/// everything back.
const backupExtension = 'omrcheck';
const backupFormat = 'omrcheck-backup';
const backupFormatVersion = 3;

enum BackupProblem { notABackup, newerVersion, damaged }

class BackupException implements Exception {
  const BackupException(this.problem);
  final BackupProblem problem;
  @override
  String toString() => 'BackupException(${problem.name})';
}

Uint8List encodeBackup(StoredData data, {DateTime? now}) {
  final json = {
    'format': backupFormat,
    'formatVersion': backupFormatVersion,
    'createdAt': (now ?? DateTime.now()).toIso8601String(),
    'exams': [for (final e in data.exams) e.toJson()],
    'results': [for (final r in data.results) r.toJson()],
    'classes': [for (final c in data.classes) c.toJson()],
    'sheets': [for (final s in data.sheets) s.toJson()],
  };
  return Uint8List.fromList(utf8.encode(const JsonEncoder.withIndent(' ').convert(json)));
}

StoredData decodeBackup(Uint8List bytes) {
  final Object? j;
  try {
    j = jsonDecode(utf8.decode(bytes));
  } catch (_) {
    throw const BackupException(BackupProblem.notABackup);
  }
  if (j is! Map<String, dynamic> || j['format'] != backupFormat) {
    throw const BackupException(BackupProblem.notABackup);
  }
  final version = j['formatVersion'];
  if (version is! int || version > backupFormatVersion) {
    throw const BackupException(BackupProblem.newerVersion);
  }
  try {
    final exams = [for (final e in j['exams'] as List) Exam.fromJson(e as Map<String, dynamic>)];
    final ids = {for (final e in exams) e.id};
    final results = [for (final r in j['results'] as List) StudentResult.fromJson(r as Map<String, dynamic>)]
        .where((r) => ids.contains(r.examId))
        .toList();
    final classes = [
      for (final c in (j['classes'] as List?) ?? const []) ClassList.fromJson(c as Map<String, dynamic>),
    ];
    final sheets = [for (final s in (j['sheets'] as List?) ?? const []) SavedSheet.fromJson(s as Map<String, dynamic>)];
    return StoredData(exams, results, classes, sheets);
  } catch (_) {
    throw const BackupException(BackupProblem.damaged);
  }
}
