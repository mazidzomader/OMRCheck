import 'dart:math' as math;
import 'dart:typed_data';

import 'homography.dart';
import 'image_ops.dart';
import 'omr_exception.dart';

/// Finds the outline of a sheet of paper that is lighter than what it lies on.
/// Returns its corners clockwise in image pixels, or null.
///
/// Used for sheets the app didn't print, which have no corner squares.
List<Vec2>? findPaper(GrayImage photo) {
  // Work small: the outline only has to be roughly right.
  final step = math.max(1, (math.max(photo.width, photo.height) / 320).round());
  final g = shrink(photo, step);
  final hist = List<int>.filled(256, 0);
  for (final v in g.data) {
    hist[v]++;
  }
  final split = _otsuLevel(hist);
  List<Vec2>? best;
  var bestScore = 0.0;
  // Shadows move the best level, so a few around it are tried.
  for (final level in [split, split + 15, split - 15, split + 30, split + 50]) {
    if (level <= 5 || level >= 250) continue;
    final mask = Uint8List(g.data.length);
    for (var i = 0; i < mask.length; i++) {
      if (g.data[i] > level) mask[i] = 1;
    }
    // Not just the largest: a wall, a book or a pile of paper can be larger.
    for (final hull in _largestRegions(mask, g.width, g.height, 3)) {
      if (hull.points.length < 4) continue;
      final quad = _largestQuad(hull.points);
      if (quad == null) continue;
      final area = quadArea(quad);
      if (area < g.data.length * 0.1) continue;
      // A real sheet fills its own outline and has four straight sides.
      final straight = area / math.max(1, polygonArea(hull.points));
      final solid = math.min(1.0, hull.area / area);
      final score = straight * solid;
      if (straight > 0.9 && solid > 0.6 && score > bestScore && _sidesMatch(quad)) {
        best = quad;
        bestScore = score;
      }
    }
  }
  if (best == null) return null;
  return [for (final p in best) Vec2((p.x + 0.5) * step, (p.y + 0.5) * step)];
}

/// The four outermost corners of everything printed on the page, for paper that
/// can't be told apart from the desk. Clockwise, in image pixels.
List<Vec2>? _findPrint(GrayImage photo) {
  final step = math.max(1, (math.max(photo.width, photo.height) / 560).round());
  final g = shrink(photo, step);
  final mask = adaptiveThreshold(g, window: math.max(9, g.width ~/ 24) | 1, t: 0.07);
  final corners = <Vec2>[];
  for (final b in connectedComponents(mask, g.width, g.height, minArea: 8)) {
    // Shadows and the edge of the desk reach the border; print doesn't.
    if (b.touchesBorder) continue;
    corners.addAll([
      Vec2(b.minX.toDouble(), b.minY.toDouble()),
      Vec2(b.maxX + 1.0, b.minY.toDouble()),
      Vec2(b.maxX + 1.0, b.maxY + 1.0),
      Vec2(b.minX.toDouble(), b.maxY + 1.0),
    ]);
  }
  if (corners.length < 40) return null;
  final hull = _hull(corners);
  final quad = hull.length < 4 ? null : _largestQuad(hull);
  if (quad == null || quadArea(quad) < g.data.length * 0.08) return null;
  return [for (final p in quad) Vec2(p.x * step, p.y * step)];
}

/// Averages [by] × [by] blocks.
GrayImage shrink(GrayImage g, int by) {
  if (by <= 1) return g;
  final out = GrayImage(g.width ~/ by, g.height ~/ by);
  for (var y = 0; y < out.height; y++) {
    for (var x = 0; x < out.width; x++) {
      var sum = 0;
      for (var dy = 0; dy < by; dy++) {
        final row = (y * by + dy) * g.width + x * by;
        for (var dx = 0; dx < by; dx++) {
          sum += g.data[row + dx];
        }
      }
      out.data[y * out.width + x] = sum ~/ (by * by);
    }
  }
  return out;
}

int _otsuLevel(List<int> hist) {
  var total = 0, sum = 0.0;
  for (var i = 0; i < 256; i++) {
    total += hist[i];
    sum += i * hist[i];
  }
  var w = 0, sumLow = 0.0, best = -1.0, level = 127;
  for (var i = 0; i < 256; i++) {
    w += hist[i];
    if (w == 0) continue;
    if (w == total) break;
    sumLow += i * hist[i];
    final d = sumLow / w - (sum - sumLow) / (total - w);
    final between = w * (total - w) * d * d;
    if (between > best) {
      best = between;
      level = i;
    }
  }
  return level;
}

List<({List<Vec2> points, int area})> _largestRegions(Uint8List mask, int w, int h, int count) {
  final label = Int32List(w * h);
  final stack = Int32List(w * h);
  final regions = <({int label, int area})>[];
  var next = 0;
  for (var s = 0; s < mask.length; s++) {
    if (mask[s] == 0 || label[s] != 0) continue;
    next++;
    var sp = 0, area = 0;
    stack[sp++] = s;
    label[s] = next;
    void visit(int n) {
      if (mask[n] == 1 && label[n] == 0) {
        label[n] = next;
        stack[sp++] = n;
      }
    }

    while (sp > 0) {
      final i = stack[--sp];
      area++;
      final x = i % w;
      if (x > 0) visit(i - 1);
      if (x < w - 1) visit(i + 1);
      if (i >= w) visit(i - w);
      if (i < w * (h - 1)) visit(i + w);
    }
    regions.add((label: next, area: area));
  }
  regions.sort((a, b) => b.area.compareTo(a.area));
  return [for (final r in regions.take(count)) (points: _hull(_rowEnds(label, r.label, w, h)), area: r.area)];
}

List<Vec2> _rowEnds(Int32List label, int wanted, int w, int h) {
  // Only the ends of each row can lie on the hull.
  final ends = <Vec2>[];
  for (var y = 0; y < h; y++) {
    var first = -1, last = -1;
    for (var x = 0; x < w; x++) {
      if (label[y * w + x] == wanted) {
        if (first < 0) first = x;
        last = x;
      }
    }
    if (first >= 0) {
      ends.add(Vec2(first.toDouble(), y.toDouble()));
      if (last > first) ends.add(Vec2(last.toDouble(), y.toDouble()));
    }
  }
  return ends;
}

List<Vec2> _hull(List<Vec2> pts) {
  if (pts.length < 3) return pts;
  final p = [...pts]..sort((a, b) => a.x != b.x ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
  List<Vec2> half(Iterable<Vec2> from) {
    final out = <Vec2>[];
    for (final q in from) {
      while (out.length >= 2 && (out.last - out[out.length - 2]).cross(q - out.last) <= 0) {
        out.removeLast();
      }
      out.add(q);
    }
    return out..removeLast();
  }

  return [...half(p), ...half(p.reversed)];
}

/// The four hull points that enclose the most, clockwise on screen.
List<Vec2>? _largestQuad(List<Vec2> hull) {
  var pts = hull;
  // Drop the points that matter least until few enough are left to try all.
  while (pts.length > 24) {
    var least = 0;
    var leastArea = double.infinity;
    for (var i = 0; i < pts.length; i++) {
      final a = pts[(i - 1 + pts.length) % pts.length], b = pts[i], c = pts[(i + 1) % pts.length];
      final area = (b - a).cross(c - b).abs();
      if (area < leastArea) {
        leastArea = area;
        least = i;
      }
    }
    pts = [...pts]..removeAt(least);
  }
  List<Vec2>? best;
  var bestArea = 0.0;
  final n = pts.length;
  for (var a = 0; a < n - 3; a++) {
    for (var b = a + 1; b < n - 2; b++) {
      for (var c = b + 1; c < n - 1; c++) {
        for (var d = c + 1; d < n; d++) {
          final q = [pts[a], pts[b], pts[c], pts[d]];
          final area = quadArea(q);
          if (area > bestArea) {
            bestArea = area;
            best = q;
          }
        }
      }
    }
  }
  return best;
}

bool _sidesMatch(List<Vec2> q) {
  double side(int i) => math.sqrt((q[i] - q[(i + 1) % 4]).lengthSquared);
  double ratio(double a, double b) => math.min(a, b) / math.max(a, b);
  final aspect = ratio(side(0) + side(2), side(1) + side(3));
  return ratio(side(0), side(2)) > 0.55 && ratio(side(1), side(3)) > 0.55 && aspect > 0.4;
}

double polygonArea(List<Vec2> p) {
  var a = 0.0;
  for (var i = 0; i < p.length; i++) {
    a += p[i].cross(p[(i + 1) % p.length]);
  }
  return a.abs() / 2;
}

double quadArea(List<Vec2> q) => polygonArea(q);

/// Lays a photo of a filled-in sheet exactly over a picture of the blank one,
/// by matching what is printed. Works for any sheet, with or without marks.
class PageAligner {
  /// [reference] is the blank sheet, flat and upright, at [pixelsPerMm].
  PageAligner(this.reference, this.pixelsPerMm);

  final GrayImage reference;
  final double pixelsPerMm;

  double get _pageW => reference.width / pixelsPerMm;
  double get _pageH => reference.height / pixelsPerMm;

  /// Below this the printing doesn't match: another sheet, or no sheet.
  static const double _minPageMatch = 0.25;

  /// Below this the printing is there but too soft to place bubbles by.
  static const double _minDetailMatch = 0.45;

  /// Returns the transform from sheet millimetres to pixels of [photo].
  Homography locate(GrayImage photo) {
    final coarseRef = _detail(_resampleReference(0.5), 9);

    // The page is either lying on a desk or fills the picture (a scan or PDF).
    final w = photo.width.toDouble(), h = photo.height.toDouble();
    final printed = _findPrint(reference), print = printed == null ? null : _findPrint(photo);
    final outlines = <({List<Vec2> page, List<Vec2> photo})>[
      if (findPaper(photo) case final paper?) (page: _pageCorners, photo: paper),
      (page: _pageCorners, photo: [const Vec2(0, 0), Vec2(w, 0), Vec2(w, h), Vec2(0, h)]),
      if (print != null) (page: [for (final p in printed!) Vec2(p.x / pixelsPerMm, p.y / pixelsPerMm)], photo: print),
    ];
    final starts = <({Homography h, double match})>[];
    for (final o in outlines) {
      for (var turn = 0; turn < 4; turn++) {
        final corners = [for (var i = 0; i < 4; i++) o.photo[(i + turn) % 4]];
        final Homography toPhoto;
        try {
          toPhoto = Homography.fromPoints(o.page, corners);
        } on ArgumentError {
          continue;
        }
        final view = _detail(_view(photo, toPhoto, 0.5), 9);
        final (dx, dy, match) = _bestShift(coarseRef, view, 6);
        starts.add((h: _shifted(toPhoto, dx / 0.5, dy / 0.5), match: match));
      }
    }
    starts.sort((a, b) => b.match.compareTo(a.match));
    if (starts.isEmpty || starts.first.match < _minPageMatch) throw const OmrException(OmrErrorCode.pageNotFound);

    // Closer and closer: big patches first, because rows of bubbles look alike
    // and a small patch could settle on the wrong row.
    ({Homography h, double match})? best;
    for (final s in starts.take(2)) {
      if (s.match < starts.first.match * 0.6) continue;
      try {
        var r = _refine(photo, s.h, scale: 1, patchMm: 56, reachMm: 7);
        r = _refine(photo, r.h, scale: 1, patchMm: 40, reachMm: 4);
        r = _refine(photo, r.h, scale: 2, patchMm: 26, reachMm: 2);
        r = _refine(photo, r.h, scale: 3, patchMm: 18, reachMm: 1);
        if (best == null || r.match > best.match) best = r;
      } on OmrException {
        continue;
      }
    }
    if (best == null) throw const OmrException(OmrErrorCode.pageNotFound);
    if (best.match < _minDetailMatch) throw const OmrException(OmrErrorCode.blurry);
    return best.h;
  }

  List<Vec2> get _pageCorners => [const Vec2(0, 0), Vec2(_pageW, 0), Vec2(_pageW, _pageH), Vec2(0, _pageH)];

  static Homography _shifted(Homography h, double dx, double dy) {
    const p = [Vec2(0, 0), Vec2(200, 0), Vec2(200, 200), Vec2(0, 200)];
    return Homography.fromPoints(p, [for (final q in p) h.map(q.x + dx, q.y + dy)]);
  }

  GrayImage _resampleReference(double scale) => _view(reference, _referenceMap, scale);

  Homography get _referenceMap => Homography.fromPoints(_pageCorners, [
    const Vec2(0, 0),
    Vec2(reference.width.toDouble(), 0),
    Vec2(reference.width.toDouble(), reference.height.toDouble()),
    Vec2(0, reference.height.toDouble()),
  ]);

  /// The page as [toPhoto] places it, at [scale] px/mm. Each pixel averages the
  /// area it covers, so thin lines don't come and go with the scale.
  GrayImage _view(GrayImage photo, Homography toPhoto, double scale) {
    final w = (_pageW * scale).round(), h = (_pageH * scale).round();
    final out = GrayImage(w, h);
    final a = toPhoto.map(_pageW / 2, _pageH / 2), b = toPhoto.map(_pageW / 2 + 1 / scale, _pageH / 2);
    final n = math.sqrt((b - a).lengthSquared).ceil().clamp(1, 6);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var sum = 0.0;
        for (var j = 0; j < n; j++) {
          for (var i = 0; i < n; i++) {
            final p = toPhoto.map((x + (i + 0.5) / n) / scale, (y + (j + 0.5) / n) / scale);
            sum += photo.sample(p.x - 0.5, p.y - 0.5);
          }
        }
        out.data[y * w + x] = (sum / (n * n)).round();
      }
    }
    return out;
  }

  /// What is printed, without light and shade: each pixel against its surroundings.
  static _Plane _detail(GrayImage g, int half) {
    final w = g.width, h = g.height, iw = w + 1;
    final integral = Float64List(iw * (h + 1));
    for (var y = 0; y < h; y++) {
      var row = 0.0;
      for (var x = 0; x < w; x++) {
        row += g.data[y * w + x];
        integral[(y + 1) * iw + x + 1] = integral[y * iw + x + 1] + row;
      }
    }
    final out = Float32List(w * h);
    for (var y = 0; y < h; y++) {
      final y0 = math.max(0, y - half), y1 = math.min(h, y + half + 1);
      for (var x = 0; x < w; x++) {
        final x0 = math.max(0, x - half), x1 = math.min(w, x + half + 1);
        final mean =
            (integral[y1 * iw + x1] - integral[y0 * iw + x1] - integral[y1 * iw + x0] + integral[y0 * iw + x0]) /
            ((x1 - x0) * (y1 - y0));
        // Pen marks are far darker than print; capped so they don't dominate.
        out[y * w + x] = ((g.data[y * w + x] - mean) / math.max(20, mean)).clamp(-0.35, 0.35);
      }
    }
    return _Plane(out, w, h);
  }

  /// Best match of the whole page when shifted by up to [reach] pixels.
  static (double, double, double) _bestShift(_Plane ref, _Plane view, int reach) {
    var best = -1.0, bx = 0, by = 0;
    for (var dy = -reach; dy <= reach; dy++) {
      for (var dx = -reach; dx <= reach; dx++) {
        final c = _correlation(ref, view, reach, reach, ref.w - 2 * reach, ref.h - 2 * reach, dx, dy);
        if (c > best) {
          best = c;
          bx = dx;
          by = dy;
        }
      }
    }
    return (bx.toDouble(), by.toDouble(), best);
  }

  static double _correlation(_Plane ref, _Plane view, int x0, int y0, int w, int h, int dx, int dy, {int step = 1}) {
    var sa = 0.0, sb = 0.0, saa = 0.0, sbb = 0.0, sab = 0.0;
    var n = 0;
    for (var y = y0; y < y0 + h; y += step) {
      final ra = y * ref.w, rb = (y + dy) * view.w + dx;
      for (var x = x0; x < x0 + w; x += step) {
        final a = ref.v[ra + x], b = view.v[rb + x];
        sa += a;
        sb += b;
        saa += a * a;
        sbb += b * b;
        sab += a * b;
        n++;
      }
    }
    final va = saa - sa * sa / n, vb = sbb - sb * sb / n;
    return va < 1e-6 || vb < 1e-6 ? 0 : (sab - sa * sb / n) / math.sqrt(va * vb);
  }

  /// Matches patches across the page and fits the transform to all of them.
  ({Homography h, double match}) _refine(
    GrayImage photo,
    Homography from, {
    required double scale,
    required double patchMm,
    required double reachMm,
  }) {
    final half = (9 * scale).round();
    final ref = _detail(_resampleReference(scale), half);
    final view = _detail(_view(photo, from, scale), half);
    final reach = (reachMm * scale).round();
    final size = (patchMm * scale).round();
    final step = scale >= 2 ? 2 : 1;

    final cols = math.max(3, (_pageW / patchMm).round()), rows = math.max(4, (_pageH / patchMm).round());
    final found = <({Vec2 mm, Vec2 px, double match})>[];
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final x0 = reach + ((ref.w - 2 * reach - size) * c / (cols - 1)).round();
        final y0 = reach + ((ref.h - 2 * reach - size) * r / (rows - 1)).round();
        if (_contrast(ref, x0, y0, size) < 0.02) continue;
        double at(int dx, int dy) => _correlation(ref, view, x0, y0, size, size, dx, dy, step: step);
        var best = -1.0, bx = 0, by = 0;
        for (var dy = -reach; dy <= reach; dy++) {
          for (var dx = -reach; dx <= reach; dx++) {
            final m = at(dx, dy);
            if (m > best) {
              best = m;
              bx = dx;
              by = dy;
            }
          }
        }
        if (best < 0.3 || bx.abs() == reach || by.abs() == reach) continue;
        final sx = _peak(at(bx - 1, by), best, at(bx + 1, by)), sy = _peak(at(bx, by - 1), best, at(bx, by + 1));
        final cx = x0 + size / 2, cy = y0 + size / 2;
        found.add((
          mm: Vec2(cx / scale, cy / scale),
          px: from.map((cx + bx + sx) / scale, (cy + by + sy) / scale),
          match: best,
        ));
      }
    }
    if (found.length < 5) throw const OmrException(OmrErrorCode.pageNotFound);
    final h = _fit(found, from);
    final matches = [for (final f in found) f.match]..sort();
    return (h: h, match: matches[matches.length ~/ 2]);
  }

  static double _contrast(_Plane p, int x0, int y0, int size) {
    var s = 0.0, ss = 0.0, n = 0;
    for (var y = y0; y < y0 + size; y += 2) {
      for (var x = x0; x < x0 + size; x += 2) {
        final v = p.v[y * p.w + x];
        s += v;
        ss += v * v;
        n++;
      }
    }
    return math.sqrt(math.max(0, ss / n - (s / n) * (s / n)));
  }

  static double _peak(double a, double b, double c) {
    final d = a - 2 * b + c;
    return d >= -1e-9 ? 0 : (0.5 * (a - c) / d).clamp(-0.5, 0.5);
  }

  /// Least-squares fit that leaves out the patches that disagree with the rest.
  static Homography _fit(List<({Vec2 mm, Vec2 px, double match})> found, Homography fallback) {
    var use = found;
    var h = fallback;
    for (var round = 0; round < 4; round++) {
      h = Homography.leastSquares([for (final f in use) f.mm], [for (final f in use) f.px], [
        for (final f in use) f.match * f.match,
      ]);
      double error(({Vec2 mm, Vec2 px, double match}) f) => math.sqrt((h.mapPoint(f.mm) - f.px).lengthSquared);
      final errors = [for (final f in found) error(f)]..sort();
      final limit = math.max(1.0, errors[errors.length ~/ 2] * 2.5);
      final kept = [
        for (final f in found)
          if (error(f) <= limit) f,
      ];
      if (kept.length < 5 || kept.length == use.length) break;
      use = kept;
    }
    return h;
  }
}

class _Plane {
  _Plane(this.v, this.w, this.h);
  final Float32List v;
  final int w;
  final int h;
}
