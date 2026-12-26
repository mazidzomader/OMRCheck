import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:omr_check/core/grading/answer_codes.dart';
import 'package:omr_check/core/omr/sheet_config.dart';
import 'package:omr_check/data/backup.dart';
import 'package:omr_check/data/csv_export.dart';
import 'package:omr_check/data/exam_repository.dart';
import 'package:omr_check/data/exam_stats.dart';
import 'package:omr_check/data/models/exam.dart';
import 'package:omr_check/data/models/student_result.dart';

Exam _exam() =>
    Exam.create(
      id: 'e1',
      name: 'Physics, Test "3"',
      config: const SheetConfig(questionCount: 4, optionCount: 4, idDigits: 3),
    ).copyWith(
      keys: [
        [keyOf(0), keyOf(1), keyOf(2), keyOf(3)],
      ],
      negativeMark: 0.25,
    );

StudentResult _result(String id, String sid, List<int> answers) =>
    StudentResult(id: id, examId: 'e1', studentId: sid, answers: answers, scannedAt: DateTime(2026, 12, 5));

void main() {
  test('persists and reloads exams and results', () async {
    final store = MemoryStore();
    final repo = ExamRepository(store);
    await repo.load();
    await repo.upsertExam(_exam());
    await repo.upsertResult(_result('r1', '101', [0, 1, answerBlank, answerMultiple]));

    final reloaded = ExamRepository(store);
    await reloaded.load();
    expect(reloaded.exams.single.name, 'Physics, Test "3"');
    expect(reloaded.exams.single.negativeMark, 0.25);
    expect(reloaded.resultsFor('e1').single.answers, [0, 1, answerBlank, answerMultiple]);
    expect(reloaded.resultWithStudentId('e1', '101'), isNotNull);
  });

  test('changing the key regrades saved results', () async {
    final repo = ExamRepository(MemoryStore());
    await repo.load();
    await repo.upsertExam(_exam());
    await repo.upsertResult(_result('r1', '101', [0, 0, 0, 0]));
    expect(repo.examById('e1')!.gradeAnswers(repo.resultsFor('e1').single.answers).score, 1 - 3 * 0.25);

    await repo.upsertExam(
      repo
          .examById('e1')!
          .copyWith(
            keys: [
              [keyOf(0), keyOf(0), keyOf(0), keyOf(0)],
            ],
          ),
    );
    expect(repo.examById('e1')!.gradeAnswers(repo.resultsFor('e1').single.answers).score, 4);
  });

  test('changing question count resizes key and stored answers', () async {
    final repo = ExamRepository(MemoryStore());
    await repo.load();
    await repo.upsertExam(_exam());
    await repo.upsertResult(_result('r1', '101', [0, 1, 2, 3]));
    final e = repo.examById('e1')!;
    await repo.upsertExam(e.copyWith(config: e.config.copyWith(questionCount: 6)));
    expect(repo.examById('e1')!.keys.single, [keyOf(0), keyOf(1), keyOf(2), keyOf(3), keyUnset, keyUnset]);
    expect(repo.resultsFor('e1').single.answers.length, 6);
  });

  test('deleting an exam removes its results', () async {
    final repo = ExamRepository(MemoryStore());
    await repo.load();
    await repo.upsertExam(_exam());
    await repo.upsertResult(_result('r1', '101', [0, 1, 2, 3]));
    await repo.deleteExam('e1');
    expect(repo.exams, isEmpty);
    expect(repo.resultsFor('e1'), isEmpty);
  });

  test('saving one record never rewrites or drops the others', () async {
    final store = MemoryStore();
    final repo = ExamRepository(store);
    await repo.load();
    await repo.upsertExam(_exam());
    await repo.upsertResult(_result('r1', '101', [0, 1, 2, 3]));
    await repo.upsertResult(_result('r2', '102', [0, 0, 0, 0]));
    await repo.deleteResult('r1');
    expect(store.results.keys, ['r2']);
    expect(store.exams.keys, ['e1']);
  });

  group('backup file', () {
    Future<ExamRepository> filled() async {
      final repo = ExamRepository(MemoryStore());
      await repo.load();
      await repo.upsertExam(_exam());
      await repo.upsertResult(_result('r1', '101', [0, 1, 2, 3]));
      return repo;
    }

    test('round trip: everything comes back on a fresh install', () async {
      final bytes = encodeBackup((await filled()).snapshot);
      final fresh = ExamRepository(MemoryStore());
      await fresh.load();
      await fresh.restore(decodeBackup(bytes), replace: true);
      expect(fresh.exams.single.name, 'Physics, Test "3"');
      expect(fresh.exams.single.keys, _exam().keys);
      expect(fresh.exams.single.negativeMark, 0.25);
      expect(fresh.resultsFor('e1').single.answers, [0, 1, 2, 3]);
      expect(fresh.exams.single.gradeAnswers([0, 1, 2, 3]).score, 4);
    });

    test('merge keeps what is on the phone; replace does not', () async {
      final backup = decodeBackup(encodeBackup((await filled()).snapshot));
      Future<ExamRepository> phone() async {
        final repo = ExamRepository(MemoryStore());
        await repo.load();
        await repo.upsertExam(Exam.create(id: 'other', name: 'Other', config: const SheetConfig(questionCount: 5)));
        return repo;
      }

      final merged = await phone();
      await merged.restore(backup, replace: false);
      expect(merged.exams.map((e) => e.id).toSet(), {'e1', 'other'});

      final replaced = await phone();
      await replaced.restore(backup, replace: true);
      expect(replaced.exams.map((e) => e.id).toSet(), {'e1'});
    });

    test('rejects files that are not backups, damaged or from a newer version', () {
      Uint8List bytes(String s) => Uint8List.fromList(utf8.encode(s));
      expect(() => decodeBackup(bytes('hello')), throwsA(isA<BackupException>()));
      expect(() => decodeBackup(bytes('{"format":"something-else"}')), throwsA(isA<BackupException>()));
      expect(
        () => decodeBackup(bytes('{"format":"omrcheck-backup","formatVersion":1,"exams":[{"id":1}],"results":[]}')),
        throwsA(isA<BackupException>()),
      );
      expect(
        () => decodeBackup(bytes('{"format":"omrcheck-backup","formatVersion":99,"exams":[],"results":[]}')),
        throwsA(isA<BackupException>().having((e) => e.problem, 'problem', BackupProblem.newerVersion)),
      );
    });
  });

  test('stats and CSV', () {
    final exam = _exam();
    final results = [
      _result('r1', '102', [0, 1, 2, 3]),
      _result('r2', '101', [1, 1, answerBlank, answerMultiple]),
    ];
    final s = ExamStats.of(exam, results);
    expect(s.count, 2);
    expect(s.highest, 4);
    expect(s.lowest, 1 - 2 * 0.25);
    expect(s.questionCorrectRate[0], 0.5);
    expect(s.optionCounts[0], [1, 1, 0, 0]);

    final csv = buildResultsCsv(exam.copyWith(), [
      ...results,
      _result('r3', '=cmd', [0, 0, 0, 0]),
    ]);
    final lines = csv.substring(1).trim().split('\r\n');
    expect(lines[0], startsWith('Student ID,Name,Score'));
    expect(lines[1], startsWith('KEY,'));
    expect(lines[1], contains('A,B,C,D'));
    // Rows sorted by student ID: 101, 102, =cmd.
    expect(lines[2], startsWith('101,,0.5,4,'));
    expect(lines[2], contains('B,B,,*'));
    expect(lines[4], startsWith("'=cmd,"), reason: 'formula injection is neutralised');
  });

  test('sets: each result is graded with its own set key', () {
    final exam =
        Exam.create(
          id: 'e2',
          name: '',
          config: const SheetConfig(questionCount: 2, optionCount: 4, idDigits: 0, hasSetCode: true),
        ).copyWith(
          keys: [
            [keyOf(0), keyOf(1)],
            [keyOf(1), keyOf(0)],
            [keyOf(2), keyOf(2)],
            [keyOf(3), keyOf(3)],
          ],
        );
    expect(exam.displayName, 'Untitled exam');
    expect(exam.gradeAnswers([0, 1], setIndex: 0).score, 2);
    expect(exam.gradeAnswers([0, 1], setIndex: 1).score, 0);
    expect(exam.gradeAnswers([1, 0], setIndex: 1).score, 2);
    final back = Exam.fromJson(exam.toJson());
    expect(back.keys, exam.keys);
    expect(back.template.setBubbles.length, 4);
  });

  test('old saved exams (single option-index key) still load', () {
    final legacy = {
      'id': 'old',
      'name': 'Old',
      'config': {'questionCount': 3, 'optionCount': 4, 'idDigits': 2},
      'answerKey': [2, -1, 0],
      'createdAt': '2026-12-05T10:00:00.000',
    };
    final e = Exam.fromJson(legacy);
    expect(e.keys.single, [keyOf(2), keyUnset, keyOf(0)]);
    expect(e.gradeAnswers([2, 1, 0]).score, 2);
    expect(e.gradeAnswers([2, 1, 0]).maxScore, 2);
  });

  test('old saved exam with more than 100 questions still loads', () {
    final e = Exam.fromJson({
      'id': 'big',
      'name': 'Big',
      'config': {'questionCount': 144, 'optionCount': 4, 'idDigits': 0},
      'answerKey': List.filled(144, 0),
      'createdAt': '2026-12-05T10:00:00.000',
    });
    expect(e.template.questionBubbles.length, 144);
  });

  test('stats: pass rate', () {
    final exam = _exam().copyWith(passPercent: 50);
    final s = ExamStats.of(exam, [
      _result('r1', '1', [0, 1, 2, 3]),
      _result('r2', '2', [0, 1, answerBlank, answerBlank]),
      _result('r3', '3', [answerBlank, answerBlank, answerBlank, answerBlank]),
    ]);
    expect(s.passCount, 2);
    expect(s.passRate.round(), 67);
  });
}
