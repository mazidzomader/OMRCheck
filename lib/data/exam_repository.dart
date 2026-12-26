import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'models/class_list.dart';
import 'models/exam.dart';
import 'models/saved_sheet.dart';
import 'models/student_result.dart';
import 'stores.dart';

export 'stores.dart' show MemoryStore, ResultStore, SqliteStore, StoredData;

/// Why a sheet waits in the review queue.
enum ReviewReason { rollUnreadable, setUnreadable, unclearAnswers, duplicateRoll, notInClass }

/// Holds all exams, class lists and results in memory and persists every change.
class ExamRepository extends ChangeNotifier {
  ExamRepository(this._store);

  final ResultStore _store;
  final List<Exam> _exams = [];
  final List<StudentResult> _results = [];
  final List<ClassList> _classes = [];
  final List<SavedSheet> _sheets = [];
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

  /// All results for one exam, newest first, including those waiting for review.
  List<StudentResult> resultsFor(String examId) =>
      _results.where((r) => r.examId == examId).toList()..sort((a, b) => b.scannedAt.compareTo(a.scannedAt));

  /// Results that count: everything except the review queue.
  List<StudentResult> checkedResultsFor(String examId) {
    final exam = examById(examId);
    if (exam == null) return const [];
    return resultsFor(examId).where((r) => !exam.isPending(r)).toList();
  }

  /// The review queue, oldest first so sheets come up in the order they were marked.
  List<StudentResult> pendingResultsFor(String examId) {
    final exam = examById(examId);
    if (exam == null) return const [];
    return resultsFor(examId).where(exam.isPending).toList().reversed.toList();
  }

  StudentResult? resultById(String id) {
    for (final r in _results) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// A checked result already saved for this roll, if any.
  StudentResult? resultWithStudentId(String examId, String studentId, {String? exceptId}) {
    if (studentId.isEmpty || studentId.contains('?')) return null;
    final key = normalizeRoll(studentId);
    for (final r in _results) {
      if (r.examId == examId && r.id != exceptId && !r.pending && normalizeRoll(r.studentId) == key) return r;
    }
    return null;
  }

  /// What the teacher has to look at before [r] can count.
  List<ReviewReason> reviewReasons(Exam exam, StudentResult r) {
    final cls = classById(exam.classId);
    return [
      if (exam.config.hasIdBlock && (r.studentId.isEmpty || r.studentId.contains('?'))) ReviewReason.rollUnreadable,
      if (exam.hasSets && r.setIndex == null) ReviewReason.setUnreadable,
      if (r.flagged.isNotEmpty) ReviewReason.unclearAnswers,
      if (resultWithStudentId(exam.id, r.studentId, exceptId: r.id) != null) ReviewReason.duplicateRoll,
      if (cls != null &&
          exam.config.hasIdBlock &&
          r.studentId.isNotEmpty &&
          !r.studentId.contains('?') &&
          cls.studentWithRoll(r.studentId) == null)
        ReviewReason.notInClass,
    ];
  }

  // Classes.

  /// Alphabetical.
  List<ClassList> get classes =>
      List.of(_classes)..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  ClassList? classById(String? id) {
    if (id == null) return null;
    for (final c in _classes) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Students on the exam's class list with no sheet marked yet, whether
  /// checked or still in the review queue.
  List<Student> missingStudents(Exam exam) {
    final cls = classById(exam.classId);
    if (cls == null) return const [];
    final marked = {for (final r in _results.where((r) => r.examId == exam.id)) normalizeRoll(r.studentId)};
    return cls.students.where((s) => !marked.contains(normalizeRoll(s.roll))).toList();
  }

  /// The name to show for a result: what the teacher typed, else the class list.
  String studentName(Exam exam, StudentResult r) {
    if (r.studentName.isNotEmpty) return r.studentName;
    return classById(exam.classId)?.studentWithRoll(r.studentId)?.name ?? '';
  }

  Future<void> upsertClass(ClassList c) async {
    final i = _classes.indexWhere((x) => x.id == c.id);
    i >= 0 ? _classes[i] = c : _classes.add(c);
    notifyListeners();
    await _store.upsertClass(c);
  }

  /// Deletes the class list. Exams and results stay; the exams are unlinked.
  Future<void> deleteClass(String id) async {
    _classes.removeWhere((c) => c.id == id);
    final linked = <Exam>[];
    for (var i = 0; i < _exams.length; i++) {
      if (_exams[i].classId != id) continue;
      _exams[i] = _exams[i].copyWith(clearClass: true);
      linked.add(_exams[i]);
    }
    notifyListeners();
    for (final e in linked) {
      await _store.upsertExam(e);
    }
    await _store.deleteClass(id);
  }

  // Sheets the app didn't print.

  /// Newest first.
  List<SavedSheet> get sheets => List.unmodifiable(_sheets.reversed);

  Future<void> upsertSheet(SavedSheet s) async {
    final i = _sheets.indexWhere((x) => x.id == s.id);
    i >= 0 ? _sheets[i] = s : _sheets.add(s);
    notifyListeners();
    await _store.upsertSheet(s);
  }

  /// Exams made with the sheet keep their own copy of its layout.
  Future<void> deleteSheet(String id) async {
    _sheets.removeWhere((s) => s.id == id);
    notifyListeners();
    await _store.deleteSheet(id);
  }

  // Backup.

  /// Everything currently held, e.g. for a backup.
  StoredData get snapshot => StoredData(List.of(_exams), List.of(_results), List.of(_classes), List.of(_sheets));

  Future<void> load() async {
    final data = await _store.loadAll();
    _exams
      ..clear()
      ..addAll(data.exams);
    _results
      ..clear()
      ..addAll(data.results);
    _classes
      ..clear()
      ..addAll(data.classes);
    _sheets
      ..clear()
      ..addAll(data.sheets);
    _loaded = true;
    notifyListeners();
  }

  /// Restores a backup, replacing everything or adding to what is here.
  Future<void> restore(StoredData backup, {required bool replace}) async {
    replace ? await _store.replaceAll(backup) : await _store.mergeAll(backup);
    await load();
  }

  static final _rnd = math.Random();
  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rnd.nextInt(1 << 20).toRadixString(36)}';

  Future<void> upsertExam(Exam exam) async {
    final i = _exams.indexWhere((e) => e.id == exam.id);
    final changed = <StudentResult>[];
    if (i >= 0) {
      final old = _exams[i];
      _exams[i] = exam;
      if (old.config.questionCount != exam.config.questionCount) {
        // Keep stored answers aligned with the new question count.
        final n = exam.config.questionCount;
        for (var r = 0; r < _results.length; r++) {
          final res = _results[r];
          if (res.examId != exam.id) continue;
          _results[r] = res.copyWith(
            answers: [for (var q = 0; q < n; q++) q < res.answers.length ? res.answers[q] : -1],
            flagged: [
              for (final q in res.flagged)
                if (q < n) q,
            ],
          );
          changed.add(_results[r]);
        }
      }
    } else {
      _exams.add(exam);
    }
    notifyListeners();
    await _store.upsertExam(exam);
    if (changed.isNotEmpty) await _store.upsertResults(changed);
  }

  Future<void> deleteExam(String id) async {
    _exams.removeWhere((e) => e.id == id);
    _results.removeWhere((r) => r.examId == id);
    notifyListeners();
    await _store.deleteExam(id);
  }

  /// Saves a result and, when given, the photo of its sheet.
  Future<void> upsertResult(StudentResult result, {Uint8List? sheetJpg}) async {
    final i = _results.indexWhere((r) => r.id == result.id);
    if (i >= 0) {
      _results[i] = result;
    } else {
      _results.add(result);
    }
    notifyListeners();
    await _store.upsertResults([result]);
    if (sheetJpg != null) await _store.saveSheetImage(result.id, sheetJpg);
  }

  Future<Uint8List?> sheetImage(String resultId) => _store.loadSheetImage(resultId);

  Future<void> deleteSheetImage(String resultId) => _store.deleteSheetImage(resultId);

  Future<void> deleteResult(String id) async {
    _results.removeWhere((r) => r.id == id);
    notifyListeners();
    await _store.deleteResult(id);
  }
}
