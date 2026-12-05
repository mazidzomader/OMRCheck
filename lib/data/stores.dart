import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'models/exam.dart';
import 'models/student_result.dart';

/// Everything saved on the device.
class StoredData {
  const StoredData(this.exams, this.results);
  final List<Exam> exams;
  final List<StudentResult> results;
}

/// Where exams and results live. Every change is saved row by row, so one
/// unreadable record can never wipe the others.
abstract class ResultStore {
  Future<StoredData> loadAll();
  Future<void> upsertExam(Exam exam);
  Future<void> upsertResults(List<StudentResult> results);
  Future<void> deleteExam(String examId);
  Future<void> deleteResult(String resultId);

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
  static const _schemaVersion = 1;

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
      },
    );
    final store = SqliteStore._(db);
    await store._migrateFromSharedPreferences();
    return store;
  }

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
    return StoredData(exams, results);
  }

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

  @override
  Future<void> upsertExam(Exam exam) =>
      _db.insert('exams', _examRow(exam), conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<void> upsertResults(List<StudentResult> results) async {
    final batch = _db.batch();
    for (final r in results) {
      batch.insert('results', _resultRow(r), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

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

  @override
  Future<StoredData> loadAll() async => StoredData(
    [for (final j in exams.values) Exam.fromJson(j)],
    [for (final j in results.values) StudentResult.fromJson(j)],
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
  Future<void> deleteResult(String resultId) async => results.remove(resultId);

  @override
  Future<void> replaceAll(StoredData data) async {
    exams.clear();
    results.clear();
    for (final e in data.exams) {
      await upsertExam(e);
    }
    await upsertResults(data.results);
  }
}
