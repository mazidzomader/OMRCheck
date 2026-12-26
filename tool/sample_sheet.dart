// Writes the practice sheet as a PDF plus the marks to fill in, for tool/make_sample_photo.py.
//
//   dart run tool/sample_sheet.dart <dir>
//   python tool/make_sample_photo.py <dir>     # writes assets/sample/sample_sheet.jpg
import 'dart:convert';
import 'dart:io';

import 'package:omr_check/core/grading/answer_codes.dart';
import 'package:omr_check/core/omr/sheet_layout.dart';
import 'package:omr_check/core/pdf/pdf_text.dart';
import 'package:omr_check/core/pdf/sheet_pdf.dart';
import 'package:omr_check/data/sample_exam.dart';

Future<void> main(List<String> args) async {
  final dir = Directory(args.single)..createSync(recursive: true);
  PdfFontData fonts() => PdfFontData(
    regular: File('assets/fonts/IBMPlexSans-Regular.ttf').readAsBytesSync().buffer.asByteData(),
    semibold: File('assets/fonts/IBMPlexSans-SemiBold.ttf').readAsBytesSync().buffer.asByteData(),
    heading: File('assets/fonts/SourceSerif4-Semibold.ttf').readAsBytesSync().buffer.asByteData(),
  );
  final layout = SheetLayout(SampleExam.config);
  final pdf = await buildSheetPdf(
    config: SampleExam.config,
    title: 'Practice exam',
    subtitle: '',
    text: PdfTextKit(fonts: fonts()),
  );
  File('${dir.path}/sheet.pdf').writeAsBytesSync(pdf);
  List<double> at(int q, int o) => [layout.questionBubbles[q][o].x, layout.questionBubbles[q][o].y];
  File('${dir.path}/expected.json').writeAsStringSync(
    jsonEncode({
      'fill': [
        for (final (q, a) in SampleExam.studentAnswers.indexed)
          if (a == answerMultiple)
            for (final o in SampleExam.doubleMark.options) at(q, o)
          else if (a >= 0)
            at(q, a),
        for (final (d, digit) in SampleExam.roll.split('').indexed)
          [layout.idBubbles[d][int.parse(digit)].x, layout.idBubbles[d][int.parse(digit)].y],
      ],
    }),
  );
  stdout.writeln('wrote ${dir.path}/sheet.pdf');
}
