import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omr_check/core/omr/fill_classifier.dart';
import 'package:omr_check/core/omr/mark_classifier.dart';
import 'package:omr_check/core/omr/omr_engine.dart';
import 'package:omr_check/core/omr/scan_result.dart';
import 'package:omr_check/core/omr/sheet_config.dart';
import 'package:omr_check/core/omr/sheet_layout.dart';
import 'package:omr_check/data/mark_model.dart';
import 'package:omr_check/data/sample_exam.dart';

import '../support/synthetic_sheet.dart';

const _empty = MarkProbabilities(0.98, 0.01, 0.01);
const _filled = MarkProbabilities(0.01, 0.98, 0.01);
const _erased = MarkProbabilities(0.02, 0.02, 0.96);
const _unsure = MarkProbabilities(0.4, 0.55, 0.05);

RowReading row(ReadStatus status, [int? selected, double confidence = 0.9]) =>
    RowReading(status: status, selected: selected, fills: const [0, 0, 0, 0], confidence: confidence);

void main() {
  group('combining the two readings', () {
    test('agreement changes nothing', () {
      final r = row(ReadStatus.single, 1);
      expect(combineReadings(r, [_empty, _filled, _erased, _empty]), same(r));
    });

    test('every disagreement is flagged', () {
      const all = [_empty, _filled, _erased, _unsure];
      for (final a in all) {
        for (final b in all) {
          for (final r in [row(ReadStatus.blank), row(ReadStatus.single, 0), row(ReadStatus.multiple)]) {
            final c = combineReadings(r, [a, b]);
            if (!identical(c, r)) expect(c.needsReview, isTrue);
          }
        }
      }
    });

    test('a sure model decides what the teacher sees first; an unsure one only raises a doubt', () {
      final rubbedOut = combineReadings(row(ReadStatus.multiple), [_empty, _filled, _erased, _empty]);
      expect((rubbedOut.status, rubbedOut.selected), (ReadStatus.single, 1));
      final doubt = combineReadings(row(ReadStatus.blank), [_empty, _unsure, _empty, _empty]);
      expect(doubt.status, ReadStatus.blank);
      expect(doubt.needsReview, isTrue);
    });
  });

  group('the bundled model', () {
    late TfliteMarkClassifier model;
    setUpAll(() => model = TfliteMarkClassifier(File(TfliteMarkClassifier.asset).readAsBytesSync()));
    tearDownAll(() => model.close());

    const config = SheetConfig(questionCount: 100, idDigits: 8);
    final layout = SheetLayout(config);

    ScanResult read(Map<(int, int), MarkStyle> marks, {int seed = 1, int size = OmrEngine.defaultWorkingSize}) {
      final sheet = renderSheet(
        layout,
        questionMarks: marks,
        idMarks: {for (var d = 0; d < 8; d++) (d, d): MarkStyle.full},
        seed: seed,
      );
      return OmrEngine(
        markClassifier: model,
        maxWorkingSize: size,
      ).processImage(photograph(sheet, corners: uprightCorners(tilt: seed % 2), seed: seed), layout.template);
    }

    test('clean sheets stay right and are not flagged, at both sizes', () {
      for (final size in [OmrEngine.defaultWorkingSize, OmrEngine.lowEndWorkingSize]) {
        for (var seed = 1; seed <= 4; seed++) {
          final rnd = math.Random(seed);
          final answers = [for (var q = 0; q < 100; q++) rnd.nextInt(5) - 1];
          final r = read({
            for (var q = 0; q < 100; q++)
              if (answers[q] >= 0) (q, answers[q]): MarkStyle.full,
          }, seed: seed, size: size);
          expect(r.answers, answers, reason: 'size $size, seed $seed');
          expect(r.studentId, '01234567');
          expect(r.flaggedQuestionCount, 0, reason: 'size $size, seed $seed');
        }
      }
    });

    test('ticks, light marks and rubbed-out marks are read, or shown to the teacher', () {
      final marks = {
        for (var q = 0; q < 100; q++) (q, 0): q % 4 == 1 ? MarkStyle.tick : (q % 4 == 2 ? MarkStyle.light : MarkStyle.full),
        for (var q = 3; q < 100; q += 4) (q, 2): MarkStyle.erased,
      };
      final r = read(marks);
      final silentlyWrong = [
        for (var q = 0; q < 100; q++)
          if (r.answers[q] != 0 && !r.questions[q].needsReview) q,
      ];
      expect(silentlyWrong, isEmpty);
      final right = r.answers.where((a) => a == 0).length;
      expect(right, greaterThanOrEqualTo(95));
    });

    test('the sample sheet reads as intended', () {
      final r = OmrEngine(markClassifier: model).process(
        File(SampleExam.photoAsset).readAsBytesSync(),
        SheetLayout(SampleExam.config).template,
      );
      expect(r.answers, SampleExam.studentAnswers);
      expect(r.questions.where((q) => q.needsReview && q.status != ReadStatus.multiple), isEmpty);
    });
  });
}
