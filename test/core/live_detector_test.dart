import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:omr_check/core/omr/homography.dart';
import 'package:omr_check/core/omr/image_ops.dart';
import 'package:omr_check/core/omr/live_detector.dart';
import 'package:omr_check/core/omr/sheet_config.dart';
import 'package:omr_check/core/omr/sheet_layout.dart';

import '../support/synthetic_sheet.dart';

/// Turns a photo into a camera-style luma plane with row padding.
LiveFrame frameOf(img.Image photo, {int padding = 16}) {
  final g = GrayImage.fromImage(photo);
  final stride = g.width + padding;
  final luma = Uint8List(stride * g.height);
  for (var y = 0; y < g.height; y++) {
    luma.setRange(y * stride, y * stride + g.width, g.data, y * g.width);
  }
  return LiveFrame(luma, g.width, g.height, stride);
}

void main() {
  final layout = SheetLayout(const SheetConfig(questionCount: 40, idDigits: 6));
  final sheet = renderSheet(layout, questionMarks: const {});

  test('finds the four corners in a camera frame, normalised', () {
    final photo = photograph(sheet, corners: uprightCorners(tilt: 1));
    final quad = detectSheetInFrame(frameOf(photo));
    expect(quad, isNotNull);
    for (final p in quad!) {
      expect(p.x, inInclusiveRange(0, 1));
      expect(p.y, inInclusiveRange(0, 1));
    }
    // Clockwise from top-left: TL is above-left of BR.
    expect(quad[0].x, lessThan(quad[2].x));
    expect(quad[0].y, lessThan(quad[2].y));
  });

  test('returns null when the sheet is not in the frame', () {
    final empty = img.Image(width: 1200, height: 1600)..clear(img.ColorRgb8(120, 110, 100));
    expect(detectSheetInFrame(frameOf(empty)), isNull);
  });

  group('two sheets in view', () {
    // The sheet being marked, and part of the pile beside it.
    const left = [Vec2(60, 200), Vec2(860, 200), Vec2(860, 1330), Vec2(60, 1330)];
    img.Image twoSheets(List<Vec2> right) {
      final a = photograph(sheet, corners: left, width: 1700, noise: 2);
      final b = photograph(sheet, corners: right, width: 1700, noise: 2);
      for (final p in a) {
        if (p.x >= right[0].x && p.x < right[1].x && p.y >= right[0].y && p.y < right[2].y) {
          final q = b.getPixel(p.x, p.y);
          p.setRgb(q.r, q.g, q.b);
        }
      }
      return a;
    }

    test('corners of different sheets are never joined', () {
      // Only the left edge of the second sheet is in the picture.
      const right = [Vec2(1000, 260), Vec2(1800, 260), Vec2(1800, 1390), Vec2(1000, 1390)];
      final quad = detectSheetInFrame(frameOf(twoSheets(right)));
      expect(quad, isNotNull);
      for (final p in quad!) {
        expect(p.x * 1700, lessThan(860), reason: 'every corner is on the whole sheet');
      }
    });

    test('dark things below the sheet are not taken for its corners', () {
      // Like chair legs in the background: the top of the sheet plus these
      // make a larger, still plausible shape.
      final photo = photograph(
        sheet,
        corners: const [Vec2(150, 100), Vec2(750, 100), Vec2(750, 900), Vec2(150, 900)],
        noise: 2,
      );
      for (final (x, y) in [(165, 1040), (800, 1180)]) {
        img.fillRect(photo, x1: x, y1: y, x2: x + 38, y2: y + 38, color: img.ColorRgb8(20, 20, 20));
      }
      final quad = detectSheetInFrame(frameOf(photo));
      expect(quad, isNotNull);
      for (final p in quad!) {
        expect(p.y * 1600, lessThan(900));
      }
    });

    test('squares without a sheet are not captured', () {
      final desk = img.Image(width: 1200, height: 1600)..clear(img.ColorRgb8(210, 205, 200));
      for (final (x, y) in [(150, 150), (1000, 150), (1000, 1400), (150, 1400)]) {
        img.fillRect(desk, x1: x, y1: y, x2: x + 45, y2: y + 45, color: img.ColorRgb8(20, 20, 20));
      }
      expect(detectSheetInFrame(frameOf(desk)), isNull);
    });
  });

  group('steady tracker', () {
    const q = [Vec2(0.1, 0.1), Vec2(0.9, 0.1), Vec2(0.9, 0.9), Vec2(0.1, 0.9)];
    List<Vec2> shifted(double d) => [for (final p in q) Vec2(p.x + d, p.y)];

    test('fires after enough steady detections', () {
      final t = SteadyTracker(framesNeeded: 3);
      expect(t.add(q), isFalse);
      expect(t.add(shifted(0.005)), isFalse);
      expect(t.add(shifted(0.008)), isTrue);
    });

    test('movement or a lost sheet starts over', () {
      final t = SteadyTracker(framesNeeded: 3);
      t.add(q);
      t.add(q);
      expect(t.add(shifted(0.1)), isFalse, reason: 'sheet moved');
      t.add(shifted(0.1));
      expect(t.add(null), isFalse);
      expect(t.progress, 0);
    });
  });

  group('sheet change gate (batch mode)', () {
    const q = [Vec2(0.1, 0.1), Vec2(0.9, 0.1), Vec2(0.9, 0.9), Vec2(0.1, 0.9)];
    List<Vec2> shifted(double d) => [for (final p in q) Vec2(p.x + d, p.y + d)];

    test('the captured sheet is not taken again while it lies there', () {
      final g = SheetChangeGate();
      expect(g.allows(q), isTrue);
      g.sheetCaptured(q);
      for (var i = 0; i < 20; i++) {
        expect(g.allows(shifted(i.isEven ? 0.01 : -0.01)), isFalse);
      }
    });

    test('taking the sheet away opens the gate; one missed frame does not', () {
      final g = SheetChangeGate(missesNeeded: 2)..sheetCaptured(q);
      expect(g.allows(null), isFalse);
      expect(g.allows(q), isFalse);
      g.allows(null);
      g.allows(null);
      expect(g.allows(q), isTrue);
    });

    test('a sheet laid clearly elsewhere counts as the next one', () {
      final g = SheetChangeGate()..sheetCaptured(q);
      expect(g.allows(shifted(0.2)), isTrue);
    });
  });
}
