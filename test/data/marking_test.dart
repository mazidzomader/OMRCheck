import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:omr_check/core/grading/answer_codes.dart';
import 'package:omr_check/core/omr/omr_engine.dart';
import 'package:omr_check/core/omr/scan_result.dart';
import 'package:omr_check/core/omr/sheet_config.dart';
import 'package:omr_check/core/omr/sheet_layout.dart';
import 'package:omr_check/data/exam_repository.dart';
import 'package:omr_check/data/marking.dart';
import 'package:omr_check/data/models/class_list.dart';
import 'package:omr_check/data/models/exam.dart';

import '../support/synthetic_sheet.dart';

void main() {
  const config = SheetConfig(questionCount: 20, idDigits: 4);
  final layout = SheetLayout(config);

  /// A real scan of a drawn sheet, through the whole engine.
  ScanResult scan(String roll, {int option = 1, int? twoMarksAt, int seed = 1}) {
    final sheet = renderSheet(
      layout,
      seed: seed,
      questionMarks: {
        for (var q = 0; q < 20; q++) (q, option): MarkStyle.full,
        if (twoMarksAt != null) (twoMarksAt, 3): MarkStyle.full,
      },
      idMarks: {
        for (var d = 0; d < 4; d++)
          if (roll[d] != ' ') (d, int.parse(roll[d])): MarkStyle.full,
      },
    );
    final photo = photograph(sheet, corners: uprightCorners(), seed: seed);
    return OmrEngine.processRequest(ScanRequest(Uint8List.fromList(img.encodeJpg(photo)), layout.template));
  }

  late ExamRepository repo;
  late Exam exam;
  setUp(() async {
    repo = ExamRepository(MemoryStore());
    await repo.load();
    exam = Exam.create(id: 'e', name: 'Quiz', config: config).copyWith(keys: [List.filled(20, keyOf(1))]);
    await repo.upsertExam(exam);
  });

  test('a clear sheet counts at once and keeps its photo', () async {
    final o = await saveBatchScan(repo, exam, scan('0007'));
    expect(o.status, BatchStatus.saved);
    expect(repo.checkedResultsFor('e').single.studentId, '0007');
    expect(await repo.sheetImage(o.result.id), isNotNull);
  });

  test('two marks, an unread roll or a repeated roll wait for the teacher', () async {
    await saveBatchScan(repo, exam, scan('0007'));
    expect((await saveBatchScan(repo, exam, scan('0008', twoMarksAt: 4))).status, BatchStatus.toCheck);
    final unread = await saveBatchScan(repo, exam, scan('00 9'));
    expect(unread.status, BatchStatus.toCheck);
    expect(unread.result.studentId, '00?9');
    // Another student who filled in roll 7 by mistake must not replace the first.
    expect((await saveBatchScan(repo, exam, scan('0007', option: 2))).status, BatchStatus.toCheck);
    expect(repo.checkedResultsFor('e'), hasLength(1));
    expect(repo.checkedResultsFor('e').single.answers.first, 1);
    expect(repo.pendingResultsFor('e'), hasLength(3));
  });

  test('photographing the same sheet again adds nothing', () async {
    final first = await saveBatchScan(repo, exam, scan('0007'));
    final again = await saveBatchScan(repo, exam, scan('0007', seed: 9), previous: first.result);
    expect(again.status, BatchStatus.sameSheet);
    expect(repo.checkedResultsFor('e'), hasLength(1));
    expect(repo.pendingResultsFor('e'), isEmpty);
  });

  test('a roll that is not on the class list waits', () async {
    await repo.upsertClass(
      ClassList(
        id: 'c',
        name: '9A',
        createdAt: DateTime(2026),
        students: [Student(roll: '7', name: 'Rafi')],
      ),
    );
    final withClass = exam.copyWith(classId: 'c');
    await repo.upsertExam(withClass);
    expect((await saveBatchScan(repo, withClass, scan('0007'))).status, BatchStatus.saved);
    expect((await saveBatchScan(repo, withClass, scan('0070'))).status, BatchStatus.toCheck);
  });

  test('low-end mode keeps photos only for sheets waiting to be checked', () async {
    final ok = await saveBatchScan(repo, exam, scan('0007'), keepAllImages: false);
    final doubtful = await saveBatchScan(repo, exam, scan('0008', twoMarksAt: 4), keepAllImages: false);
    expect(await repo.sheetImage(ok.result.id), isNull);
    expect(await repo.sheetImage(doubtful.result.id), isNotNull);
  });
}
