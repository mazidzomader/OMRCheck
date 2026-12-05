import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'models/exam.dart';
import 'models/student_result.dart';
import 'stores.dart';

export 'stores.dart' show MemoryStore, ResultStore, SqliteStore, StoredData;

/// Holds all exams and results in memory and persists every change.
class ExamRepository extends ChangeNotifier {
  ExamRepository(this._store);

  final ResultStore _store;
  final List<Exam> _exams = [];
  final List<StudentResult> _results = [];
  bool _loaded = false;

  bool get isLoaded => _loaded;

  /// Newest first.
  List<Exam> get exams => List.unmodifiable(_exams.reversed);

  Exam? examById(String id) {
    for (final e in _exams) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Results for one exam, newest first.
  List<StudentResult> resultsFor(String examId) =>
      _results.where((r) => r.examId == examId).toList()..sort((a, b) => b.scannedAt.compareTo(a.scannedAt));

  StudentResult? resultWithStudentId(String examId, String studentId) {
    if (studentId.isEmpty || studentId.contains('?')) return null;
    for (final r in _results) {
      if (r.examId == examId && r.studentId == studentId) return r;
    }
    return null;
  }

  /// Everything currently held, e.g. for a backup.
  StoredData get snapshot => StoredData(List.of(_exams), List.of(_results));

  Future<void> load() async {
    final data = await _store.loadAll();
    _exams
      ..clear()
      ..addAll(data.exams);
    _results
      ..clear()
      ..addAll(data.results);
    _loaded = true;
    notifyListeners();
  }

  /// Restores a backup, replacing everything or merging into what is here.
  Future<void> restore(StoredData backup, {required bool replace}) async {
    final data = replace ? backup : _merge(snapshot, backup);
    await _store.replaceAll(data);
    await load();
  }

  static StoredData _merge(StoredData current, StoredData backup) {
    final exams = {for (final e in current.exams) e.id: e, for (final e in backup.exams) e.id: e};
    final results = {for (final r in current.results) r.id: r, for (final r in backup.results) r.id: r};
    return StoredData(exams.values.toList(), results.values.toList());
  }

  static final _rnd = math.Random();
  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rnd.nextInt(1 << 20).toRadixString(36)}';

  Future<void> upsertExam(Exam exam) async {
    final i = _exams.indexWhere((e) => e.id == exam.id);
    if (i >= 0) {
      final old = _exams[i];
      _exams[i] = exam;
      if (old.config.questionCount != exam.config.questionCount) {
        // Keep stored answers aligned with the new question count.
        final changed = <StudentResult>[];
        for (var r = 0; r < _results.length; r++) {
          final res = _results[r];
          if (res.examId != exam.id) continue;
          final n = exam.config.questionCount;
          _results[r] = res.copyWith(
            answers: [for (var q = 0; q < n; q++) q < res.answers.length ? res.answers[q] : -1],
          );
          changed.add(_results[r]);
        }
        notifyListeners();
        await _store.upsertExam(exam);
        await _store.upsertResults(changed);
        return;
      }
    } else {
      _exams.add(exam);
    }
    notifyListeners();
    await _store.upsertExam(exam);
  }

  Future<void> deleteExam(String id) async {
    _exams.removeWhere((e) => e.id == id);
    _results.removeWhere((r) => r.examId == id);
    notifyListeners();
    await _store.deleteExam(id);
  }

  Future<void> upsertResult(StudentResult result) async {
    final i = _results.indexWhere((r) => r.id == result.id);
    if (i >= 0) {
      _results[i] = result;
    } else {
      _results.add(result);
    }
    notifyListeners();
    await _store.upsertResults([result]);
  }

  Future<void> deleteResult(String id) async {
    _results.removeWhere((r) => r.id == id);
    notifyListeners();
    await _store.deleteResult(id);
  }
}
