import 'dart:math' as math;

import 'sheet_config.dart';

/// A point in sheet space, measured in millimetres from the top-left corner
/// of an A4 portrait page.
class MmPoint {
  const MmPoint(this.x, this.y);
  final double x;
  final double y;

  @override
  String toString() => 'MmPoint(${x.toStringAsFixed(1)}, ${y.toStringAsFixed(1)})';
}

/// Thrown when a [SheetConfig] does not fit on one page.
class SheetLayoutException implements Exception {
  SheetLayoutException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Exact geometry of an OMR sheet, in millimetres.
///
/// Everything the printer draws and everything the scanner reads comes from
/// this one class, so the two can never disagree.
///
/// Page features:
///  * four solid square corner markers used to find and flatten the page;
///  * a small solid orientation mark right of the top-left marker, so a photo
///    taken upside-down or sideways is still read correctly;
///  * an optional roll/ID grid (one column per digit, rows 0-9);
///  * question rows laid out in columns.
class SheetLayout {
  SheetLayout(this.config) {
    _validate();
    _build();
  }

  final SheetConfig config;

  // Page.
  static const double pageWidth = 210;
  static const double pageHeight = 297;

  // Corner markers.
  static const double markerSize = 8;
  static const double markerInset = 10;

  // Orientation mark (solid square to the right of the top-left marker).
  static const double orientationSize = 4.5;
  static const MmPoint orientationCenter = MmPoint(30, 14);

  // Bubbles.
  static const double bubbleRadius = 2.2;
  static const double pitch = 5.6;
  static const double labelWidth = 8;
  static const double columnGap = 4;

  // Vertical bands.
  static const double contentLeft = 22;
  static const double contentRight = 188;
  static const double idLabelY = 50;
  static const double idWriteBoxY = 54;
  static const double idFirstRowY = 64;
  static const double questionsTopWithId = 136;
  static const double questionsTopWithoutId = 72;
  static const double questionsBottomLimit = 272;

  /// Centres of the corner markers in order TL, TR, BR, BL (clockwise).
  static const List<MmPoint> markerCenters = [
    MmPoint(markerInset + markerSize / 2, markerInset + markerSize / 2),
    MmPoint(pageWidth - markerInset - markerSize / 2, markerInset + markerSize / 2),
    MmPoint(pageWidth - markerInset - markerSize / 2, pageHeight - markerInset - markerSize / 2),
    MmPoint(markerInset + markerSize / 2, pageHeight - markerInset - markerSize / 2),
  ];

  late final int rowsPerColumn;
  late final int columnCount;
  late final double questionsTop;
  late final double columnWidth;
  late final double gridLeft;

  /// Bubble centres per question: `questionBubbles[q][option]`.
  late final List<List<MmPoint>> questionBubbles;

  /// Bubble centres per ID digit column: `idBubbles[digit][value 0..9]`.
  late final List<List<MmPoint>> idBubbles;

  /// Where the question number label is drawn (right edge, row centre).
  late final List<MmPoint> questionLabelAnchors;

  /// Left x of each question column.
  late final List<double> columnLefts;

  static double columnWidthFor(int optionCount) => labelWidth + optionCount * pitch + columnGap;

  static int rowsFor(bool hasId) {
    final top = hasId ? questionsTopWithId : questionsTopWithoutId;
    return ((questionsBottomLimit - top) / pitch).floor() + 1;
  }

  static int maxColumnsFor(int optionCount) =>
      ((contentRight - contentLeft + columnGap) / columnWidthFor(optionCount)).floor();

  /// Largest number of questions that fits on one sheet.
  static int maxQuestionsFor(int optionCount, {required bool hasId}) => rowsFor(hasId) * maxColumnsFor(optionCount);

  void _validate() {
    final c = config;
    if (c.optionCount < SheetConfig.minOptions || c.optionCount > SheetConfig.maxOptions) {
      throw SheetLayoutException(
        'Options per question must be between ${SheetConfig.minOptions} and ${SheetConfig.maxOptions}.',
      );
    }
    if (c.idDigits < 0 || c.idDigits > SheetConfig.maxIdDigits) {
      throw SheetLayoutException('ID digits must be between 0 and ${SheetConfig.maxIdDigits}.');
    }
    if (c.questionCount < 1) {
      throw SheetLayoutException('A sheet needs at least one question.');
    }
    final max = maxQuestionsFor(c.optionCount, hasId: c.hasIdBlock);
    if (c.questionCount > max) {
      throw SheetLayoutException(
        'At most $max questions fit on one sheet with ${c.optionCount} options'
        '${c.hasIdBlock ? ' and an ID block' : ''}.',
      );
    }
  }

  void _build() {
    final c = config;
    questionsTop = c.hasIdBlock ? questionsTopWithId : questionsTopWithoutId;
    final maxRows = rowsFor(c.hasIdBlock);
    columnCount = (c.questionCount / maxRows).ceil();
    // Spread questions evenly across the columns we need.
    rowsPerColumn = (c.questionCount / columnCount).ceil();
    columnWidth = columnWidthFor(c.optionCount);

    final totalWidth = columnCount * columnWidth - columnGap;
    gridLeft = (pageWidth - totalWidth) / 2;
    columnLefts = [for (var col = 0; col < columnCount; col++) gridLeft + col * columnWidth];

    final bubbles = <List<MmPoint>>[];
    final labels = <MmPoint>[];
    for (var q = 0; q < c.questionCount; q++) {
      final col = q ~/ rowsPerColumn;
      final row = q % rowsPerColumn;
      final left = columnLefts[col];
      final y = questionsTop + row * pitch;
      labels.add(MmPoint(left + labelWidth - 1.2, y));
      bubbles.add([for (var o = 0; o < c.optionCount; o++) MmPoint(left + labelWidth + pitch / 2 + o * pitch, y)]);
    }
    questionBubbles = bubbles;
    questionLabelAnchors = labels;

    idBubbles = [
      for (var d = 0; d < c.idDigits; d++)
        [for (var v = 0; v < 10; v++) MmPoint(idLeft + pitch / 2 + d * pitch, idFirstRowY + v * pitch)],
    ];
  }

  /// Left edge of the ID grid.
  double get idLeft => contentLeft + 2;

  /// Right edge of the ID grid.
  double get idRight => idLeft + config.idDigits * pitch;

  /// Y of the option-letter header above each question column.
  double get optionHeaderY => questionsTop - pitch;

  /// Every bubble on the sheet, useful for drawing overlays.
  Iterable<MmPoint> get allBubbles sync* {
    for (final q in questionBubbles) {
      yield* q;
    }
    for (final d in idBubbles) {
      yield* d;
    }
  }

  /// Finds the bubble nearest to [p] (within 1.5 bubble radii).
  /// Returns `(isId, group, index)` or null.
  ({bool isId, int group, int index})? hitTest(MmPoint p) {
    final maxDist = bubbleRadius * 1.5;
    ({bool isId, int group, int index})? best;
    var bestDist = maxDist;
    void check(List<List<MmPoint>> groups, bool isId) {
      for (var g = 0; g < groups.length; g++) {
        for (var i = 0; i < groups[g].length; i++) {
          final b = groups[g][i];
          final d = math.sqrt(math.pow(b.x - p.x, 2) + math.pow(b.y - p.y, 2));
          if (d < bestDist) {
            bestDist = d;
            best = (isId: isId, group: g, index: i);
          }
        }
      }
    }

    check(questionBubbles, false);
    check(idBubbles, true);
    return best;
  }
}
