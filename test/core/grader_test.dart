import 'package:flutter_test/flutter_test.dart';
import 'package:omr_check/core/grading/answer_codes.dart';
import 'package:omr_check/core/grading/grader.dart';
import 'package:omr_check/core/omr/homography.dart';

void main() {
  test('grades with negative marking; multiple counts as wrong; unset keys ignored', () {
    final key = [0, 1, 2, 3, keyUnset];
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
