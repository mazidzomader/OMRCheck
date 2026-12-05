// Print→scan round-trip check for the real PDF output.
//
//   dart run tool/sheet_roundtrip.dart make  <dir>   # writes sheet.pdf + expected.json
//   (render sheet.pdf, fill bubbles, photograph → <dir>/photo.jpg; see tool/fill_and_photograph.py)
//   dart run tool/sheet_roundtrip.dart check <dir>   # reads photo.jpg, compares with expected.json
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:omr_check/core/omr/omr_engine.dart';
import 'package:omr_check/core/omr/sheet_config.dart';
import 'package:omr_check/core/omr/sheet_layout.dart';
import 'package:omr_check/core/pdf/sheet_pdf.dart';

const config = SheetConfig(questionCount: 80, optionCount: 4, idDigits: 8);

Future<void> main(List<String> args) async {
  if (args.length != 2 || !{'make', 'check'}.contains(args[0])) {
    stderr.writeln('usage: dart run tool/sheet_roundtrip.dart make|check <dir>');
    exit(64);
  }
  final dir = Directory(args[1])..createSync(recursive: true);
  if (args[0] == 'make') {
    final layout = SheetLayout(config);
    final rnd = math.Random(7);
    final answers = [for (var q = 0; q < config.questionCount; q++) rnd.nextDouble() < 0.08 ? -1 : rnd.nextInt(4)];
    final id = [for (var d = 0; d < config.idDigits; d++) rnd.nextInt(10)];
    final pdf = await buildSheetPdf(config: config, title: 'Round-trip Test Exam', subtitle: 'Class 10 · Physics');
    File('${dir.path}/sheet.pdf').writeAsBytesSync(pdf);
    File('${dir.path}/expected.json').writeAsStringSync(jsonEncode({
      'answers': answers,
      'id': id.join(),
      // Bubble centres (mm) the filler script should mark.
      'fill': [
        for (var q = 0; q < answers.length; q++)
          if (answers[q] >= 0) [layout.questionBubbles[q][answers[q]].x, layout.questionBubbles[q][answers[q]].y],
        for (var d = 0; d < id.length; d++) [layout.idBubbles[d][id[d]].x, layout.idBubbles[d][id[d]].y],
      ],
    }));
    stdout.writeln('wrote ${dir.path}/sheet.pdf');
  } else {
    final expected = jsonDecode(File('${dir.path}/expected.json').readAsStringSync()) as Map<String, dynamic>;
    var failures = 0;
    final photos = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.jpg')).toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final photo in photos) {
      final sw = Stopwatch()..start();
      try {
        final r = const OmrEngine().process(photo.readAsBytesSync(), SheetLayout(config).template);
        final exp = (expected['answers'] as List).cast<int>();
        final wrong = [
          for (var q = 0; q < exp.length; q++)
            if (r.answers[q] != exp[q]) 'Q${q + 1}: got ${r.answers[q]} want ${exp[q]}',
        ];
        final idOk = r.studentId == expected['id'];
        final ok = wrong.isEmpty && idOk;
        if (!ok) failures++;
        stdout.writeln('${ok ? 'PASS' : 'FAIL'} ${photo.uri.pathSegments.last} '
            '(${sw.elapsedMilliseconds} ms, threshold ${r.threshold.toStringAsFixed(2)}, '
            'flagged ${r.flaggedQuestionCount}, id ${r.studentId}${idOk ? '' : ' ≠ ${expected['id']}'})');
        for (final w in wrong.take(10)) {
          stdout.writeln('   $w');
        }
      } catch (e) {
        failures++;
        stdout.writeln('FAIL ${photo.uri.pathSegments.last}: $e');
      }
    }
    exit(failures == 0 ? 0 : 1);
  }
}
