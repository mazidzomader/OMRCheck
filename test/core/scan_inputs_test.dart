import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:omr_check/core/omr/omr_engine.dart';
import 'package:omr_check/core/omr/sheet_config.dart';
import 'package:omr_check/core/omr/sheet_layout.dart';
import 'package:omr_check/data/sample_exam.dart';

import '../support/synthetic_sheet.dart';

void main() {
  // The fullest sheet has the smallest margin for error.
  const config = SheetConfig(questionCount: 100, idDigits: 8);
  final layout = SheetLayout(config);
  final rnd = math.Random(5);
  final answers = [for (var q = 0; q < 100; q++) rnd.nextInt(4)];
  final id = [for (var d = 0; d < 8; d++) rnd.nextInt(10)];
  final sheet = renderSheet(
    layout,
    questionMarks: {for (var q = 0; q < 100; q++) (q, answers[q]): MarkStyle.full},
    idMarks: {for (var d = 0; d < 8; d++) (d, id[d]): MarkStyle.full},
  );

  test('low-end mode reads a full 100-question sheet correctly', () {
    for (final tilt in [0.0, 1.0]) {
      final photo = img.encodeJpg(photograph(sheet, corners: uprightCorners(tilt: tilt)), quality: 85);
      final r = OmrEngine.processRequest(ScanRequest(photo, layout.template, workingSize: OmrEngine.lowEndWorkingSize));
      expect(r.answers, answers, reason: 'tilt $tilt');
      expect(r.studentId, id.join());
    }
  });

  test('raw RGBA pixels (a PDF page) read like a photo; transparent paper counts as white', () {
    // A page rendered straight from a scan: no table around it.
    final rgba = Uint8List(sheet.width * sheet.height * 4);
    for (var i = 0; i < sheet.data.length; i++) {
      final v = sheet.data[i];
      final blankPaper = v == 250;
      rgba[i * 4] = rgba[i * 4 + 1] = rgba[i * 4 + 2] = blankPaper ? 0 : v;
      rgba[i * 4 + 3] = blankPaper ? 0 : 255;
    }
    final r = OmrEngine.processRequest(
      ScanRequest.rgba(rgba, layout.template, width: sheet.width, height: sheet.height),
    );
    expect(r.answers, answers);
    expect(r.studentId, id.join());
  });

  test('the bundled sample photo reads as intended, at both sizes', () {
    final photo = File(SampleExam.photoAsset).readAsBytesSync();
    final template = SheetLayout(SampleExam.config).template;
    for (final size in [OmrEngine.defaultWorkingSize, OmrEngine.lowEndWorkingSize]) {
      final r = OmrEngine.processRequest(ScanRequest(photo, template, workingSize: size));
      expect(r.answers, SampleExam.studentAnswers);
      expect(r.studentId, SampleExam.roll);
    }
  });
}
