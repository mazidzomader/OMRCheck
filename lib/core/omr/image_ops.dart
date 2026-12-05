import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'homography.dart';

/// 8-bit single-channel image (0 = black, 255 = white).
class GrayImage {
  GrayImage(this.width, this.height, [Uint8List? data]) : data = data ?? Uint8List(width * height);

  final int width;
  final int height;
  final Uint8List data;

  /// Converts any decoded image to luma.
  factory GrayImage.fromImage(img.Image image) {
    final g = GrayImage(image.width, image.height);
    final out = g.data;
    final w = image.width;
    for (final p in image) {
      final l = 0.299 * p.rNormalized + 0.587 * p.gNormalized + 0.114 * p.bNormalized;
      out[p.y * w + p.x] = (l * 255).round().clamp(0, 255);
    }
    return g;
  }

  int at(int x, int y) => data[y * width + x];

  /// Bilinear sample; points outside the image return white.
  double sample(double x, double y) {
    if (x < 0 || y < 0 || x > width - 1 || y > height - 1) return 255;
    final x0 = x.floor(), y0 = y.floor();
    final x1 = math.min(x0 + 1, width - 1), y1 = math.min(y0 + 1, height - 1);
    final fx = x - x0, fy = y - y0;
    final a = data[y0 * width + x0], b = data[y0 * width + x1];
    final c = data[y1 * width + x0], d = data[y1 * width + x1];
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy;
  }

  /// RGB copy for encoding. (A 1-channel image is written by the JPEG encoder
  /// as red-only, which showed up as a red sheet in the review screen.)
  img.Image toImage() {
    final out = img.Image(width: width, height: height);
    for (final p in out) {
      final v = data[p.y * width + p.x];
      p.setRgb(v, v, v);
    }
    return out;
  }
}

/// Bradley–Roth adaptive threshold. A pixel is dark when it is [t] (fraction)
/// darker than the mean of the [window] × [window] square around it.
/// Returns a mask with 1 = dark.
Uint8List adaptiveThreshold(GrayImage g, {required int window, double t = 0.15}) {
  final w = g.width, h = g.height;
  final iw = w + 1;
  // Integral image; max sum 1600*1600*255 < 2^32.
  final integral = Uint32List(iw * (h + 1));
  for (var y = 0; y < h; y++) {
    var rowSum = 0;
    for (var x = 0; x < w; x++) {
      rowSum += g.data[y * w + x];
      integral[(y + 1) * iw + x + 1] = integral[y * iw + x + 1] + rowSum;
    }
  }
  final half = window ~/ 2;
  final mask = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    final y0 = math.max(0, y - half), y1 = math.min(h - 1, y + half);
    for (var x = 0; x < w; x++) {
      final x0 = math.max(0, x - half), x1 = math.min(w - 1, x + half);
      final count = (x1 - x0 + 1) * (y1 - y0 + 1);
      final sum =
          integral[(y1 + 1) * iw + x1 + 1] -
          integral[y0 * iw + x1 + 1] -
          integral[(y1 + 1) * iw + x0] +
          integral[y0 * iw + x0];
      if (g.data[y * w + x] * count < sum * (1 - t)) mask[y * w + x] = 1;
    }
  }
  return mask;
}

/// A connected blob of dark pixels.
class Blob {
  Blob({
    required this.area,
    required this.minX,
    required this.minY,
    required this.maxX,
    required this.maxY,
    required this.cx,
    required this.cy,
    required this.touchesBorder,
  });

  final int area;
  final int minX, minY, maxX, maxY;
  final double cx, cy;
  final bool touchesBorder;

  int get boxWidth => maxX - minX + 1;
  int get boxHeight => maxY - minY + 1;
  double get fillRatio => area / (boxWidth * boxHeight);
  double get aspect => boxWidth / boxHeight;
  Vec2 get center => Vec2(cx, cy);
}

/// 4-connected component labelling of [mask] (1 = foreground).
/// Blobs smaller than [minArea] are dropped.
List<Blob> connectedComponents(Uint8List mask, int width, int height, {int minArea = 20}) {
  final visited = Uint8List(width * height);
  final stack = Int32List(width * height);
  final blobs = <Blob>[];
  for (var start = 0; start < mask.length; start++) {
    if (mask[start] == 0 || visited[start] == 1) continue;
    var sp = 0;
    stack[sp++] = start;
    visited[start] = 1;
    var area = 0, sumX = 0, sumY = 0;
    var minX = width, minY = height, maxX = -1, maxY = -1;
    var border = false;
    while (sp > 0) {
      final i = stack[--sp];
      final x = i % width, y = i ~/ width;
      area++;
      sumX += x;
      sumY += y;
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
      if (x == 0 || y == 0 || x == width - 1 || y == height - 1) border = true;
      if (x > 0) {
        final n = i - 1;
        if (mask[n] == 1 && visited[n] == 0) {
          visited[n] = 1;
          stack[sp++] = n;
        }
      }
      if (x < width - 1) {
        final n = i + 1;
        if (mask[n] == 1 && visited[n] == 0) {
          visited[n] = 1;
          stack[sp++] = n;
        }
      }
      if (y > 0) {
        final n = i - width;
        if (mask[n] == 1 && visited[n] == 0) {
          visited[n] = 1;
          stack[sp++] = n;
        }
      }
      if (y < height - 1) {
        final n = i + width;
        if (mask[n] == 1 && visited[n] == 0) {
          visited[n] = 1;
          stack[sp++] = n;
        }
      }
    }
    if (area >= minArea) {
      blobs.add(
        Blob(
          area: area,
          minX: minX,
          minY: minY,
          maxX: maxX,
          maxY: maxY,
          cx: sumX / area,
          cy: sumY / area,
          touchesBorder: border,
        ),
      );
    }
  }
  return blobs;
}

/// Renders a [outWidth] × [outHeight] image where output pixel (u, v)
/// is sampled from [src] at `toSource(u, v)`.
GrayImage warp(GrayImage src, Homography toSource, int outWidth, int outHeight) {
  final out = GrayImage(outWidth, outHeight);
  for (var v = 0; v < outHeight; v++) {
    for (var u = 0; u < outWidth; u++) {
      final p = toSource.map(u + 0.5, v + 0.5);
      out.data[v * outWidth + u] = src.sample(p.x, p.y).round();
    }
  }
  return out;
}

/// Otsu threshold for values in [0, 1]. Returns (threshold, meanLow, meanHigh).
({double threshold, double meanLow, double meanHigh}) otsu(List<double> values, {int bins = 100}) {
  final hist = List<int>.filled(bins, 0);
  for (final v in values) {
    hist[(v.clamp(0.0, 1.0) * (bins - 1)).round()]++;
  }
  final total = values.length;
  var sumAll = 0.0;
  for (var i = 0; i < bins; i++) {
    sumAll += i * hist[i];
  }
  var sumB = 0.0, wB = 0, best = -1.0, bestIdx = bins ~/ 2;
  for (var i = 0; i < bins; i++) {
    wB += hist[i];
    if (wB == 0) continue;
    final wF = total - wB;
    if (wF == 0) break;
    sumB += i * hist[i];
    final mB = sumB / wB, mF = (sumAll - sumB) / wF;
    final between = wB * wF * (mB - mF) * (mB - mF);
    if (between > best) {
      best = between;
      bestIdx = i;
    }
  }
  // Class means at the chosen split.
  var lowSum = 0.0, lowN = 0, highSum = 0.0, highN = 0;
  for (final v in values) {
    final idx = (v.clamp(0.0, 1.0) * (bins - 1)).round();
    if (idx <= bestIdx) {
      lowSum += v;
      lowN++;
    } else {
      highSum += v;
      highN++;
    }
  }
  return (
    threshold: (bestIdx + 0.5) / (bins - 1),
    meanLow: lowN == 0 ? 0 : lowSum / lowN,
    meanHigh: highN == 0 ? 0 : highSum / highN,
  );
}
