import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:omr_check/core/omr/homography.dart';
import 'package:omr_check/core/omr/live_detector.dart';
import 'package:omr_check/core/omr/omr_engine.dart';
import 'package:omr_check/core/omr/omr_exception.dart';
import 'package:omr_check/core/omr/sheet_builder.dart';
import 'package:omr_check/core/omr/sheet_config.dart';
import 'package:omr_check/core/omr/sheet_layout.dart';
import 'package:omr_check/data/mark_model.dart';

import '../support/board_sheet.dart';
import '../support/synthetic_sheet.dart';

void main() {
  late final template = buildBoardTemplate();

  test('the paper is found on the desk', () {
    final c = guessPageCorners(boardPhoto('blank'));
    const want = [Vec2(120, 100), Vec2(1490, 118), Vec2(1500, 2040), Vec2(105, 2030)];
    for (var i = 0; i < 4; i++) {
      expect(math.sqrt((c[i] - want[i]).lengthSquared), lessThan(12), reason: 'corner $i');
    }
  });

  test('the live camera finds the page, but only when all of it is in view', () {
    final photo = boardPhoto('blank');
    final corners = detectPageInFrame(LiveFrame(photo.data, photo.width, photo.height, photo.width));
    expect(corners, isNotNull);
    expect(corners!.first.x, closeTo(120 / 1600, 0.02));
    // Only the top half: the lower corners are outside the frame.
    expect(detectPageInFrame(LiveFrame(photo.data, photo.width, photo.height ~/ 2, photo.width)), isNull);
  });

  test('roughly placed grids snap onto the printed circles', () {
    expect(template.config, const SheetConfig(questionCount: 60, idDigits: 6, hasSetCode: true, showName: false));
    expect(template.bubbleRadius, closeTo((boardExpected['radius'] as num).toDouble(), 0.25));
    // The page corners are only roughly known, so compare spacing, not position.
    final step = boardNumbers(boardExpected['step']);
    for (final b in [0, 20, 40]) {
      final first = template.questionBubbles[b].first, last = template.questionBubbles[b + 19].last;
      expect(last.x - first.x, closeTo(step[0] * 3, 0.5));
      expect(last.y - first.y, closeTo(step[1] * 19, 1.0));
    }
  });

  test('nothing to snap to is reported, not guessed', () {
    final blank = boardPhoto('blank');
    final page = flattenPage(blank, guessPageCorners(blank), 210, 297);
    const b = BubbleBlock(
      kind: BlockKind.set,
      rows: 1,
      cols: 4,
      topLeft: MmPoint(80, 272),
      topRight: MmPoint(110, 272),
      bottomLeft: MmPoint(80, 272),
    );
    expect(snapToCircles(page, SheetPicture.scale, b), isNull);
  });

  test('filled sheets are read from photos at any angle and from a scan', () {
    final model = TfliteMarkClassifier(File(TfliteMarkClassifier.asset).readAsBytesSync());
    addTearDown(model.close);
    final sheets = boardExpected['sheets'] as List;
    for (final size in [OmrEngine.defaultWorkingSize, OmrEngine.lowEndWorkingSize]) {
      for (var i = 0; i < sheets.length; i++) {
        for (final m in [null, model]) {
          final watch = Stopwatch()..start();
          final r = OmrEngine(
            maxWorkingSize: size,
            markClassifier: m,
          ).process(File('$boardDir/filled_${i + 1}.jpg').readAsBytesSync(), template);
          final why = 'sheet ${i + 1}, size $size, ${m == null ? 'darkness only' : 'with model'}';
          printOnFailure('$why: ${watch.elapsedMilliseconds} ms, ${r.flaggedQuestionCount} flagged');
          expect(r.answers, sheets[i]['answers'], reason: why);
          expect(r.studentId, sheets[i]['roll'], reason: why);
          expect(r.setIndex, sheets[i]['set'], reason: why);
          expect(r.flaggedQuestionCount, 0, reason: why);
        }
      }
    }
  });

  test('another sheet is refused', () {
    final other = renderSheet(SheetLayout(const SheetConfig(questionCount: 60)), questionMarks: const {});
    final photo = photograph(other, corners: uprightCorners(), seed: 1);
    expect(
      () => const OmrEngine().processImage(photo, template),
      throwsA(isA<OmrException>().having((e) => e.code, 'code', OmrErrorCode.pageNotFound)),
    );
  });

  test('a blurred photo is refused', () {
    final photo = img.gaussianBlur(img.decodeImage(File('$boardDir/filled_1.jpg').readAsBytesSync())!, radius: 14);
    expect(() => const OmrEngine().processImage(photo, template), throwsA(isA<OmrException>()));
  });

  test('the template survives saving, and a roll that starts at 1 ends with 0', () {
    final again = SheetTemplate.fromJson(jsonDecode(jsonEncode(template.toJson())) as Map<String, dynamic>);
    expect(again.picture!.name, 'Board');
    expect(again.picture!.jpg, template.picture!.jpg);
    expect(again.questionBubbles[59][3].x, template.questionBubbles[59][3].x);

    const roll = BubbleBlock(
      kind: BlockKind.roll,
      rows: 10,
      cols: 2,
      topLeft: MmPoint(10, 10),
      topRight: MmPoint(16, 10),
      bottomLeft: MmPoint(10, 64),
      firstDigit: 1,
    );
    final t = buildTemplate(name: '', sheetJpg: template.picture!.jpg, width: 210, height: 297, blocks: [roll]);
    expect(t.idBubbles[0][1].y, closeTo(10, 1e-9));
    expect(t.idBubbles[0][0].y, closeTo(64, 1e-9));
  });

  test('a transform fitted to many points ignores none and passes through exact ones', () {
    final h = Homography.fromPoints(
      const [Vec2(0, 0), Vec2(210, 0), Vec2(210, 297), Vec2(0, 297)],
      const [Vec2(100, 80), Vec2(1300, 140), Vec2(1400, 1900), Vec2(60, 1800)],
    );
    final src = [for (var i = 0; i < 20; i++) Vec2((i * 37 % 210).toDouble(), (i * 71 % 297).toDouble())];
    final fit = Homography.leastSquares(src, [for (final p in src) h.mapPoint(p)], List.filled(20, 1.0));
    final p = fit.map(50, 250), q = h.map(50, 250);
    expect(p.x, closeTo(q.x, 1e-4));
    expect(p.y, closeTo(q.y, 1e-4));
  });
}
