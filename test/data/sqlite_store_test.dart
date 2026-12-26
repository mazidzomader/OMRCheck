import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:omr_check/core/grading/answer_codes.dart';
import 'package:omr_check/core/omr/sheet_config.dart';
import 'package:omr_check/data/backup.dart';
import 'package:omr_check/data/exam_repository.dart';
import 'package:omr_check/data/models/class_list.dart';
import 'package:omr_check/data/models/exam.dart';
import 'package:omr_check/data/models/saved_sheet.dart';
import 'package:omr_check/data/models/student_result.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/board_sheet.dart';

/// Runs the real SQLite store (foreign keys, cascades, migration). MemoryStore
/// can't catch mistakes in the SQL itself.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;

  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    dir = await Directory.systemTemp.createTemp('omrcheck_test');
    await databaseFactory.setDatabasesPath(dir.path);
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() async {
    await databaseFactory.deleteDatabase('${dir.path}${Platform.pathSeparator}${SqliteStore.fileName}');
    await dir.delete(recursive: true);
  });

  Exam exam({String id = 'e1', String name = 'Physics'}) =>
      Exam.create(id: id, name: name, config: const SheetConfig(questionCount: 3, idDigits: 2));

  StudentResult result(String id, {String examId = 'e1'}) =>
      StudentResult(id: id, examId: examId, studentId: id, answers: const [0, 1, 2], scannedAt: DateTime(2026, 12, 5));

  test('saving an exam again keeps its results', () async {
    final store = await SqliteStore.open();
    await store.upsertExam(exam());
    await store.upsertResults([result('r1'), result('r2')]);

    await store.upsertExam(
      exam(name: 'Physics (new key)').copyWith(
        keys: [
          [keyOf(0), keyOf(1), keyOf(2)],
        ],
      ),
    );

    final data = await store.loadAll();
    expect(data.exams.single.name, 'Physics (new key)');
    expect(data.results.map((r) => r.id), unorderedEquals(['r1', 'r2']));
    await store.close();
  });

  test('results survive an edit and a restart through the repository', () async {
    var store = await SqliteStore.open();
    var repo = ExamRepository(store);
    await repo.load();
    await repo.upsertExam(exam());
    await repo.upsertResult(result('r1'));
    await repo.upsertExam(repo.examById('e1')!.copyWith(marksPerCorrect: 2));
    await store.close();

    store = await SqliteStore.open();
    repo = ExamRepository(store);
    await repo.load();
    expect(repo.examById('e1')!.marksPerCorrect, 2);
    expect(repo.resultsFor('e1').single.answers, [0, 1, 2]);
    await store.close();
  });

  test('deleting an exam removes only its own results', () async {
    final store = await SqliteStore.open();
    await store.upsertExam(exam());
    await store.upsertExam(exam(id: 'e2'));
    await store.upsertResults([result('r1'), result('r2', examId: 'e2')]);
    await store.deleteExam('e1');
    final data = await store.loadAll();
    expect(data.exams.single.id, 'e2');
    expect(data.results.single.id, 'r2');
    await store.close();
  });

  test('a sheet photo survives editing its result and goes with it when deleted', () async {
    final store = await SqliteStore.open();
    await store.upsertExam(exam());
    await store.upsertResults([result('r1')]);
    await store.saveSheetImage('r1', Uint8List.fromList([1, 2, 3]));
    await store.upsertResults([result('r1').copyWith(edited: true)]);
    await store.upsertExam(exam(name: 'Renamed'));
    expect(await store.loadSheetImage('r1'), [1, 2, 3]);
    await store.deleteResult('r1');
    expect(await store.loadSheetImage('r1'), isNull);
    await store.close();
  });

  test('restoring with Add keeps photos and results that are not in the backup', () async {
    final store = await SqliteStore.open();
    await store.upsertExam(exam());
    await store.upsertResults([result('r1')]);
    await store.saveSheetImage('r1', Uint8List.fromList([7]));
    final cls = ClassList(
      id: 'c1',
      name: '9 A',
      createdAt: DateTime(2026),
      students: const [Student(roll: '1')],
    );
    await store.mergeAll(StoredData([exam(name: 'From backup')], [result('r2')], [cls]));
    final data = await store.loadAll();
    expect(data.exams.single.name, 'From backup');
    expect(data.results.map((r) => r.id), unorderedEquals(['r1', 'r2']));
    expect(data.classes.single.students.single.roll, '1');
    expect(await store.loadSheetImage('r1'), [7]);
    await store.close();
  });

  test('a version 1 database upgrades in place', () async {
    final old = await databaseFactory.openDatabase(
      '${dir.path}${Platform.pathSeparator}${SqliteStore.fileName}',
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('CREATE TABLE exams (id TEXT PRIMARY KEY, created_at TEXT NOT NULL, data TEXT NOT NULL)');
          await db.execute(
            'CREATE TABLE results (id TEXT PRIMARY KEY, exam_id TEXT NOT NULL REFERENCES exams(id) ON DELETE CASCADE, '
            'student_id TEXT NOT NULL, scanned_at TEXT NOT NULL, data TEXT NOT NULL)',
          );
          await db.insert('exams', {'id': 'e1', 'created_at': '2026', 'data': jsonEncode(exam().toJson())});
          await db.insert('results', {
            'id': 'r1',
            'exam_id': 'e1',
            'student_id': '1',
            'scanned_at': '2026',
            'data': jsonEncode(result('r1').toJson()),
          });
        },
      ),
    );
    await old.close();
    final store = await SqliteStore.open();
    final data = await store.loadAll();
    expect((data.exams.length, data.results.length, data.classes.length), (1, 1, 0));
    await store.saveSheetImage('r1', Uint8List.fromList([5]));
    expect(await store.loadSheetImage('r1'), [5]);
    expect(data.sheets, isEmpty);
    await store.close();
  });

  test('a version 2 database gains the sheets table and loses nothing', () async {
    var store = await SqliteStore.open();
    await store.upsertExam(exam());
    await store.upsertResults([result('r1')]);
    await store.saveSheetImage('r1', Uint8List.fromList([5]));
    await store.close();
    final path = '${dir.path}${Platform.pathSeparator}${SqliteStore.fileName}';
    final v2 = await databaseFactory.openDatabase(path);
    await v2.execute('DROP TABLE sheets');
    await v2.execute('PRAGMA user_version = 2');
    await v2.close();

    store = await SqliteStore.open();
    final data = await store.loadAll();
    expect((data.exams.length, data.results.length, data.sheets.length), (1, 1, 0));
    expect(await store.loadSheetImage('r1'), [5]);
    await store.close();
  });

  test('a sheet set up by the teacher and its exam survive a restart and a backup', () async {
    final template = buildBoardTemplate();
    var store = await SqliteStore.open();
    var repo = ExamRepository(store);
    await repo.load();
    await repo.upsertSheet(SavedSheet(id: 's', createdAt: DateTime(2026), template: template));
    await repo.upsertExam(Exam.create(id: 'b', name: 'Board', config: template.config, template: template));
    await repo.upsertExam(repo.examById('b')!.copyWith(marksPerCorrect: 2));
    await store.close();

    store = await SqliteStore.open();
    repo = ExamRepository(store);
    await repo.load();
    expect(repo.sheets.single.name, 'Board');
    expect(repo.examById('b')!.template.picture!.jpg, template.picture!.jpg);

    final backup = decodeBackup(encodeBackup(repo.snapshot));
    await repo.deleteSheet('s');
    expect(repo.sheets, isEmpty);
    expect(repo.examById('b')!.template.isOwnSheet, isFalse, reason: 'the exam keeps its own copy');
    await repo.restore(backup, replace: true);
    expect(repo.sheets.single.template.questionBubbles, hasLength(60));
    await store.close();
  });

  test('data saved by the first version moves into the database once', () async {
    SharedPreferences.setMockInitialValues({
      'omrcheck.data.v1': jsonEncode({
        'exams': [exam().toJson()],
        'results': [result('r1').toJson()],
      }),
    });
    var store = await SqliteStore.open();
    expect((await store.loadAll()).results.single.id, 'r1');
    await store.deleteExam('e1');
    await store.close();

    store = await SqliteStore.open();
    expect((await store.loadAll()).exams, isEmpty, reason: 'a deleted exam must not come back');
    await store.close();
  });
}
