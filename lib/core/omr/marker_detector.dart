import 'dart:math' as math;

import 'homography.dart';
import 'image_ops.dart';
import 'omr_exception.dart';
import 'sheet_layout.dart';

/// Finds the four corner markers of a sheet in a grayscale photo and works out
/// which way up the sheet is.
class MarkerDetector {
  const MarkerDetector();

  /// Returns a homography mapping sheet millimetres → image pixels.
  Homography locateSheet(GrayImage g) {
    final quad = findMarkerQuad(g);
    return resolveOrientation(g, quad);
  }

  /// How well the printed marks must fit (see [_markFit] and [_cornerFit]) for
  /// a set of corners to count as one real sheet.
  static const double _minFit = 0.3;

  /// Returns the 4 marker centres sorted clockwise (image coordinates).
  ///
  /// Dark squares can also come from a second sheet or from things on the
  /// desk, so corners are preferred when the squares have the size the sheet
  /// prints and the orientation mark sits exactly in its place. With [requireMark], nothing else is accepted.
  List<Vec2> findMarkerQuad(GrayImage g, {bool requireMark = false}) {
    final minDim = math.min(g.width, g.height);
    var window = math.max(15, minDim ~/ 8);
    if (window.isEven) window++;
    final mask = adaptiveThreshold(g, window: window, t: 0.2);
    final minSide = minDim * 0.012;
    final maxSide = minDim * 0.15;
    final blobs =
        connectedComponents(mask, g.width, g.height, minArea: math.max(12, (minSide * minSide * 0.6).round()))
            .where(
              (b) =>
                  !b.touchesBorder &&
                  b.aspect >= 0.5 &&
                  b.aspect <= 2.0 &&
                  b.fillRatio >= 0.55 &&
                  b.boxWidth >= minSide &&
                  b.boxHeight >= minSide &&
                  b.boxWidth <= maxSide &&
                  b.boxHeight <= maxSide,
            )
            .toList()
          ..sort((a, b) => b.area.compareTo(a.area));

    final candidates = blobs.take(14).toList();
    if (candidates.length < 4) {
      throw const OmrException(OmrErrorCode.markersNotFound);
    }

    final imageArea = g.width * g.height.toDouble();
    final quads = <({List<Vec2> points, List<int> blobAreas, double area})>[];
    final n = candidates.length;
    for (var a = 0; a < n - 3; a++) {
      for (var b = a + 1; b < n - 2; b++) {
        for (var c = b + 1; c < n - 1; c++) {
          for (var d = c + 1; d < n; d++) {
            final group = [candidates[a], candidates[b], candidates[c], candidates[d]];
            // Candidates are sorted by area, so [a] is the largest and [d] the smallest.
            if (group[3].area / group[0].area < 0.4) continue;
            final centers = [for (final blob in group) blob.center];
            final pts = sortClockwise(centers);
            if (!_isConvex(pts)) continue;
            if (!_sidesPlausible(pts)) continue;
            final area = _quadArea(pts);
            if (area < imageArea * 0.12) continue;
            final blobAreas = [for (final p in pts) group[centers.indexOf(p)].area];
            quads.add((points: pts, blobAreas: blobAreas, area: area));
          }
        }
      }
    }
    quads.sort((a, b) => b.area.compareTo(a.area));
    List<Vec2>? best;
    var bestFit = _minFit;
    for (final q in quads) {
      var fit = 0.0;
      for (final o in _orientations(g, q.points)) {
        if (o.aspectOk) fit = math.max(fit, _markFit(g, o.h) * _cornerFit(o.h, q.points, q.blobAreas));
      }
      // Largest first, so a smaller set of corners must fit clearly better.
      if (best == null ? fit >= bestFit : fit > bestFit + 0.1) {
        best = q.points;
        bestFit = fit;
      }
    }
    if (best != null) return best;
    if (quads.isEmpty || requireMark) throw const OmrException(OmrErrorCode.markersNotFound);
    return quads.first.points;
  }

  /// Picks which detected corner is the sheet's top-left by checking the
  /// orientation mark, and returns the mm → image homography.
  Homography resolveOrientation(GrayImage g, List<Vec2> clockwise) {
    final options = _orientations(g, clockwise);
    if (options.isEmpty) throw const OmrException(OmrErrorCode.markersNotFound);
    final pool = options.where((o) => o.aspectOk).toList();
    final ranked = (pool.isEmpty ? options : pool)..sort((a, b) => b.darkness.compareTo(a.darkness));
    return ranked.first.h;
  }

  /// The four ways the sheet could lie on these corners, each with how clearly
  /// the orientation mark shows.
  List<({Homography h, double darkness, bool aspectOk})> _orientations(GrayImage g, List<Vec2> clockwise) {
    final sheetCorners = [for (final m in SheetLayout.markerCenters) Vec2(m.x, m.y)];
    final options = <({Homography h, double darkness, bool aspectOk})>[];
    for (var k = 0; k < 4; k++) {
      final dst = [for (var i = 0; i < 4; i++) clockwise[(k + i) % 4]];
      final Homography h;
      try {
        h = Homography.fromPoints(sheetCorners, dst);
      } on ArgumentError {
        continue;
      }
      // Sheet is portrait: top+bottom edges must be shorter than left+right.
      final horizontal = _dist(dst[0], dst[1]) + _dist(dst[2], dst[3]);
      final vertical = _dist(dst[1], dst[2]) + _dist(dst[3], dst[0]);
      options.add((h: h, darkness: _orientationDarkness(g, h), aspectOk: horizontal < vertical));
    }
    return options;
  }

  /// 0..1: how close the squares found are to the size this view of the sheet
  /// gives them, for the square that fits worst.
  static double _cornerFit(Homography mmToImage, List<Vec2> clockwise, List<int> blobAreas) {
    const half = SheetLayout.markerSize / 2;
    var worst = 1.0;
    for (final m in SheetLayout.markerCenters) {
      final centre = mmToImage.map(m.x, m.y);
      var i = 0;
      for (var j = 1; j < 4; j++) {
        if (_dist(clockwise[j], centre) < _dist(clockwise[i], centre)) i = j;
      }
      final expected = _quadArea([
        mmToImage.map(m.x - half, m.y - half),
        mmToImage.map(m.x + half, m.y - half),
        mmToImage.map(m.x + half, m.y + half),
        mmToImage.map(m.x - half, m.y + half),
      ]);
      if (expected <= 0) return 0;
      worst = math.min(worst, math.min(expected, blobAreas[i]) / math.max(expected, blobAreas[i]));
    }
    return worst;
  }

  /// 0..1: how exactly the orientation mark sits where the sheet prints it:
  /// dark right up to its edges, and lighter paper on all four sides.
  static double _markFit(GrayImage g, Homography mmToImage) {
    const c = SheetLayout.orientationCenter;
    const half = SheetLayout.orientationSize / 2;
    double at(double dx, double dy) {
      final p = mmToImage.map(c.x + dx, c.y + dy);
      return g.sample(p.x, p.y);
    }

    var lightestInside = 0.0, darkestOutside = 255.0;
    for (final (dx, dy) in const [(-1.0, 0.0), (1.0, 0.0), (0.0, -1.0), (0.0, 1.0)]) {
      lightestInside = math.max(lightestInside, at(dx * half * 0.65, dy * half * 0.65));
      darkestOutside = math.min(darkestOutside, at(dx * half * 1.6, dy * half * 1.6));
    }
    if (darkestOutside <= 1) return 0;
    return ((darkestOutside - lightestInside) / darkestOutside).clamp(0.0, 1.0);
  }

  /// How much darker the orientation mark area is than nearby paper (0..1).
  double _orientationDarkness(GrayImage g, Homography mmToImage) {
    const c = SheetLayout.orientationCenter;
    const half = SheetLayout.orientationSize / 2 * 0.6;
    var inner = 0.0, innerN = 0;
    for (var dy = -half; dy <= half; dy += half / 2) {
      for (var dx = -half; dx <= half; dx += half / 2) {
        final p = mmToImage.map(c.x + dx, c.y + dy);
        inner += g.sample(p.x, p.y);
        innerN++;
      }
    }
    // Paper reference: blank points right of and above the mark (the header
    // title starts below y = 21 mm, so stay above it).
    var paper = 0.0, paperN = 0;
    for (final off in const [(6.0, 0.0), (9.0, 0.0), (0.0, -5.0), (6.0, -4.0)]) {
      final p = mmToImage.map(c.x + off.$1, c.y + off.$2);
      paper += g.sample(p.x, p.y);
      paperN++;
    }
    final innerMean = inner / innerN, paperMean = paper / paperN;
    if (paperMean <= 1) return 0;
    return ((paperMean - innerMean) / paperMean).clamp(0.0, 1.0);
  }

  static List<Vec2> sortClockwise(List<Vec2> pts) {
    final cx = pts.fold<double>(0, (s, p) => s + p.x) / pts.length;
    final cy = pts.fold<double>(0, (s, p) => s + p.y) / pts.length;
    // Image y axis points down, so ascending atan2 is clockwise on screen.
    return [...pts]..sort((a, b) => math.atan2(a.y - cy, a.x - cx).compareTo(math.atan2(b.y - cy, b.x - cx)));
  }

  static bool _isConvex(List<Vec2> p) {
    var sign = 0;
    for (var i = 0; i < 4; i++) {
      final e1 = p[(i + 1) % 4] - p[i];
      final e2 = p[(i + 2) % 4] - p[(i + 1) % 4];
      final z = e1.cross(e2);
      final s = z > 0 ? 1 : (z < 0 ? -1 : 0);
      if (s == 0) return false;
      if (sign == 0) {
        sign = s;
      } else if (s != sign) {
        return false;
      }
    }
    return true;
  }

  /// Opposite sides must be similar (perspective tolerance) and the overall
  /// aspect must be roughly A4 in either orientation.
  static bool _sidesPlausible(List<Vec2> p) {
    final s = [for (var i = 0; i < 4; i++) _dist(p[i], p[(i + 1) % 4])];
    double ratio(double a, double b) => math.min(a, b) / math.max(a, b);
    if (ratio(s[0], s[2]) < 0.5 || ratio(s[1], s[3]) < 0.5) return false;
    final aspect = ratio(s[0] + s[2], s[1] + s[3]); // expected ≈ 182/269 = 0.68
    return aspect > 0.4 && aspect < 0.95;
  }

  static double _quadArea(List<Vec2> p) {
    var a = 0.0;
    for (var i = 0; i < 4; i++) {
      a += p[i].cross(p[(i + 1) % 4]);
    }
    return a.abs() / 2;
  }

  static double _dist(Vec2 a, Vec2 b) => math.sqrt((a - b).lengthSquared);
}
