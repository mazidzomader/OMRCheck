import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:omr_check/core/grading/answer_codes.dart';
import 'package:omr_check/core/omr/fill_classifier.dart';
import 'package:omr_check/core/omr/homography.dart';
import 'package:omr_check/core/omr/omr_engine.dart';
import 'package:omr_check/core/omr/omr_exception.dart';
import 'package:omr_check/core/omr/sheet_config.dart';
import 'package:omr_check/core/omr/sheet_layout.dart';

import '../support/synthetic_sheet.dart';

/// Random but reproducible answers: mostly single marks, some blanks.
List<int> randomAnswers(int count, int options, int seed) {
  final rnd = math.Random(seed);
  return [for (var i = 0; i < count; i++) rnd.nextDouble() < 0.1 ? answerBlank : rnd.nextInt(options)];
}

Map<(int, int), MarkStyle> marksFor(List<int> answers) => {
  for (var q = 0; q < answers.length; q++)
    if (answers[q] >= 0) (q, answers[q]): MarkStyle.full,
};

Map<(int, int), MarkStyle> idMarksFor(String id) => {
  for (var d = 0; d < id.length; d++) (d, int.parse(id[d])): MarkStyle.full,
};

const landscapeQuad = [Vec2(140, 170), Vec2(1440, 160), Vec2(1430, 1050), Vec2(150, 1040)];

void main() {
  const engine = OmrEngine();

  group('end-to-end on synthetic photos', () {
    final config = const SheetConfig(questionCount: 60, optionCount: 4, idDigits: 6);
    final layout = SheetLayout(config);
    final answers = randomAnswers(60, 4, 42);
    const id = '204719';
    final sheet = renderSheet(layout, questionMarks: marksFor(answers), idMarks: idMarksFor(id));

    void expectPerfect(img.Image photo) {
      final r = engine.processImage(photo, layout.template);
      expect(r.answers, answers);
      expect(r.studentId, id);
      expect(r.flaggedQuestionCount, 0, reason: 'clean marks should not need review');
    }

    test('upright, flat', () {
      expectPerfect(photograph(sheet, corners: uprightCorners()));
    });

    test('perspective tilt + strong lighting gradient', () {
      expectPerfect(photograph(sheet, corners: uprightCorners(tilt: 1), lightingGradient: 0.45, noise: 10));
    });

    test('upside down', () {
      expectPerfect(photograph(sheet, corners: rotateCorners(uprightCorners(), 2)));
    });

    test('rotated 90° clockwise (landscape photo)', () {
      expectPerfect(photograph(sheet, corners: rotateCorners(landscapeQuad, 1), width: 1600, height: 1200));
    });

    test('rotated 90° counter-clockwise (landscape photo)', () {
      expectPerfect(photograph(sheet, corners: rotateCorners(landscapeQuad, 3), width: 1600, height: 1200));
    });

    test('small in frame (sheet fills ~55% of the photo)', () {
      final small = [const Vec2(330, 420), const Vec2(870, 430), const Vec2(880, 1200), const Vec2(320, 1190)];
      expectPerfect(photograph(sheet, corners: small));
    });

    test('full pipeline through JPEG bytes and a large photo', () {
      final photo = photograph(
        sheet,
        corners: [for (final c in uprightCorners()) Vec2(c.x * 2.5, c.y * 2.5)],
        width: 3000,
        height: 4000,
      );
      final bytes = Uint8List.fromList(img.encodeJpg(photo, quality: 85));
      final r = engine.process(bytes, SheetLayout(config).template);
      expect(r.answers, answers);
      expect(r.studentId, id);
      // The flattened sheet must be neutral gray, not tinted (regression: red sheet).
      final flat = img.decodeJpg(r.sheetImageJpg)!;
      final paper = flat.getPixel(flat.width ~/ 2, (flat.height * 0.95).round());
      expect((paper.r - paper.g).abs(), lessThan(8));
      expect((paper.r - paper.b).abs(), lessThan(8));
      expect(paper.r, greaterThan(150));
    });
  });

  group('tricky marks', () {
    final config = const SheetConfig(questionCount: 20, optionCount: 5, idDigits: 0);
    final layout = SheetLayout(config);

    test('multiple marks, blanks, erasures and light marks', () {
      final marks = <(int, int), MarkStyle>{for (var q = 0; q < 20; q++) (q, q % 5): MarkStyle.full};
      marks.remove((3, 3)); // Q4 blank
      marks[(5, 1)] = MarkStyle.full; // Q6 has two full marks (0 and 1)
      marks[(7, 4)] = MarkStyle.erased; // Q8: answer 2 + erased 4
      final sheet = renderSheet(layout, questionMarks: marks);
      final r = engine.processImage(photograph(sheet, corners: uprightCorners(tilt: 0.5)), layout.template);

      expect(r.questions[3].status, ReadStatus.blank);
      expect(r.questions[5].status, ReadStatus.multiple);
      expect(r.answers[5], answerMultiple);
      expect(r.questions[7].status, ReadStatus.single);
      expect(r.questions[7].selected, 2);
      for (final q in [0, 1, 2, 4, 6, 8, 9, 10, 15, 19]) {
        expect(r.questions[q].selected, q % 5, reason: 'question ${q + 1}');
      }
    });

    test('a light mark among dark ones is flagged, never silently wrong', () {
      final marks = <(int, int), MarkStyle>{for (var q = 0; q < 20; q++) (q, 1): MarkStyle.full};
      marks[(10, 1)] = MarkStyle.light;
      final sheet = renderSheet(layout, questionMarks: marks);
      final r = engine.processImage(photograph(sheet, corners: uprightCorners()), layout.template);
      final q = r.questions[10];
      final correctOrFlagged = q.selected == 1 || q.needsReview;
      expect(correctOrFlagged, isTrue);
    });

    test('blank sheet reads as all blank', () {
      final sheet = renderSheet(layout, questionMarks: const {});
      final r = engine.processImage(photograph(sheet, corners: uprightCorners()), layout.template);
      expect(r.answers.every((a) => a == answerBlank), isTrue);
    });
  });

  group('set code', () {
    for (final idDigits in [6, 0]) {
      test('reads the set code (ID digits: $idDigits)', () {
        final config = SheetConfig(questionCount: 50, optionCount: 4, idDigits: idDigits, hasSetCode: true);
        final layout = SheetLayout(config);
        final answers = randomAnswers(50, 4, 7);
        for (var set = 0; set < 4; set++) {
          final sheet = renderSheet(
            layout,
            questionMarks: marksFor(answers),
            idMarks: idDigits == 0 ? const {} : idMarksFor('123456'),
            setMark: set,
          );
          final r = engine.processImage(photograph(sheet, corners: uprightCorners(tilt: 1)), layout.template);
          expect(r.setIndex, set);
          expect(r.answers, answers);
        }
      });
    }

    test('unfilled set code reads as unknown', () {
      final layout = SheetLayout(const SheetConfig(questionCount: 20, hasSetCode: true));
      final sheet = renderSheet(layout, questionMarks: marksFor(randomAnswers(20, 4, 3)), idMarks: idMarksFor('000001'));
      final r = engine.processImage(photograph(sheet, corners: uprightCorners()), layout.template);
      expect(r.setIndex, isNull);
    });
  });

  group('quality check', () {
    test('a badly blurred photo is rejected with a retake message', () {
      final layout = SheetLayout(const SheetConfig(questionCount: 60, idDigits: 6));
      final sheet = renderSheet(layout, questionMarks: marksFor(randomAnswers(60, 4, 5)), idMarks: idMarksFor('111111'));
      final photo = img.gaussianBlur(photograph(sheet, corners: uprightCorners()), radius: 9);
      expect(
        () => engine.processImage(photo, layout.template),
        throwsA(isA<OmrException>().having((e) => e.isQualityProblem, 'quality', isTrue)),
      );
    });
  });

  group('failures', () {
    test('no sheet in photo throws markersNotFound', () {
      final photo = img.Image(width: 800, height: 1000)..clear(img.ColorRgb8(200, 200, 200));
      expect(
        () => engine.processImage(photo, SheetLayout(const SheetConfig(questionCount: 10)).template),
        throwsA(isA<OmrException>().having((e) => e.code, 'code', OmrErrorCode.markersNotFound)),
      );
    });

    test('garbage bytes throw unreadableImage', () {
      expect(
        () => engine.process(Uint8List.fromList([1, 2, 3, 4]), SheetLayout(const SheetConfig(questionCount: 10)).template),
        throwsA(isA<OmrException>().having((e) => e.code, 'code', OmrErrorCode.unreadableImage)),
      );
    });
  });

  group('layout', () {
    test('capacity limits', () {
      expect(SheetLayout.maxQuestionsFor(4, hasId: true), 100);
      expect(SheetLayout.maxQuestionsFor(5, hasId: true), 100);
      expect(() => SheetLayout(const SheetConfig(questionCount: 101)), throwsA(isA<SheetLayoutException>()));
    });

    test('one-page rule: never more than 100 questions, whatever the settings', () {
      for (var o = SheetConfig.minOptions; o <= SheetConfig.maxOptions; o++) {
        for (final id in [false, true]) {
          for (final set in [false, true]) {
            expect(SheetLayout.maxQuestionsFor(o, hasId: id, hasSetCode: set), lessThanOrEqualTo(100));
          }
        }
      }
      expect(SheetLayout.maxQuestionsFor(4, hasId: false), 100);
      expect(
        () => SheetLayout(const SheetConfig(questionCount: 101, idDigits: 0)),
        throwsA(isA<SheetLayoutException>()),
      );
    });

    test('set code row does not overlap the ID grid or the questions', () {
      for (final cfg in const [
        SheetConfig(questionCount: 100, optionCount: 5, idDigits: 10, hasSetCode: true),
        SheetConfig(questionCount: 100, optionCount: 5, idDigits: 0, hasSetCode: true),
      ]) {
        final l = SheetLayout(cfg);
        final others = [...l.questionBubbles.expand((e) => e), ...l.idBubbles.expand((e) => e)];
        for (final s in l.setBubbles) {
          for (final b in others) {
            final d = math.sqrt(math.pow(s.x - b.x, 2) + math.pow(s.y - b.y, 2));
            expect(d, greaterThan(SheetLayout.bubbleRadius * 2 + 1));
          }
          // Option letters above the first question row must clear the set row.
          expect(l.optionHeaderY - s.y, greaterThan(SheetLayout.pitch));
        }
      }
    });

    test('layout template survives a JSON round trip', () {
      final l = SheetLayout(const SheetConfig(questionCount: 37, optionCount: 5, idDigits: 4, hasSetCode: true));
      final t = SheetTemplate.fromJson(l.template.toJson());
      expect(t.config, l.config);
      expect(t.questionBubbles.length, 37);
      expect(t.setBubbles.length, 4);
      expect(t.questionBubbles[36][4].x, closeTo(l.questionBubbles[36][4].x, 1e-9));
      expect(t.idBubbles[3][9].y, closeTo(l.idBubbles[3][9].y, 1e-9));
    });

    test('bubbles stay inside the markers and do not overlap', () {
      for (final cfg in const [
        SheetConfig(questionCount: 100, optionCount: 4, idDigits: 10),
        SheetConfig(questionCount: 100, optionCount: 5, idDigits: 10),
        SheetConfig(questionCount: 100, optionCount: 4, idDigits: 0),
        SheetConfig(questionCount: 100, optionCount: 5, idDigits: 10, hasSetCode: true),
        SheetConfig(questionCount: 100, optionCount: 5, idDigits: 0, hasSetCode: true),
        SheetConfig(questionCount: 1, optionCount: 2, idDigits: 0),
      ]) {
        final l = SheetLayout(cfg);
        for (final b in l.allBubbles) {
          expect(b.x, inInclusiveRange(20, 190));
          expect(b.y, inInclusiveRange(20, 277));
        }
        final hit = l.hitTest(l.questionBubbles.last.last);
        expect(hit, isNotNull);
        expect(hit!.group, cfg.questionCount - 1);
      }
    });
  });
}
