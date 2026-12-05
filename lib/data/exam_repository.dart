import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/exam.dart';
import 'models/student_result.dart';

/// Abstract key-value store so the repository can be tested without plugins.
abstract class JsonStore {
  Future<String?> read();
  Future<void> write(String json);
}

class SharedPrefsStore implements JsonStore {
  static const _key = 'omrcheck.data.v1';

  @override
  Future<String?> read() async => (await SharedPreferences.getInstance()).getString(_key);

  @override
  Future<void> write(String json) async => (await SharedPreferences.getInstance()).setString(_key, json);
}

class MemoryStore implements JsonStore {
  MemoryStore([this.value]);
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String json) async => value = json;
}

/// Holds all exams and results in memory and persists every change.
class ExamRepository extends ChangeNotifier {
  ExamRepository(this._store);

  final JsonStore _store;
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

  Future<void> load() async {
    final raw = await _store.read();
    _exams.clear();
    _results.clear();
    if (raw != null && raw.isNotEmpty) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        _exams.addAll((j['exams'] as List).map((e) => Exam.fromJson(e as Map<String, dynamic>)));
        _results.addAll((j['results'] as List).map((e) => StudentResult.fromJson(e as Map<String, dynamic>)));
      } catch (e) {
        debugPrint('OMRCheck: could not read saved data: $e');
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    notifyListeners();
    await _store.write(
      jsonEncode({
        'version': 1,
        'exams': [for (final e in _exams) e.toJson()],
        'results': [for (final r in _results) r.toJson()],
      }),
    );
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
        for (var r = 0; r < _results.length; r++) {
          final res = _results[r];
          if (res.examId != exam.id) continue;
          final n = exam.config.questionCount;
          _results[r] = res.copyWith(
            answers: [for (var q = 0; q < n; q++) q < res.answers.length ? res.answers[q] : -1],
          );
        }
      }
    } else {
      _exams.add(exam);
    }
    await _save();
  }

  Future<void> deleteExam(String id) async {
    _exams.removeWhere((e) => e.id == id);
    _results.removeWhere((r) => r.examId == id);
    await _save();
  }

  Future<void> upsertResult(StudentResult result) async {
    final i = _results.indexWhere((r) => r.id == result.id);
    if (i >= 0) {
      _results[i] = result;
    } else {
      _results.add(result);
    }
    await _save();
  }

  Future<void> deleteResult(String id) async {
    _results.removeWhere((r) => r.id == id);
    await _save();
  }
}
