import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omr_check/app.dart';
import 'package:omr_check/core/grading/answer_codes.dart';
import 'package:omr_check/data/exam_repository.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('create an exam, set part of the key, see it on the home screen', (tester) async {
    // A tall phone-width window so the whole editor form is built.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 2400);
    addTearDown(tester.view.reset);
    final repo = ExamRepository(MemoryStore());
    await repo.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(value: repo, child: const OmrCheckApp()));
    await tester.pumpAndSettle();

    expect(find.text('Create your first exam'), findsOneWidget);
    await tester.tap(find.text('Create your first exam'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Exam title (optional)'), 'Chemistry Quiz');
    await tester.enterText(find.widgetWithText(TextField, 'Number of questions'), '10');
    await tester.pumpAndSettle();

    // Set Q1 = C in the answer key grid.
    await tester.ensureVisible(find.text('C').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('C').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('1/10 set'), findsOneWidget);

    await tester.tap(find.text('Create exam'));
    await tester.pumpAndSettle();

    // Lands on the exam detail screen.
    expect(find.text('Chemistry Quiz'), findsWidgets);
    expect(find.text('Answer key: 1 of 10 set'), findsOneWidget);
    expect(repo.exams.single.keys.single.first, keyOf(2));

    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('question count over the one-page limit disables Create', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 2400);
    addTearDown(tester.view.reset);
    final repo = ExamRepository(MemoryStore());
    await repo.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(value: repo, child: const OmrCheckApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create your first exam'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Number of questions'), '120');
    await tester.pumpAndSettle();
    expect(find.textContaining('At most 100 questions fit on one A4 page'), findsOneWidget);
    final create = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Create exam'));
    expect(create.onPressed, isNull);

    await tester.enterText(find.widgetWithText(TextField, 'Number of questions'), '100');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Create exam')).onPressed, isNotNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('home screen lists the exam', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 2400);
    addTearDown(tester.view.reset);
    final repo = ExamRepository(MemoryStore());
    await repo.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(value: repo, child: const OmrCheckApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create your first exam'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Number of questions'), '10');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('C').first);
    await tester.tap(find.text('C').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create exam'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('10 questions'), findsOneWidget);
    expect(find.text('Key 1/10'), findsOneWidget);
  });
}
