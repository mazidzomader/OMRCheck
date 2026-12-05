import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omr_check/app.dart';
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

    await tester.enterText(find.widgetWithText(TextFormField, 'Exam name'), 'Chemistry Quiz');
    await tester.enterText(find.widgetWithText(TextFormField, 'Questions'), '10');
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
    expect(repo.exams.single.answerKey.first, 2);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('10 questions'), findsOneWidget);
    expect(find.text('Key 1/10'), findsOneWidget);
  });
}
