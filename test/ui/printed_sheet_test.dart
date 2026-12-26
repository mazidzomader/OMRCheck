import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omr_check/app.dart';
import 'package:omr_check/core/omr/sheet_builder.dart';
import 'package:omr_check/core/omr/sheet_layout.dart';
import 'package:omr_check/data/exam_repository.dart';
import 'package:omr_check/data/models/saved_sheet.dart';
import 'package:omr_check/ui/screens/page_corners_screen.dart';
import 'package:omr_check/ui/screens/place_bubbles_screen.dart';

import '../support/app.dart';
import '../support/board_sheet.dart';

void main() {
  testWidgets('an exam can use a sheet the app did not print', (tester) async {
    final template = buildBoardTemplate();
    final repo = ExamRepository(MemoryStore());
    await repo.load();
    await repo.upsertSheet(SavedSheet(id: 's', createdAt: DateTime(2026), template: template));
    await pumpApp(tester, repo: repo);

    await tester.tap(find.text('New exam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Printed from OMRCheck'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Board').last);
    await tester.pumpAndSettle();
    expect(find.text('60 questions · A–D · Roll number, 6 digits · Set code'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Number of questions'), findsNothing);
    expect(find.text('Answer key: 0 of 60 set'), findsOneWidget);

    await tester.tap(find.text('Create exam'));
    await tester.pumpAndSettle();
    final exam = repo.exams.single;
    expect(exam.template.picture!.name, 'Board');
    expect(exam.keys, hasLength(4));
    expect(find.text('Print sheets'), findsNothing, reason: 'the app has no such sheet to print');
  });

  testWidgets('blocks are placed, lined up and saved as a layout', (tester) async {
    await pumpApp(tester, size: const Size(400, 900));
    final photo = boardPhoto('blank');
    final flat = flattenPage(photo, guessPageCorners(photo), 210, 297);
    final page = FlatPage(flat, encodeSheet(flat), 210, 297);
    final context = tester.element(find.byType(Scaffold).first);
    final result = Navigator.of(context)
        .push<SheetTemplate>(MaterialPageRoute(builder: (_) => PlaceBubblesScreen(page: page)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add bubbles'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Questions'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '101');
    await tester.pump();
    expect(find.text('Between 1 and 100'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '20');
    await tester.pump();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Questions 1–20'), findsOneWidget);

    // Drop the rings near the first and last bubble of the first column.
    final sheet = tester.getRect(find.byType(AspectRatio).last);
    final want = boardBlocksAt().first;
    Offset at(MmPoint p) => sheet.topLeft + Offset(p.x, p.y) * (sheet.width / 210);
    for (final (label, to) in [('First bubble', want.topLeft), ('Last bubble', want.bottomRight)]) {
      final ring = find.bySemanticsLabel(label);
      final gesture = await tester.startGesture(tester.getCenter(ring));
      await gesture.moveBy(const Offset(0, 30));
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        await gesture.moveBy((at(to) - tester.getCenter(ring)) * 0.9);
        await tester.pump();
      }
      await tester.runAsync(() async {
        await gesture.up();
        await Future<void>.delayed(const Duration(seconds: 3));
      });
      await tester.pumpAndSettle();
    }
    expect(find.text('Lined up with the printed bubbles.'), findsOneWidget);

    // Further columns keep counting, and the new one is in view.
    for (final range in ['21–40', '41–60', '61–80']) {
      await tester.tap(find.text('Add bubbles'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Questions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text('Questions $range').hitTestable(), findsOneWidget);
    }
    for (var i = 0; i < 3; i++) {
      await tester.ensureVisible(find.byTooltip('Remove').last);
      await tester.tap(find.byTooltip('Remove').last);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Save sheet'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'School sheet');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final t = (await result)!;
    expect(t.picture!.name, 'School sheet');
    expect(t.config.questionCount, 20);
    expect(t.questionBubbles.first.first.x, closeTo(want.topLeft.x, 1.5));
    expect(t.questionBubbles.last.last.y, closeTo(want.bottomRight.y, 1.5));
    expect(find.byType(OmrCheckApp), findsOneWidget);
  });
}
