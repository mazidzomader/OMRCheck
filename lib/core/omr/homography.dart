import 'dart:math' as math;

/// A 2D point in double precision (pixels or millimetres depending on use).
class Vec2 {
  const Vec2(this.x, this.y);
  final double x;
  final double y;

  Vec2 operator -(Vec2 o) => Vec2(x - o.x, y - o.y);
  Vec2 operator +(Vec2 o) => Vec2(x + o.x, y + o.y);
  double cross(Vec2 o) => x * o.y - y * o.x;
  double get lengthSquared => x * x + y * y;

  @override
  String toString() => 'Vec2(${x.toStringAsFixed(1)}, ${y.toStringAsFixed(1)})';
}

/// Projective transform mapping 4 source points onto 4 destination points.
///
/// u = (h0 x + h1 y + h2) / (h6 x + h7 y + 1)
/// v = (h3 x + h4 y + h5) / (h6 x + h7 y + 1)
class Homography {
  Homography._(this._h);

  final List<double> _h;

  /// Solves the homography from exactly four point correspondences.
  /// Throws [ArgumentError] if the points are degenerate (e.g. collinear).
  factory Homography.fromPoints(List<Vec2> src, List<Vec2> dst) {
    if (src.length != 4 || dst.length != 4) {
      throw ArgumentError('Homography needs exactly 4 point pairs');
    }
    // Build the 8x9 augmented matrix.
    final a = List.generate(8, (_) => List<double>.filled(9, 0));
    for (var i = 0; i < 4; i++) {
      final x = src[i].x, y = src[i].y, u = dst[i].x, v = dst[i].y;
      a[2 * i]
        ..[0] = x
        ..[1] = y
        ..[2] = 1
        ..[6] = -x * u
        ..[7] = -y * u
        ..[8] = u;
      a[2 * i + 1]
        ..[3] = x
        ..[4] = y
        ..[5] = 1
        ..[6] = -x * v
        ..[7] = -y * v
        ..[8] = v;
    }
    return Homography._(_solve(a));
  }

  /// The transform that fits any number of point pairs best, each counting as
  /// much as its weight. Needs at least four pairs that aren't in a line.
  factory Homography.leastSquares(List<Vec2> src, List<Vec2> dst, List<double> weights) {
    // Centred and scaled first, or the sums below lose all precision.
    (Vec2, double) frame(List<Vec2> p) {
      var c = const Vec2(0, 0);
      for (final v in p) {
        c = c + v;
      }
      c = Vec2(c.x / p.length, c.y / p.length);
      var d = 0.0;
      for (final v in p) {
        d += math.sqrt((v - c).lengthSquared);
      }
      return (c, math.max(1e-9, d / p.length));
    }

    final (sc, ss) = frame(src);
    final (dc, ds) = frame(dst);
    final m = List.generate(8, (_) => List<double>.filled(9, 0));
    for (var i = 0; i < src.length; i++) {
      final x = (src[i].x - sc.x) / ss, y = (src[i].y - sc.y) / ss;
      final u = (dst[i].x - dc.x) / ds, v = (dst[i].y - dc.y) / ds;
      for (final row in [
        [x, y, 1.0, 0.0, 0.0, 0.0, -x * u, -y * u, u],
        [0.0, 0.0, 0.0, x, y, 1.0, -x * v, -y * v, v],
      ]) {
        for (var r = 0; r < 8; r++) {
          for (var c = 0; c < 9; c++) {
            m[r][c] += weights[i] * row[r] * row[c];
          }
        }
      }
    }
    final h = Homography._(_solve(m));
    const unit = [Vec2(-1, -1), Vec2(1, -1), Vec2(1, 1), Vec2(-1, 1)];
    return Homography.fromPoints(
      [for (final p in unit) Vec2(p.x * ss + sc.x, p.y * ss + sc.y)],
      [for (final p in unit.map(h.mapPoint)) Vec2(p.x * ds + dc.x, p.y * ds + dc.y)],
    );
  }

  Vec2 map(double x, double y) {
    final h = _h;
    final w = h[6] * x + h[7] * y + 1;
    return Vec2((h[0] * x + h[1] * y + h[2]) / w, (h[3] * x + h[4] * y + h[5]) / w);
  }

  Vec2 mapPoint(Vec2 p) => map(p.x, p.y);

  /// Gaussian elimination with partial pivoting on an n x (n+1) matrix.
  static List<double> _solve(List<List<double>> a) {
    const n = 8;
    for (var col = 0; col < n; col++) {
      var pivot = col;
      for (var r = col + 1; r < n; r++) {
        if (a[r][col].abs() > a[pivot][col].abs()) pivot = r;
      }
      if (a[pivot][col].abs() < 1e-12) {
        throw ArgumentError('Degenerate point configuration');
      }
      if (pivot != col) {
        final t = a[pivot];
        a[pivot] = a[col];
        a[col] = t;
      }
      final p = a[col][col];
      for (var c = col; c <= n; c++) {
        a[col][c] /= p;
      }
      for (var r = 0; r < n; r++) {
        if (r == col) continue;
        final f = a[r][col];
        if (f == 0) continue;
        for (var c = col; c <= n; c++) {
          a[r][c] -= f * a[col][c];
        }
      }
    }
    return [for (var r = 0; r < n; r++) a[r][n]];
  }
}
