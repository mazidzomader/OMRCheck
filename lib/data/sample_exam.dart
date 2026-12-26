import '../core/grading/answer_codes.dart';
import '../core/omr/sheet_config.dart';
import 'models/exam.dart';

/// The practice exam used by onboarding (FEATURES.md §3.8). Its filled sheet is
/// a bundled photo, made by `tool/make_sample_sheet.py` from the app's own PDF,
/// and goes through the same reading code as any other sheet.
class SampleExam {
  static const photoAsset = 'assets/sample/sample_sheet.jpg';

  static const config = SheetConfig(questionCount: 30, optionCount: 4, idDigits: 4);

  /// Correct options, A = 0.
  static const correct = [
    1, 3, 0, 2, 2, 1, 0, 3, 1, 2, //
    0, 1, 3, 3, 2, 0, 1, 2, 3, 0, //
    2, 1, 0, 3, 1, 1, 2, 0, 3, 2,
  ];

  /// What the student marked: three wrong, one blank, one with two marks.
  static const studentAnswers = [
    1, 3, 0, 2, 1, 1, 0, 3, 1, 2, //
    0, 1, answerBlank, 3, 2, 0, 3, 2, 3, 0, //
    2, answerMultiple, 0, 3, 1, 1, 2, 2, 3, 2,
  ];

  /// The two options marked in question 22.
  static const doubleMark = (question: 21, options: [1, 2]);

  static const roll = '0027';

  static Exam create({required String id, required String name}) =>
      Exam.create(id: id, name: name, config: config).copyWith(keys: [correct.map(keyOf).toList()]);
}
