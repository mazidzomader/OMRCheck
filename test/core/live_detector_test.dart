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
}
