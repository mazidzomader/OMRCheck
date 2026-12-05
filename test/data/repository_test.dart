import 'package:flutter_test/flutter_test.dart';
import 'package:omr_check/core/grading/answer_codes.dart';
import 'package:omr_check/core/omr/sheet_config.dart';
import 'package:omr_check/data/csv_export.dart';
import 'package:omr_check/data/exam_repository.dart';
import 'package:omr_check/data/exam_stats.dart';
import 'package:omr_check/data/models/exam.dart';
import 'package:omr_check/data/models/student_result.dart';

Exam _exam() => Exam.create(
  id: 'e1',
  name: 'Physics, Test "3"',
  config: const SheetConfig(questionCount: 4, optionCount: 4, idDigits: 3),
).copyWith(answerKey: [0, 1, 2, 3], negativeMark: 0.25);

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

    await repo.upsertExam(repo.examById('e1')!.copyWith(answerKey: [0, 0, 0, 0]));
    expect(repo.examById('e1')!.gradeAnswers(repo.resultsFor('e1').single.answers).score, 4);
  });

  test('changing question count resizes key and stored answers', () async {
    final repo = ExamRepository(MemoryStore());
    await repo.load();
    await repo.upsertExam(_exam());
    await repo.upsertResult(_result('r1', '101', [0, 1, 2, 3]));
    final e = repo.examById('e1')!;
    await repo.upsertExam(e.copyWith(config: e.config.copyWith(questionCount: 6)));
    expect(repo.examById('e1')!.answerKey, [0, 1, 2, 3, keyUnset, keyUnset]);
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

  test('corrupt storage loads as empty instead of crashing', () async {
    final repo = ExamRepository(MemoryStore('{not json'));
    await repo.load();
    expect(repo.isLoaded, isTrue);
    expect(repo.exams, isEmpty);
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

    final csv = buildResultsCsv(exam.copyWith(), [...results, _result('r3', '=cmd', [0, 0, 0, 0])]);
    final lines = csv.substring(1).trim().split('\r\n');
    expect(lines[0], startsWith('Student ID,Name,Score'));
    expect(lines[1], startsWith('KEY,'));
    expect(lines[1], contains('A,B,C,D'));
    // Rows sorted by student ID: 101, 102, =cmd.
    expect(lines[2], startsWith('101,,0.50,4,'));
    expect(lines[2], contains('B,B,,*'));
    expect(lines[4], startsWith("'=cmd,"), reason: 'formula injection is neutralised');
  });
}
