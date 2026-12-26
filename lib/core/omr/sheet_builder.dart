import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'homography.dart';
import 'image_ops.dart';
import 'page_aligner.dart';
import 'sheet_config.dart';
import 'sheet_layout.dart';

/// Paper sizes offered for sheets the app didn't print, in mm, upright.
enum PaperSize {
  a4(210, 297),
  letter(215.9, 279.4),
  legal(215.9, 355.6);

  const PaperSize(this.width, this.height);
  final double width;
  final double height;
}

/// What a block of bubbles on the sheet means.
enum BlockKind { questions, roll, set }

/// A regular grid of bubbles on a sheet the app didn't print, given by the
/// centres of its corner bubbles.
class BubbleBlock {
  const BubbleBlock({
    required this.kind,
    required this.rows,
    required this.cols,
    required this.topLeft,
    required this.topRight,
    required this.bottomLeft,
    this.radius = 2.2,
    this.firstDigit = 0,
    this.snapped = false,
  });

  final BlockKind kind;

  /// Questions: one row each. Roll: the ten digits. Set: one row.
  final int rows;

  /// Questions: options. Roll: digits of the number. Set: the four codes.
  final int cols;
  final MmPoint topLeft;
  final MmPoint topRight;
  final MmPoint bottomLeft;
  final double radius;

  /// Roll grids start at 0, or at 1 with 0 at the bottom.
  final int firstDigit;

  /// The grid was found on the printed circles, not just placed by hand.
  final bool snapped;

  MmPoint get bottomRight => MmPoint(topRight.x + bottomLeft.x - topLeft.x, topRight.y + bottomLeft.y - topLeft.y);

  MmPoint at(int row, int col) {
    final u = cols > 1 ? col / (cols - 1) : 0.0, v = rows > 1 ? row / (rows - 1) : 0.0;
    return MmPoint(
      topLeft.x + u * (topRight.x - topLeft.x) + v * (bottomLeft.x - topLeft.x),
      topLeft.y + u * (topRight.y - topLeft.y) + v * (bottomLeft.y - topLeft.y),
    );
  }

  /// The same grid stretched between two opposite corner bubbles, square to the page.
  BubbleBlock between(MmPoint a, MmPoint b) => BubbleBlock(
    kind: kind,
    rows: rows,
    cols: cols,
    topLeft: a,
    topRight: MmPoint(cols > 1 ? b.x : a.x, a.y),
    bottomLeft: MmPoint(a.x, rows > 1 ? b.y : a.y),
    radius: radius,
    firstDigit: firstDigit,
  );

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'rows': rows,
    'cols': cols,
    'corners': [topLeft.toJson(), topRight.toJson(), bottomLeft.toJson()],
    'radius': radius,
    'firstDigit': firstDigit,
  };
}

/// Moves a roughly placed grid onto the circles printed on [sheet].
///
/// Returns null when no circles are found under it, so the teacher is told
/// instead of getting a grid that is slightly off.
BubbleBlock? snapToCircles(GrayImage sheet, double pixelsPerMm, BubbleBlock block) {
  final pitchX = block.cols > 1 ? (block.topRight.x - block.topLeft.x).abs() / (block.cols - 1) : double.infinity;
  final pitchY = block.rows > 1 ? (block.bottomLeft.y - block.topLeft.y).abs() / (block.rows - 1) : double.infinity;
  final pitch = math.min(pitchX, pitchY);
  if (!pitch.isFinite || pitch < 2) return null;

  // How dark the line is along a circle here, against just inside and outside
  // it. A printed circle is dark all the way round, while a letter or a ruled
  // line is dark in places, so the weaker half of the circle decides.
  const angles = 20;
  final cos = [for (var i = 0; i < angles; i++) math.cos(2 * math.pi * i / angles)];
  final sin = [for (var i = 0; i < angles; i++) math.sin(2 * math.pi * i / angles)];
  double ringness(double x, double y, double r) {
    double at(int i, double radius) =>
        sheet.sample((x + cos[i] * radius) * pixelsPerMm - 0.5, (y + sin[i] * radius) * pixelsPerMm - 0.5);
    final contrast = Float64List(angles);
    for (var i = 0; i < angles; i++) {
      final outside = at(i, r + 0.6), inside = at(i, r - 0.6);
      contrast[i] = (math.min(inside, outside) - at(i, r)) / math.max(40, outside);
    }
    contrast.sort();
    var s = 0.0;
    for (var i = 0; i < angles ~/ 2; i++) {
      s += contrast[i];
    }
    return s / (angles ~/ 2);
  }

  final points = [
    for (var r = 0; r < block.rows; r++)
      for (var c = 0; c < block.cols; c++) (row: r, col: c),
  ];
  // Enough bubbles to judge by, spread over the grid.
  final some = points.length <= 40 ? points : [for (var i = 0; i < 40; i++) points[i * points.length ~/ 40]];
  final radii = [for (var r = 1.2; r <= math.min(4.0, pitch * 0.62); r += 0.1) r];
  if (radii.isEmpty) return null;

  // First the whole grid together: where, and how big are the circles?
  final reach = math.min(2.5, pitch * 0.48);
  var best = double.negativeInfinity, bx = 0.0, by = 0.0, br = radii.first;
  for (var i = 0; i < radii.length; i += 2) {
    for (var dy = -reach; dy <= reach; dy += 0.25) {
      for (var dx = -reach; dx <= reach; dx += 0.25) {
        var s = 0.0;
        for (final p in some) {
          final m = block.at(p.row, p.col);
          s += ringness(m.x + dx, m.y + dy, radii[i]).clamp(-0.05, 0.4);
        }
        if (s > best) {
          best = s;
          bx = dx;
          by = dy;
          br = radii[i];
        }
      }
    }
  }

  // Then each circle by itself, and one straight grid through all of them.
  var grid = _moved(block, bx, by);
  var hits = 0;
  for (final step in const [0.25, 0.1]) {
    final near = step * 5;
    final from = <({int row, int col, MmPoint at})>[];
    final radiusOf = <double>[];
    for (final p in points) {
      final m = grid.at(p.row, p.col);
      var top = 0.0, x = m.x, y = m.y, rr = br;
      for (final r in [br - 0.2, br - 0.1, br, br + 0.1, br + 0.2]) {
        for (var dy = -near; dy <= near; dy += step) {
          for (var dx = -near; dx <= near; dx += step) {
            final v = ringness(m.x + dx, m.y + dy, r);
            if (v > top) {
              top = v;
              x = m.x + dx;
              y = m.y + dy;
              rr = r;
            }
          }
        }
      }
      if (top > 0.03) {
        from.add((row: p.row, col: p.col, at: MmPoint(x, y)));
        radiusOf.add(rr);
      }
    }
    hits = from.length;
    if (hits < math.max(3, points.length * 0.6)) return null;
    radiusOf.sort();
    br = radiusOf[radiusOf.length ~/ 2];
    grid = _fitGrid(grid, from);
  }
  return BubbleBlock(
    kind: block.kind,
    rows: block.rows,
    cols: block.cols,
    topLeft: grid.topLeft,
    topRight: grid.topRight,
    bottomLeft: grid.bottomLeft,
    radius: br,
    firstDigit: block.firstDigit,
    snapped: true,
  );
}

BubbleBlock _moved(BubbleBlock b, double dx, double dy) {
  MmPoint m(MmPoint p) => MmPoint(p.x + dx, p.y + dy);
  return _withCorners(b, m(b.topLeft), m(b.topRight), m(b.bottomLeft));
}

BubbleBlock _withCorners(BubbleBlock b, MmPoint tl, MmPoint tr, MmPoint bl) => BubbleBlock(
  kind: b.kind,
  rows: b.rows,
  cols: b.cols,
  topLeft: tl,
  topRight: tr,
  bottomLeft: bl,
  radius: b.radius,
  firstDigit: b.firstDigit,
);

/// Least-squares grid (origin plus one step right and one step down) through
/// the circles found, leaving out the ones that don't line up.
BubbleBlock _fitGrid(BubbleBlock b, List<({int row, int col, MmPoint at})> found) {
  var use = found;
  var grid = b;
  for (var round = 0; round < 2; round++) {
    List<double> solve(double Function(MmPoint) coord) {
      // Unknowns: origin, per column, per row. A single row or column has no step.
      final m = List.generate(3, (_) => List<double>.filled(4, 0));
      for (final f in use) {
        final k = [1.0, f.col.toDouble(), f.row.toDouble()];
        for (var i = 0; i < 3; i++) {
          for (var j = 0; j < 3; j++) {
            m[i][j] += k[i] * k[j];
          }
          m[i][3] += k[i] * coord(f.at);
        }
      }
      for (var i = 0; i < 3; i++) {
        m[i][i] += 1e-9;
      }
      for (var c = 0; c < 3; c++) {
        for (var r = 0; r < 3; r++) {
          if (r == c) continue;
          final f = m[r][c] / m[c][c];
          for (var k = c; k < 4; k++) {
            m[r][k] -= f * m[c][k];
          }
        }
      }
      return [for (var i = 0; i < 3; i++) m[i][3] / m[i][i]];
    }

    final x = solve((p) => p.x), y = solve((p) => p.y);
    MmPoint at(int row, int col) => MmPoint(x[0] + x[1] * col + x[2] * row, y[0] + y[1] * col + y[2] * row);
    grid = _withCorners(b, at(0, 0), at(0, b.cols - 1), at(b.rows - 1, 0));
    use = [
      for (final f in found)
        if (math.pow(at(f.row, f.col).x - f.at.x, 2) + math.pow(at(f.row, f.col).y - f.at.y, 2) < 0.36) f,
    ];
    if (use.length < 3) break;
  }
  return grid;
}

/// Flattens the photo of a blank sheet. [corners] are the page's corners in
/// the photo, clockwise from the sheet's top left.
GrayImage flattenPage(GrayImage photo, List<Vec2> corners, double width, double height) {
  const s = SheetPicture.scale;
  final w = width * s, h = height * s;
  final toPhoto = Homography.fromPoints([const Vec2(0, 0), Vec2(w, 0), Vec2(w, h), Vec2(0, h)], corners);
  return warp(photo, toPhoto, w.round(), h.round());
}

/// Puts the blocks together into the layout the scanner reads.
///
/// Questions are numbered block by block, in the order of [blocks].
SheetTemplate buildTemplate({
  required String name,
  required Uint8List sheetJpg,
  required double width,
  required double height,
  required List<BubbleBlock> blocks,
}) {
  final questions = <List<MmPoint>>[];
  final id = <List<MmPoint>>[];
  var set = const <MmPoint>[];
  for (final b in blocks) {
    switch (b.kind) {
      case BlockKind.questions:
        for (var r = 0; r < b.rows; r++) {
          questions.add([for (var c = 0; c < b.cols; c++) b.at(r, c)]);
        }
      case BlockKind.roll:
        for (var c = 0; c < b.cols; c++) {
          id.add([for (var v = 0; v < 10; v++) b.at((v - b.firstDigit + 10) % 10, c)]);
        }
      case BlockKind.set:
        set = [for (var c = 0; c < b.cols; c++) b.at(0, c)];
    }
  }
  final radii = [for (final b in blocks) b.radius]..sort();
  const inset = 10.0;
  return SheetTemplate(
    version: SheetTemplate.currentVersion,
    config: SheetConfig(
      questionCount: questions.length,
      optionCount: questions.isEmpty ? 4 : questions.first.length,
      idDigits: id.length,
      hasSetCode: set.isNotEmpty,
      showName: false,
    ),
    // Any four points do: the page is found by its printing, not by marks.
    markerCenters: [
      const MmPoint(inset, inset),
      MmPoint(width - inset, inset),
      MmPoint(width - inset, height - inset),
      MmPoint(inset, height - inset),
    ],
    orientationCenter: const MmPoint(0, 0),
    orientationSize: 0,
    bubbleRadius: radii[radii.length ~/ 2],
    questionBubbles: questions,
    idBubbles: id,
    setBubbles: set,
    pageWidth: width,
    pageHeight: height,
    picture: SheetPicture(name: name, jpg: sheetJpg),
  );
}

/// The blank sheet as a small JPEG to keep with the template.
Uint8List encodeSheet(GrayImage sheet) => Uint8List.fromList(img.encodeJpg(sheet.toImage(), quality: 80));

/// Corners to start from when the teacher marks out the page: the paper if it
/// is found, else the whole picture. Clockwise from the top left on screen.
List<Vec2> guessPageCorners(GrayImage photo) {
  final w = photo.width.toDouble(), h = photo.height.toDouble();
  final found = findPaper(photo);
  if (found == null) return [const Vec2(0, 0), Vec2(w, 0), Vec2(w, h), Vec2(0, h)];
  var first = 0;
  for (var i = 1; i < 4; i++) {
    if (found[i].x + found[i].y < found[first].x + found[first].y) first = i;
  }
  return [for (var i = 0; i < 4; i++) found[(first + i) % 4]];
}
