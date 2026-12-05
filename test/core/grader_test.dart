import 'package:flutter_test/flutter_test.dart';
import 'package:omr_check/core/grading/answer_codes.dart';
import 'package:omr_check/core/grading/grader.dart';
import 'package:omr_check/core/omr/homography.dart';

void main() {
  test('grades with negative marking; multiple counts as wrong; unset keys ignored', () {
    final key = [keyOf(0), keyOf(1), keyOf(2), keyOf(3), keyUnset];
    final answers = [0, 2, answerBlank, answerMultiple, 1];
    final g = grade(answers, key, const MarkingScheme(marksPerCorrect: 1, negativeMark: 0.25));
    expect(g.correct, 1);
    expect(g.wrong, 1);
    expect(g.blank, 1);
    expect(g.multiple, 1);
    expect(g.score, 0.5);
    expect(g.maxScore, 4);
    expect(g.outcomes.last, QuestionOutcome.ungraded);
  });

  test('several accepted answers: any of them is correct', () {
    final key = [keyOf(0) | keyOf(2), keyOf(1)];
    final g = grade([2, 1], key, const MarkingScheme());
    expect(g.correct, 2);
    expect(grade([0, 1], key, const MarkingScheme()).correct, 2);
    expect(grade([1, 1], key, const MarkingScheme()).correct, 1);
  });

  test('cancelled question gives everyone full marks', () {
    final key = [keyCancelled, keyOf(1)];
    const scheme = MarkingScheme(negativeMark: 0.5);
    for (final a in [0, answerBlank, answerMultiple]) {
      final g = grade([a, 1], key, scheme);
      expect(g.score, 2);
      expect(g.maxScore, 2);
      expect(g.outcomes.first, QuestionOutcome.cancelled);
    }
  });

  test('section weights change marks per question', () {
    final key = [keyOf(0), keyOf(0), keyOf(0), keyOf(0)];
    const scheme = MarkingScheme(
      marksPerCorrect: 1,
      negativeMark: 0.25,
      sections: [Section(name: 'Part B', from: 3, to: 4, marks: 2)],
    );
    final g = grade([0, 1, 0, 0], key, scheme);
    expect(g.maxScore, 6);
    expect(g.score, 1 - 0.25 + 2 + 2);
  });

  test('grade and pass/fail from percentage', () {
    final key = List.filled(10, keyOf(0));
    GradeSummary score(int right) => grade([for (var i = 0; i < 10; i++) i < right ? 0 : answerBlank], key, const MarkingScheme());
    expect(score(10).grade, 'A+');
    expect(score(8).grade, 'A+');
    expect(score(7).grade, 'A');
    expect(score(5).grade, 'B');
    expect(score(4).grade, 'C');
    expect(score(4).passed, isTrue);
    expect(score(3).grade, 'F');
    expect(score(3).passed, isFalse);
  });

  test('homography maps its control points exactly', () {
    const src = [Vec2(0, 0), Vec2(10, 0), Vec2(10, 20), Vec2(0, 20)];
    const dst = [Vec2(5, 7), Vec2(103, 12), Vec2(98, 230), Vec2(-2, 211)];
    final h = Homography.fromPoints(src, dst);
    for (var i = 0; i < 4; i++) {
      final p = h.mapPoint(src[i]);
      expect(p.x, closeTo(dst[i].x, 1e-6));
      expect(p.y, closeTo(dst[i].y, 1e-6));
    }
  });
}
