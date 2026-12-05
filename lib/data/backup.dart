import 'dart:convert';
import 'dart:typed_data';

import 'models/exam.dart';
import 'models/student_result.dart';
import 'stores.dart';

/// Backup file format (`.omrcheck`): UTF-8 JSON
///
/// ```json
/// { "format": "omrcheck-backup", "formatVersion": 1, "createdAt": "...",
///   "exams": [ ...Exam.toJson() ], "results": [ ...StudentResult.toJson() ] }
/// ```
///
/// It holds every exam (settings, sheet layout, answer keys, marking) and every
/// result, so a teacher can move to a new phone or reinstall the app and get
/// everything back.
const backupExtension = 'omrcheck';
const backupFormat = 'omrcheck-backup';
const backupFormatVersion = 1;

class BackupException implements Exception {
  const BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

Uint8List encodeBackup(StoredData data, {DateTime? now}) {
  final json = {
    'format': backupFormat,
    'formatVersion': backupFormatVersion,
    'createdAt': (now ?? DateTime.now()).toIso8601String(),
    'exams': [for (final e in data.exams) e.toJson()],
    'results': [for (final r in data.results) r.toJson()],
  };
  return Uint8List.fromList(utf8.encode(const JsonEncoder.withIndent(' ').convert(json)));
}

StoredData decodeBackup(Uint8List bytes) {
  final Object? j;
  try {
    j = jsonDecode(utf8.decode(bytes));
  } catch (_) {
    throw const BackupException('This file is not an OMRCheck backup.');
  }
  if (j is! Map<String, dynamic> || j['format'] != backupFormat) {
    throw const BackupException('This file is not an OMRCheck backup.');
  }
  final version = j['formatVersion'];
  if (version is! int || version > backupFormatVersion) {
    throw const BackupException('This backup was made by a newer version of OMRCheck. Update the app, then try again.');
  }
  try {
    final exams = [for (final e in j['exams'] as List) Exam.fromJson(e as Map<String, dynamic>)];
    final ids = {for (final e in exams) e.id};
    final results = [
      for (final r in j['results'] as List) StudentResult.fromJson(r as Map<String, dynamic>),
    ].where((r) => ids.contains(r.examId)).toList();
    return StoredData(exams, results);
  } catch (_) {
    throw const BackupException('This backup file is damaged and could not be read.');
  }
}
