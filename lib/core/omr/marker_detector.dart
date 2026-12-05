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

  /// Returns the 4 marker centres sorted clockwise (image coordinates).
  List<Vec2> findMarkerQuad(GrayImage g) {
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
    List<Vec2>? best;
    var bestArea = 0.0;
    final n = candidates.length;
    for (var a = 0; a < n - 3; a++) {
      for (var b = a + 1; b < n - 2; b++) {
        for (var c = b + 1; c < n - 1; c++) {
          for (var d = c + 1; d < n; d++) {
            final group = [candidates[a], candidates[b], candidates[c], candidates[d]];
            // Candidates are sorted by area, so [a] is the largest and [d] the smallest.
            if (group[3].area / group[0].area < 0.4) continue;
            final pts = sortClockwise([for (final blob in group) blob.center]);
            if (!_isConvex(pts)) continue;
            if (!_sidesPlausible(pts)) continue;
            final area = _quadArea(pts);
            if (area < imageArea * 0.12) continue;
            if (area > bestArea) {
              bestArea = area;
              best = pts;
            }
          }
        }
      }
    }
    if (best == null) {
      throw const OmrException(OmrErrorCode.markersNotFound);
    }
    return best;
  }

  /// Picks which detected corner is the sheet's top-left by checking the
  /// orientation mark, and returns the mm → image homography.
  Homography resolveOrientation(GrayImage g, List<Vec2> clockwise) {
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
    if (options.isEmpty) throw const OmrException(OmrErrorCode.markersNotFound);
    final pool = options.where((o) => o.aspectOk).toList();
    final ranked = (pool.isEmpty ? options : pool)..sort((a, b) => b.darkness.compareTo(a.darkness));
    return ranked.first.h;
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
