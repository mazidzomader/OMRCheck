import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'sheet_config.dart';

/// A point in sheet space, measured in millimetres from the top-left corner
/// of an A4 portrait page.
class MmPoint {
  const MmPoint(this.x, this.y);
  final double x;
  final double y;

  List<double> toJson() => [x, y];
  factory MmPoint.fromJson(List<dynamic> j) => MmPoint((j[0] as num).toDouble(), (j[1] as num).toDouble());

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

enum BubbleKind { question, id, set }

/// The blank sheet of a template made in the app from the teacher's own sheet.
/// The scanner finds the page by comparing photos with it.
class SheetPicture {
  const SheetPicture({required this.name, required this.jpg});

  /// Resolution of [jpg], px/mm.
  static const double scale = 3;

  final String name;
  final Uint8List jpg;
}

/// The geometry the scanner needs, saved with every generated sheet
/// (FEATURES.md §3.1: "A layout template saved with the sheet").
class SheetTemplate {
  const SheetTemplate({
    required this.version,
    required this.config,
    required this.markerCenters,
    required this.orientationCenter,
    required this.orientationSize,
    required this.bubbleRadius,
    required this.questionBubbles,
    required this.idBubbles,
    required this.setBubbles,
    this.pageWidth = SheetLayout.pageWidth,
    this.pageHeight = SheetLayout.pageHeight,
    this.picture,
  });

  static const int currentVersion = 1;

  final int version;
  final SheetConfig config;

  /// TL, TR, BR, BL (clockwise), mm.
  final List<MmPoint> markerCenters;
  final MmPoint orientationCenter;
  final double orientationSize;
  final double bubbleRadius;

  /// `questionBubbles[q][option]`
  final List<List<MmPoint>> questionBubbles;

  /// `idBubbles[digit][value 0..9]`
  final List<List<MmPoint>> idBubbles;

  /// Set code A–D; empty when the sheet has no set code.
  final List<MmPoint> setBubbles;

  /// Page size in mm.
  final double pageWidth;
  final double pageHeight;

  /// Set only for sheets the app didn't print (FEATURES.md §5: "existing board
  /// sheets through a template builder").
  final SheetPicture? picture;

  bool get isOwnSheet => picture == null;

  Iterable<MmPoint> get allBubbles sync* {
    for (final q in questionBubbles) {
      yield* q;
    }
    for (final d in idBubbles) {
      yield* d;
    }
    yield* setBubbles;
  }

  /// Finds the bubble nearest to [p] (within 1.5 bubble radii).
  ({BubbleKind kind, int group, int index})? hitTest(MmPoint p) {
    final maxDist = bubbleRadius * 1.5;
    ({BubbleKind kind, int group, int index})? best;
    var bestDist = maxDist;
    void check(List<List<MmPoint>> groups, BubbleKind kind) {
      for (var g = 0; g < groups.length; g++) {
        for (var i = 0; i < groups[g].length; i++) {
          final b = groups[g][i];
          final d = math.sqrt(math.pow(b.x - p.x, 2) + math.pow(b.y - p.y, 2));
          if (d < bestDist) {
            bestDist = d;
            best = (kind: kind, group: g, index: i);
          }
        }
      }
    }

    check(questionBubbles, BubbleKind.question);
    check(idBubbles, BubbleKind.id);
    if (setBubbles.isNotEmpty) check([setBubbles], BubbleKind.set);
    return best;
  }

  Map<String, dynamic> toJson() => {
    'version': version,
    'config': config.toJson(),
    'markers': [for (final m in markerCenters) m.toJson()],
    'orientation': orientationCenter.toJson(),
    'orientationSize': orientationSize,
    'bubbleRadius': bubbleRadius,
    'questions': [
      for (final q in questionBubbles) [for (final b in q) b.toJson()],
    ],
    'id': [
      for (final d in idBubbles) [for (final b in d) b.toJson()],
    ],
    'set': [for (final b in setBubbles) b.toJson()],
    'page': [pageWidth, pageHeight],
    if (picture != null) 'picture': {'name': picture!.name, 'jpg': base64Encode(picture!.jpg)},
  };

  factory SheetTemplate.fromJson(Map<String, dynamic> j) {
    List<MmPoint> pts(List<dynamic> l) => [for (final p in l) MmPoint.fromJson(p as List<dynamic>)];
    return SheetTemplate(
      version: j['version'] as int,
      config: SheetConfig.fromJson(j['config'] as Map<String, dynamic>),
      markerCenters: pts(j['markers'] as List),
      orientationCenter: MmPoint.fromJson(j['orientation'] as List),
      orientationSize: (j['orientationSize'] as num).toDouble(),
      bubbleRadius: (j['bubbleRadius'] as num).toDouble(),
      questionBubbles: [for (final q in j['questions'] as List) pts(q as List)],
      idBubbles: [for (final d in j['id'] as List) pts(d as List)],
      setBubbles: pts(j['set'] as List),
      pageWidth: ((j['page'] as List?)?[0] as num?)?.toDouble() ?? SheetLayout.pageWidth,
      pageHeight: ((j['page'] as List?)?[1] as num?)?.toDouble() ?? SheetLayout.pageHeight,
      picture: j['picture'] == null
          ? null
          : SheetPicture(name: j['picture']['name'] as String, jpg: base64Decode(j['picture']['jpg'] as String)),
    );
  }
}

/// Exact geometry of an OMR sheet, in millimetres.
///
/// Everything the printer draws comes from this class, and the scanner reads
/// the [template] it produces, so the two can never disagree.
///
/// Page features:
///  * four solid square corner markers used to find and flatten the page;
///  * a small solid orientation mark right of the top-left marker;
///  * an optional roll/ID grid (one column per digit, rows 0-9);
///  * an optional set/version code row (A–D);
///  * question rows laid out in columns.
class SheetLayout {
  /// [legacy] lifts the 100-question cap for exams saved before it existed,
  /// so sheets that were already printed stay readable.
  SheetLayout(this.config, {this.legacy = false}) {
    _validate();
    _build();
  }

  final SheetConfig config;
  final bool legacy;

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

  /// One-page rule: never more than this many questions (FEATURES.md §3.1).
  static const int absoluteMaxQuestions = 100;

  // Vertical bands.
  static const double contentLeft = 22;
  static const double contentRight = 188;
  static const double idLabelY = 50;
  static const double idWriteBoxY = 54;
  static const double idFirstRowY = 64;
  static const double questionsTopWithId = 136;
  static const double questionsTopWithoutId = 72;
  static const double questionsTopWithSetNoId = 96;
  static const double questionsBottomLimit = 272;

  // Set code row.
  static const double setRowYWithId = 110;
  static const double setRowYWithoutId = 82;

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

  /// Set code bubbles A–D (empty if the sheet has no set code).
  late final List<MmPoint> setBubbles;

  /// Where the question number label is drawn (right edge, row centre).
  late final List<MmPoint> questionLabelAnchors;

  /// Left x of each question column.
  late final List<double> columnLefts;

  static double columnWidthFor(int optionCount) => labelWidth + optionCount * pitch + columnGap;

  static double questionsTopFor({required bool hasId, required bool hasSetCode}) {
    if (hasId) return questionsTopWithId;
    return hasSetCode ? questionsTopWithSetNoId : questionsTopWithoutId;
  }

  static int rowsFor({required bool hasId, bool hasSetCode = false}) {
    final top = questionsTopFor(hasId: hasId, hasSetCode: hasSetCode);
    return ((questionsBottomLimit - top) / pitch).floor() + 1;
  }

  static int maxColumnsFor(int optionCount) =>
      ((contentRight - contentLeft + columnGap) / columnWidthFor(optionCount)).floor();

  /// Largest number of questions that fits on one sheet. Depends on the
  /// options, the ID block and the set code, and never exceeds 100.
  static int maxQuestionsFor(int optionCount, {required bool hasId, bool hasSetCode = false}) =>
      math.min(absoluteMaxQuestions, rowsFor(hasId: hasId, hasSetCode: hasSetCode) * maxColumnsFor(optionCount));

  static int maxQuestionsForConfig(SheetConfig c) =>
      maxQuestionsFor(c.optionCount, hasId: c.hasIdBlock, hasSetCode: c.hasSetCode);

  void _validate() {
    final c = config;
    if (c.optionCount < SheetConfig.minOptions || c.optionCount > SheetConfig.maxOptions) {
      throw SheetLayoutException(
        'Options per question must be between ${SheetConfig.minOptions} and ${SheetConfig.maxOptions}.',
      );
    }
    if (c.idDigits < 0 || c.idDigits > SheetConfig.maxIdDigits) {
      throw SheetLayoutException('Roll/ID digits must be between 0 and ${SheetConfig.maxIdDigits}.');
    }
    if (c.questionCount < 1) {
      throw SheetLayoutException('A sheet needs at least one question.');
    }
    final max = legacy
        ? rowsFor(hasId: c.hasIdBlock, hasSetCode: c.hasSetCode) * maxColumnsFor(c.optionCount)
        : maxQuestionsForConfig(c);
    if (c.questionCount > max) {
      throw SheetLayoutException('At most $max questions fit on one page with these settings.');
    }
  }

  void _build() {
    final c = config;
    questionsTop = questionsTopFor(hasId: c.hasIdBlock, hasSetCode: c.hasSetCode);
    final maxRows = rowsFor(hasId: c.hasIdBlock, hasSetCode: c.hasSetCode);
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

    setBubbles = c.hasSetCode
        ? [for (var s = 0; s < SheetConfig.setCount; s++) MmPoint(setBubblesLeft + pitch / 2 + s * pitch, setRowY)]
        : const [];
  }

  /// Left edge of the ID grid.
  double get idLeft => contentLeft + 2;

  /// Right edge of the ID grid.
  double get idRight => idLeft + config.idDigits * pitch;

  /// Y of the set code row.
  double get setRowY => config.hasIdBlock ? setRowYWithId : setRowYWithoutId;

  /// Left x of the set code label.
  double get setLabelLeft => config.hasIdBlock ? idRight + 10 : contentLeft + 2;

  /// Left x of the first set code bubble.
  double get setBubblesLeft => setLabelLeft + 20;

  /// Y of the option-letter header above each question column.
  double get optionHeaderY => questionsTop - pitch;

  Iterable<MmPoint> get allBubbles => template.allBubbles;

  ({BubbleKind kind, int group, int index})? hitTest(MmPoint p) => template.hitTest(p);

  late final SheetTemplate template = SheetTemplate(
    version: SheetTemplate.currentVersion,
    config: config,
    markerCenters: markerCenters,
    orientationCenter: orientationCenter,
    orientationSize: orientationSize,
    bubbleRadius: bubbleRadius,
    questionBubbles: questionBubbles,
    idBubbles: idBubbles,
    setBubbles: setBubbles,
  );
}
