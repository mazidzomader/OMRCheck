import 'package:flutter_test/flutter_test.dart';
import 'package:omr_check/core/grading/answer_codes.dart';
import 'package:omr_check/core/grading/grader.dart';
import 'package:omr_check/core/omr/sheet_config.dart';
import 'package:omr_check/data/csv_export.dart';
import 'package:omr_check/data/exam_stats.dart';
import 'package:omr_check/data/insights.dart';
import 'package:omr_check/data/models/exam.dart';
import 'package:omr_check/data/models/student_result.dart';
import 'package:omr_check/data/report_card_pdf.dart';
import 'package:omr_check/data/results_pdf.dart';
import 'package:omr_check/data/results_table.dart';

StudentResult _r(int i, List<int> answers, {int? set}) => StudentResult(
  id: 'r$i',
  examId: 'e',
  studentId: '$i',
  answers: answers,
  setIndex: set,
  scannedAt: DateTime(2026, 12, 23, 9, 5),
);

Exam _exam({bool sets = false, List<List<int>>? keys}) => Exam.create(
  id: 'e',
  name: 'Biology',
  config: SheetConfig(questionCount: 4, optionCount: 4, idDigits: 2, hasSetCode: sets),
).copyWith(keys: keys ?? [List.filled(4, keyOf(0))]);

void main() {
  test('says nothing until there are enough sheets', () {
    expect(
      buildInsights(_exam(), [
        for (var i = 0; i < 4; i++) _r(i, const [0, 0, 0, 0]),
      ]),
      isEmpty,
    );
  });

  test('finds the hard question, the popular wrong answer, blanks and easy questions', () {
    // Q1 all right; Q2 mostly B (wrong); Q3 mostly blank; Q4 half right.
    final results = [
      for (var i = 0; i < 10; i++) _r(i, [0, i < 7 ? 1 : 0, i < 6 ? answerBlank : 0, i.isEven ? 0 : 2]),
    ];
    final found = buildInsights(_exam(), results);
    final overview = found.whereType<OverviewInsight>().single;
    expect(overview.count, 10);
    expect(overview.averagePercent, ((10 + 3 + 4 + 5) / 40 * 100).round());

    expect(found.whereType<HardQuestionsInsight>().single.questions, [1]);
    final wrong = found.whereType<PopularWrongInsight>().single;
    expect((wrong.question, wrong.option, wrong.percent), (1, 1, 70));
    expect(found.whereType<BlankQuestionsInsight>().single.questions, [2]);
    expect(found.whereType<EasyQuestionsInsight>().single.count, 1);
  });

  test('sets are analysed separately, each against its own key', () {
    final exam = _exam(
      sets: true,
      keys: [List.filled(4, keyOf(0)), List.filled(4, keyOf(1)), List.filled(4, keyOf(2)), List.filled(4, keyOf(3))],
    );
    final results = [
      for (var i = 0; i < 6; i++) _r(i, const [0, 0, 0, 0], set: 0),
      for (var i = 6; i < 12; i++) _r(i, const [0, 1, 1, 1], set: 1),
    ];
    expect(ExamStats.of(exam, results, setIndex: 0).questionCorrectRate, [1, 1, 1, 1]);
    expect(ExamStats.of(exam, results, setIndex: 1).questionCorrectRate, [0, 1, 1, 1]);
    final hard = buildInsights(exam, results).whereType<HardQuestionsInsight>().single;
    expect((hard.setIndex, hard.questions.single), (1, 0));
    expect(buildQuestionTable(exam, results, setIndex: 1)[1].take(3), [1, 'B', 0]);
  });

  test('compares named sections and counts students just below the pass mark', () {
    final exam = _exam().copyWith(
      sections: const [
        Section(name: 'Cells', from: 1, to: 2, marks: 1),
        Section(name: 'Genes', from: 3, to: 4, marks: 1),
      ],
      passPercent: 52,
    );
    final found = buildInsights(exam, [
      for (var i = 0; i < 6; i++) _r(i, const [0, 0, 1, 1]),
    ]);
    final s = found.whereType<SectionInsight>().single;
    expect((s.best, s.bestPercent, s.weakest, s.weakestPercent), ('Cells', 100, 'Genes', 0));
    expect(found.whereType<NearPassInsight>().single.count, 6);
  });

  test('a negative score stays a number in the CSV', () {
    final csv = buildResultsCsv(_exam().copyWith(negativeMark: 0.5), [
      _r(1, const [1, 1, 1, 1]),
    ]);
    expect(csv, contains('\r\n1,,-2,4,-50.0,'));
    expect(csv, contains('2026-12-23 09:05'));
  });

  test('results and report card PDFs build, one card per student', () async {
    final exam = _exam().copyWith(
      negativeMark: 0.25,
      sections: const [Section(name: 'Cells', from: 1, to: 2, marks: 2)],
    );
    final results = [
      _r(2, const [0, 1, answerBlank, answerMultiple]),
      _r(1, const [0, 0, 0, 0]),
    ];
    expect((await buildResultsPdf(exam, results)).length, greaterThan(1000));
    final cards = String.fromCharCodes(await buildReportCardsPdf(exam, results, all: results));
    expect(RegExp(r'/Type\s*/Page\b').allMatches(cards).length, 2);
  });
}
