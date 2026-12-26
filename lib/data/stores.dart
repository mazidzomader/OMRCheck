import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'models/class_list.dart';
import 'models/exam.dart';
import 'models/saved_sheet.dart';
import 'models/student_result.dart';

/// Everything saved on the device.
class StoredData {
  const StoredData(this.exams, this.results, [this.classes = const [], this.sheets = const []]);
  final List<Exam> exams;
  final List<StudentResult> results;
  final List<ClassList> classes;
  final List<SavedSheet> sheets;
}

/// Where exams and results live. Every change is saved row by row, so one
/// unreadable record can never wipe the others.
abstract class ResultStore {
  Future<StoredData> loadAll();
  Future<void> upsertExam(Exam exam);
  Future<void> upsertResults(List<StudentResult> results);
  Future<void> deleteExam(String examId);
  Future<void> deleteResult(String resultId);

  Future<void> upsertClass(ClassList c);
  Future<void> deleteClass(String classId);

  Future<void> upsertSheet(SavedSheet s);
  Future<void> deleteSheet(String sheetId);

  /// Flattened photo of a marked sheet, kept so the teacher can look at it later.
  Future<void> saveSheetImage(String resultId, Uint8List jpg);
  Future<Uint8List?> loadSheetImage(String resultId);
  Future<void> deleteSheetImage(String resultId);

  /// Adds or updates everything in [data], keeping what is already there.
  Future<void> mergeAll(StoredData data);

  /// Replaces everything (used by "Restore from backup" → Replace).
  Future<void> replaceAll(StoredData data);
}

/// Local SQLite database (FEATURES.md §3.6: "Local database for all results").
///
/// Each exam and result is a row; the model is stored as JSON in a column
/// next to indexed fields, so the model can grow without schema migrations.
class SqliteStore implements ResultStore {
  SqliteStore._(this._db);

  static const fileName = 'omrcheck.db';
  static const _schemaVersion = 3;

  final Database _db;

  static Future<SqliteStore> open() async {
    final path = p.join(await getDatabasesPath(), fileName);
    final db = await openDatabase(
      path,
      version: _schemaVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE exams (
            id TEXT PRIMARY KEY,
            created_at TEXT NOT NULL,
            data TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE results (
            id TEXT PRIMARY KEY,
            exam_id TEXT NOT NULL REFERENCES exams(id) ON DELETE CASCADE,
            student_id TEXT NOT NULL,
            scanned_at TEXT NOT NULL,
            data TEXT NOT NULL
          )''');
        await db.execute('CREATE INDEX results_exam ON results(exam_id)');
        await _createV2Tables(db);
        await _createV3Tables(db);
      },
      onUpgrade: (db, from, _) async {
        if (from < 2) await _createV2Tables(db);
        if (from < 3) await _createV3Tables(db);
      },
    );
    final store = SqliteStore._(db);
    await store._migrateFromSharedPreferences();
    return store;
  }

  /// Schema 2 (2026-12-23): class lists and saved sheet images.
  static Future<void> _createV2Tables(Database db) async {
    await db.execute('''
      CREATE TABLE classes (
        id TEXT PRIMARY KEY,
        created_at TEXT NOT NULL,
        data TEXT NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE sheet_images (
        result_id TEXT PRIMARY KEY REFERENCES results(id) ON DELETE CASCADE,
        jpg BLOB NOT NULL
      )''');
  }

  /// Schema 3 (2026-12-23): sheets the app didn't print.
  static Future<void> _createV3Tables(Database db) => db.execute('''
      CREATE TABLE sheets (
        id TEXT PRIMARY KEY,
        created_at TEXT NOT NULL,
        data TEXT NOT NULL
      )''');

  Future<void> close() => _db.close();

  /// One-time move of data saved by earlier versions (shared_preferences JSON).
  Future<void> _migrateFromSharedPreferences() async {
    const legacyKey = 'omrcheck.data.v1';
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(legacyKey);
    if (raw == null) return;
    final count = Sqflite.firstIntValue(await _db.rawQuery('SELECT COUNT(*) FROM exams')) ?? 0;
    if (count == 0) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        final exams = <Exam>[];
        final results = <StudentResult>[];
        for (final e in j['exams'] as List) {
          try {
            exams.add(Exam.fromJson(e as Map<String, dynamic>));
          } catch (err) {
            debugPrint('OMRCheck: skipped an exam during migration: $err');
          }
        }
        final ids = {for (final e in exams) e.id};
        for (final r in j['results'] as List) {
          try {
            final res = StudentResult.fromJson(r as Map<String, dynamic>);
            if (ids.contains(res.examId)) results.add(res);
          } catch (err) {
            debugPrint('OMRCheck: skipped a result during migration: $err');
          }
        }
        await replaceAll(StoredData(exams, results));
      } catch (err) {
        // Keep the old data untouched so nothing is lost; try again next launch.
        debugPrint('OMRCheck: migration failed, old data kept: $err');
        return;
      }
    }
    // Keep a copy under another key rather than deleting it outright.
    await prefs.setString('$legacyKey.migrated', raw);
    await prefs.remove(legacyKey);
  }

  @override
  Future<StoredData> loadAll() async {
    final exams = <Exam>[];
    for (final row in await _db.query('exams', orderBy: 'created_at')) {
      try {
        exams.add(Exam.fromJson(jsonDecode(row['data'] as String) as Map<String, dynamic>));
      } catch (e) {
        debugPrint('OMRCheck: could not read exam ${row['id']}: $e');
      }
    }
    final results = <StudentResult>[];
    for (final row in await _db.query('results')) {
      try {
        results.add(StudentResult.fromJson(jsonDecode(row['data'] as String) as Map<String, dynamic>));
      } catch (e) {
        debugPrint('OMRCheck: could not read result ${row['id']}: $e');
      }
    }
    final classes = <ClassList>[];
    for (final row in await _db.query('classes', orderBy: 'created_at')) {
      try {
        classes.add(ClassList.fromJson(jsonDecode(row['data'] as String) as Map<String, dynamic>));
      } catch (e) {
        debugPrint('OMRCheck: could not read class ${row['id']}: $e');
      }
    }
    final sheets = <SavedSheet>[];
    for (final row in await _db.query('sheets', orderBy: 'created_at')) {
      try {
        sheets.add(SavedSheet.fromJson(jsonDecode(row['data'] as String) as Map<String, dynamic>));
      } catch (e) {
        debugPrint('OMRCheck: could not read sheet ${row['id']}: $e');
      }
    }
    return StoredData(exams, results, classes, sheets);
  }

  static Map<String, Object?> _classRow(ClassList c) => {
    'id': c.id,
    'created_at': c.createdAt.toIso8601String(),
    'data': jsonEncode(c.toJson()),
  };

  static Map<String, Object?> _sheetRow(SavedSheet s) => {
    'id': s.id,
    'created_at': s.createdAt.toIso8601String(),
    'data': jsonEncode(s.toJson()),
  };

  static Map<String, Object?> _examRow(Exam e) => {
    'id': e.id,
    'created_at': e.createdAt.toIso8601String(),
    'data': jsonEncode(e.toJson()),
  };

  static Map<String, Object?> _resultRow(StudentResult r) => {
    'id': r.id,
    'exam_id': r.examId,
    'student_id': r.studentId,
    'scanned_at': r.scannedAt.toIso8601String(),
    'data': jsonEncode(r.toJson()),
  };

  /// Updates in place. `INSERT OR REPLACE` must never be used on a table others
  /// refer to: it deletes the old row first, and the cascade would then delete
  /// every result of the exam (or the image of the result).
  static Future<void> _upsert(DatabaseExecutor db, String table, Map<String, Object?> row) async {
    final updated = await db.update(table, row, where: 'id = ?', whereArgs: [row['id']]);
    if (updated == 0) await db.insert(table, row);
  }

  @override
  Future<void> upsertExam(Exam exam) => _db.transaction((txn) => _upsert(txn, 'exams', _examRow(exam)));

  @override
  Future<void> upsertClass(ClassList c) => _db.transaction((txn) => _upsert(txn, 'classes', _classRow(c)));

  @override
  Future<void> deleteClass(String classId) => _db.delete('classes', where: 'id = ?', whereArgs: [classId]);

  @override
  Future<void> upsertSheet(SavedSheet s) => _db.transaction((txn) => _upsert(txn, 'sheets', _sheetRow(s)));

  @override
  Future<void> deleteSheet(String sheetId) => _db.delete('sheets', where: 'id = ?', whereArgs: [sheetId]);

  @override
  Future<void> saveSheetImage(String resultId, Uint8List jpg) =>
      _db.insert('sheet_images', {'result_id': resultId, 'jpg': jpg}, conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<Uint8List?> loadSheetImage(String resultId) async {
    final rows = await _db.query('sheet_images', columns: ['jpg'], where: 'result_id = ?', whereArgs: [resultId]);
    return rows.isEmpty ? null : rows.first['jpg'] as Uint8List;
  }

  @override
  Future<void> deleteSheetImage(String resultId) =>
      _db.delete('sheet_images', where: 'result_id = ?', whereArgs: [resultId]);

  @override
  Future<void> mergeAll(StoredData data) => _db.transaction((txn) async {
    for (final c in data.classes) {
      await _upsert(txn, 'classes', _classRow(c));
    }
    for (final s in data.sheets) {
      await _upsert(txn, 'sheets', _sheetRow(s));
    }
    for (final e in data.exams) {
      await _upsert(txn, 'exams', _examRow(e));
    }
    for (final r in data.results) {
      await _upsert(txn, 'results', _resultRow(r));
    }
  });

  @override
  Future<void> upsertResults(List<StudentResult> results) => _db.transaction((txn) async {
    for (final r in results) {
      await _upsert(txn, 'results', _resultRow(r));
    }
  });

  @override
  Future<void> deleteExam(String examId) => _db.transaction((txn) async {
    await txn.delete('results', where: 'exam_id = ?', whereArgs: [examId]);
    await txn.delete('exams', where: 'id = ?', whereArgs: [examId]);
  });

  @override
  Future<void> deleteResult(String resultId) => _db.delete('results', where: 'id = ?', whereArgs: [resultId]);

  @override
  Future<void> replaceAll(StoredData data) => _db.transaction((txn) async {
    await txn.delete('results');
    await txn.delete('exams');
    await txn.delete('classes');
    await txn.delete('sheets');
    for (final c in data.classes) {
      await txn.insert('classes', _classRow(c));
    }
    for (final s in data.sheets) {
      await txn.insert('sheets', _sheetRow(s));
    }
    for (final e in data.exams) {
      await txn.insert('exams', _examRow(e));
    }
    for (final r in data.results) {
      await txn.insert('results', _resultRow(r), conflictAlgorithm: ConflictAlgorithm.replace);
    }
  });
}

/// In-memory store for tests.
class MemoryStore implements ResultStore {
  final Map<String, Map<String, dynamic>> exams = {};
  final Map<String, Map<String, dynamic>> results = {};
  final Map<String, Map<String, dynamic>> classes = {};
  final Map<String, Map<String, dynamic>> sheets = {};
  final Map<String, Uint8List> images = {};

  @override
  Future<StoredData> loadAll() async => StoredData(
    [for (final j in exams.values) Exam.fromJson(j)],
    [for (final j in results.values) StudentResult.fromJson(j)],
    [for (final j in classes.values) ClassList.fromJson(j)],
    [for (final j in sheets.values) SavedSheet.fromJson(j)],
  );

  @override
  Future<void> upsertExam(Exam exam) async => exams[exam.id] = jsonDecode(jsonEncode(exam.toJson()));

  @override
  Future<void> upsertResults(List<StudentResult> list) async {
    for (final r in list) {
      results[r.id] = jsonDecode(jsonEncode(r.toJson()));
    }
  }

  @override
  Future<void> deleteExam(String examId) async {
    exams.remove(examId);
    results.removeWhere((_, r) => r['examId'] == examId);
  }

  @override
  Future<void> deleteResult(String resultId) async {
    results.remove(resultId);
    images.remove(resultId);
  }

  @override
  Future<void> upsertClass(ClassList c) async => classes[c.id] = jsonDecode(jsonEncode(c.toJson()));

  @override
  Future<void> deleteClass(String classId) async => classes.remove(classId);

  @override
  Future<void> upsertSheet(SavedSheet s) async => sheets[s.id] = jsonDecode(jsonEncode(s.toJson()));

  @override
  Future<void> deleteSheet(String sheetId) async => sheets.remove(sheetId);

  @override
  Future<void> saveSheetImage(String resultId, Uint8List jpg) async => images[resultId] = jpg;

  @override
  Future<Uint8List?> loadSheetImage(String resultId) async => images[resultId];

  @override
  Future<void> deleteSheetImage(String resultId) async => images.remove(resultId);

  @override
  Future<void> mergeAll(StoredData data) async {
    for (final c in data.classes) {
      await upsertClass(c);
    }
    for (final s in data.sheets) {
      await upsertSheet(s);
    }
    for (final e in data.exams) {
      await upsertExam(e);
    }
    await upsertResults(data.results);
  }

  @override
  Future<void> replaceAll(StoredData data) async {
    exams.clear();
    results.clear();
    classes.clear();
    sheets.clear();
    images.clear();
    await mergeAll(data);
  }
}
