import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;
import 'package:omr_check/core/omr/image_ops.dart';
import 'package:omr_check/core/omr/sheet_builder.dart';
import 'package:omr_check/core/omr/sheet_layout.dart';

/// Photos of a sheet the app didn't print, from tool/make_board_sheet.py.
const boardDir = 'test/fixtures/board';
final boardExpected = jsonDecode(File('$boardDir/expected.json').readAsStringSync()) as Map<String, dynamic>;

GrayImage boardPhoto(String name) =>
    GrayImage.fromImage(img.decodeImage(File('$boardDir/$name.jpg').readAsBytesSync())!);

List<double> boardNumbers(Object? l) => [for (final v in l as List) (v as num).toDouble()];

/// Where the blocks really are on the sheet.
List<BubbleBlock> boardBlocksAt() => boardBlocks(null);

/// The blocks a teacher would place, each a little off.
List<BubbleBlock> boardBlocks(math.Random? rnd) {
  double off() => rnd == null ? 0 : rnd.nextDouble() * 2 - 1;
  BubbleBlock block(BlockKind kind, int rows, int cols, double x, double y, double dx, double dy) => BubbleBlock(
    kind: kind,
    rows: rows,
    cols: cols,
    topLeft: const MmPoint(0, 0),
    topRight: const MmPoint(0, 0),
    bottomLeft: const MmPoint(0, 0),
  ).between(MmPoint(x + off(), y + off()), MmPoint(x + (cols - 1) * dx + off(), y + (rows - 1) * dy + off()));

  final step = boardNumbers(boardExpected['step']),
      roll = boardNumbers(boardExpected['roll']),
      set = boardNumbers(boardExpected['set']);
  return [
    for (final b in boardExpected['questionBlocks'] as List)
      block(BlockKind.questions, 20, 4, boardNumbers(b)[0], boardNumbers(b)[1], step[0], step[1]),
    block(BlockKind.roll, 10, 6, roll[0], roll[1], roll[2], roll[3]),
    block(BlockKind.set, 1, 4, set[0], set[1], set[2], 0),
  ];
}

SheetTemplate buildBoardTemplate() {
  final blank = boardPhoto('blank');
  final page = flattenPage(blank, guessPageCorners(blank), 210, 297);
  final blocks = [for (final b in boardBlocks(math.Random(4))) snapToCircles(page, SheetPicture.scale, b)!];
  return buildTemplate(name: 'Board', sheetJpg: encodeSheet(page), width: 210, height: 297, blocks: blocks);
}
