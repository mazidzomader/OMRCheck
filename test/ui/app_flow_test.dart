import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omr_check/core/grading/answer_codes.dart';
import 'package:omr_check/core/omr/sheet_config.dart';
import 'package:omr_check/data/app_lock.dart';
import 'package:omr_check/data/exam_repository.dart';
import 'package:omr_check/data/models/class_list.dart';
import 'package:omr_check/data/models/exam.dart';
import 'package:omr_check/data/models/student_result.dart';
import 'package:omr_check/data/sample_exam.dart';

import '../support/app.dart';

/// An exam with a class, 12 checked sheets and one waiting for a check.
Future<ExamRepository> filledRepo() async {
  final repo = ExamRepository(MemoryStore());
  await repo.load();
  await repo.upsertClass(
    ClassList(
      id: 'c',
      name: 'Class 9, Section A',
      createdAt: DateTime(2026),
      students: [for (var i = 1; i <= 15; i++) Student(roll: '$i', name: 'Student Number $i')],
    ),
  );
  final exam = Exam.create(
    id: 'e',
    name: 'Physics class test 3',
    config: const SheetConfig(questionCount: 10, idDigits: 4),
  ).copyWith(keys: [List.filled(10, keyOf(1))], classId: 'c');
  await repo.upsertExam(exam);
  for (var i = 1; i <= 13; i++) {
    await repo.upsertResult(
      StudentResult(
        id: 'r$i',
        examId: 'e',
        studentId: i == 13 ? '00?3' : i.toString().padLeft(4, '0'),
        answers: [for (var q = 0; q < 10; q++) q < i ? 1 : (q.isEven ? 0 : answerBlank)],
        scannedAt: DateTime(2026, 1, 1, 9, i),
        pending: i == 13,
      ),
    );
  }
  return repo;
}

void main() {
  testWidgets('create an exam, set part of the key, see it on the home screen', (tester) async {
    final (repo, _) = await pumpApp(tester);
    expect(find.text('No exams yet'), findsOneWidget);
    await tester.tap(find.text('New exam'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Exam title (optional)'), 'Chemistry Quiz');
    await tester.enterText(find.widgetWithText(TextField, 'Number of questions'), '10');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('C').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('C').first);
    await tester.pumpAndSettle();
    expect(find.text('Answer key: 1 of 10 set'), findsOneWidget);

    await tester.tap(find.text('Create exam'));
    await tester.pumpAndSettle();
    expect(find.text('Chemistry Quiz'), findsWidgets);
    expect(find.text('Answer key: 1 of 10 set'), findsOneWidget);
    expect(repo.exams.single.keys.single.first, keyOf(2));

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Chemistry Quiz'), findsOneWidget);
    expect(find.text('10 questions'), findsOneWidget);
    expect(find.text('Answer key: 1 of 10 set'), findsOneWidget);
  });

  testWidgets('question count over the one-page limit disables Create', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('New exam'));
    await tester.pumpAndSettle();
    final create = find.widgetWithText(FilledButton, 'Create exam');

    await tester.enterText(find.widgetWithText(TextField, 'Number of questions'), '120');
    await tester.pumpAndSettle();
    expect(find.textContaining('At most 100 questions fit on one A4 page'), findsOneWidget);
    expect(tester.widget<FilledButton>(create).onPressed, isNull);

    await tester.enterText(find.widgetWithText(TextField, 'Number of questions'), '100');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(create).onPressed, isNotNull);
  });

  testWidgets('a sheet waiting for a check is left out until the teacher fixes its roll', (tester) async {
    final (repo, _) = await pumpApp(tester, repo: await filledRepo());
    expect(find.text('12 marked'), findsOneWidget);
    expect(find.text('1 sheet needs checking'), findsOneWidget);

    await tester.tap(find.text('Physics class test 3'));
    await tester.pumpAndSettle();
    expect(find.text('Student Number 3'), findsOneWidget);
    expect(find.text('Student Number 13'), findsNothing);
    await tester.tap(find.text('1 sheet needs checking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check 1 sheet'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Roll'), '0013');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();

    expect(repo.pendingResultsFor('e'), isEmpty);
    expect(repo.checkedResultsFor('e'), hasLength(13));
    expect(find.text('Student Number 13'), findsOneWidget);
    // Rolls 14 and 15 have no sheet.
    await tester.tap(find.text('2 students have no sheet'));
    await tester.pumpAndSettle();
    expect(find.text('Student Number 14'), findsOneWidget);
    expect(find.text('Student Number 13'), findsNothing);
  });

  testWidgets('the sample sheet is read and marked from the introduction', (tester) async {
    final (repo, settings) = await pumpApp(tester, prefs: const {});
    expect(find.text('Mark answer sheets with this phone'), findsOneWidget);
    // Reading runs in a real isolate.
    await tester.runAsync(() async {
      await tester.tap(find.text('Try with a sample sheet'));
      for (var i = 0; i < 100 && repo.exams.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    await tester.pumpAndSettle();
    expect(find.text('Check and save'), findsOneWidget);
    // The flow was started in the real event loop and goes on there.
    Future<void> step(Finder button) async {
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
    }

    await step(find.byType(FilledButton).last);

    final exam = repo.exams.single;
    final result = repo.checkedResultsFor(exam.id).single;
    expect(result.studentId, SampleExam.roll);
    expect(result.answers, SampleExam.studentAnswers);
    expect(exam.gradeResult(result).score, 25);

    await step(find.byType(BackButton));
    expect(settings.onboarded, isTrue);
    expect(repo.exams, hasLength(1), reason: 'the practice exam stays');
    expect(find.text('Exams'), findsOneWidget);
  });

  testWidgets('the app lock covers the app until the right PIN', (tester) async {
    await pumpApp(tester, prefs: {'settings.onboarded': true, 'settings.pin': PinHash.create('2580').toString()});
    expect(find.text('Enter your PIN to see your exams.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'PIN'), '1111');
    await tester.pump();
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    expect(find.text('That PIN is not right.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'PIN'), '2580');
    await tester.pump();
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your PIN to see your exams.'), findsNothing);
    expect(find.text('Exams'), findsOneWidget);
  });

  // Every main screen on the smallest phone, at the largest text, in both
  // languages. An overflow fails the test.
  for (final (language, openMenu) in [('en', 'Question analysis'), ('bn', 'প্রশ্ন বিশ্লেষণ')]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('screens fit a 360 dp phone: $language, text ×$scale', (tester) async {
        final (repo, _) = await pumpApp(
          tester,
          repo: await filledRepo(),
          prefs: {'settings.onboarded': true, 'settings.language': language},
          size: const Size(360, 640),
          textScale: scale,
        );
        await tester.tap(find.text('Physics class test 3'));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(PopupMenuButton<VoidCallback>));
        await tester.pumpAndSettle();
        await tester.tap(find.text(openMenu));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -500));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // Editor, top to bottom.
        await tester.tap(find.byType(PopupMenuButton<VoidCallback>));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(PopupMenuItem<VoidCallback>).first);
        await tester.pumpAndSettle();
        for (var i = 0; i < 6; i++) {
          await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -500));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(repo.exams, hasLength(1));

        // Settings.
        await tester.tap(find.byType(PopupMenuButton<VoidCallback>));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(PopupMenuItem<VoidCallback>).first);
        await tester.pumpAndSettle();
      });
    }
  }
}
