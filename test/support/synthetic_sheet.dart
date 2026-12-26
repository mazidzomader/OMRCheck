import 'dart:math' as math;

import 'package:image/image.dart' as img;
import 'package:omr_check/core/omr/homography.dart';
import 'package:omr_check/core/omr/image_ops.dart';
import 'package:omr_check/core/omr/sheet_layout.dart';

/// How a student marked one bubble.
enum MarkStyle { full, light, erased, tick }

/// Renders a sheet exactly as the PDF would print it, with chosen bubbles
/// filled, at [pxPerMm] resolution.
GrayImage renderSheet(
  SheetLayout layout, {
  required Map<(int, int), MarkStyle> questionMarks,
  Map<(int, int), MarkStyle> idMarks = const {},
  int? setMark,
  double pxPerMm = 6,
  int seed = 1,
}) {
  final rnd = math.Random(seed);
  final w = (SheetLayout.pageWidth * pxPerMm).round();
  final h = (SheetLayout.pageHeight * pxPerMm).round();
  final g = GrayImage(w, h)..data.fillRange(0, w * h, 250);

  void rect(double x0, double y0, double x1, double y1, int v) {
    for (var y = (y0 * pxPerMm).round(); y < (y1 * pxPerMm).round(); y++) {
      for (var x = (x0 * pxPerMm).round(); x < (x1 * pxPerMm).round(); x++) {
        if (x >= 0 && y >= 0 && x < w && y < h) g.data[y * w + x] = v;
      }
    }
  }

  void disk(MmPoint c, double rMin, double rMax, int v, {double jitter = 0}) {
    final jx = (rnd.nextDouble() - 0.5) * jitter, jy = (rnd.nextDouble() - 0.5) * jitter;
    final cx = (c.x + jx) * pxPerMm, cy = (c.y + jy) * pxPerMm;
    final reach = (rMax * pxPerMm).ceil() + 1;
    for (var y = cy.round() - reach; y <= cy.round() + reach; y++) {
      for (var x = cx.round() - reach; x <= cx.round() + reach; x++) {
        if (x < 0 || y < 0 || x >= w || y >= h) continue;
        final d = math.sqrt(math.pow(x + 0.5 - cx, 2) + math.pow(y + 0.5 - cy, 2)) / pxPerMm;
        if (d >= rMin && d <= rMax) g.data[y * w + x] = math.min(g.data[y * w + x], v);
      }
    }
  }

  // Markers + orientation mark.
  for (final m in SheetLayout.markerCenters) {
    const s = SheetLayout.markerSize / 2;
    rect(m.x - s, m.y - s, m.x + s, m.y + s, 15);
  }
  const o = SheetLayout.orientationCenter;
  const os = SheetLayout.orientationSize / 2;
  rect(o.x - os, o.y - os, o.x + os, o.y + os, 15);

  // Header "text": small random strokes in the header band.
  for (var i = 0; i < 120; i++) {
    final x = 45 + rnd.nextDouble() * 140, y = 22 + rnd.nextDouble() * 22;
    rect(x, y, x + 0.4 + rnd.nextDouble() * 2, y + 0.4 + rnd.nextDouble() * 2.5, 40);
  }

  // Bubble outlines.
  for (final b in layout.allBubbles) {
    disk(b, SheetLayout.bubbleRadius - 0.12, SheetLayout.bubbleRadius + 0.12, 90);
  }
  // Question numbers.
  for (final a in layout.questionLabelAnchors) {
    rect(a.x - 3, a.y - 1.2, a.x - 0.5, a.y + 1.2, 60);
  }

  void mark(MmPoint b, MarkStyle style) {
    switch (style) {
      case MarkStyle.full:
        disk(b, 0, SheetLayout.bubbleRadius * (0.85 + rnd.nextDouble() * 0.2), 35 + rnd.nextInt(30), jitter: 0.5);
      case MarkStyle.light:
        disk(b, 0, SheetLayout.bubbleRadius * 0.9, 120, jitter: 0.4);
      case MarkStyle.erased:
        disk(b, 0, SheetLayout.bubbleRadius * 0.9, 205, jitter: 0.4);
      case MarkStyle.tick:
        // A thin pen tick: dots along two short lines.
        for (var i = 0; i <= 30; i++) {
          final t = i / 30;
          disk(MmPoint(b.x - 1.4 + 1.1 * t, b.y + 1.3 * t), 0, 0.22, 40);
          disk(MmPoint(b.x - 0.3 + 2.2 * t, b.y + 1.3 - 3.0 * t), 0, 0.22, 40);
        }
    }
  }

  questionMarks.forEach((k, style) => mark(layout.questionBubbles[k.$1][k.$2], style));
  idMarks.forEach((k, style) => mark(layout.idBubbles[k.$1][k.$2], style));
  if (setMark != null) mark(layout.setBubbles[setMark], MarkStyle.full);
  return g;
}

/// Simulates a phone photo of [sheet]: the page corners land on [corners]
/// (TL, TR, BR, BL of the page) inside a [width] × [height] photo, on a darker
/// table, with a lighting gradient and noise.
img.Image photograph(
  GrayImage sheet, {
  required List<Vec2> corners,
  int width = 1200,
  int height = 1600,
  double lightingGradient = 0.25,
  double noise = 6,
  int seed = 2,
}) {
  final rnd = math.Random(seed);
  final photoToSheet = Homography.fromPoints(corners, [
    const Vec2(0, 0),
    Vec2(sheet.width.toDouble(), 0),
    Vec2(sheet.width.toDouble(), sheet.height.toDouble()),
    Vec2(0, sheet.height.toDouble()),
  ]);
  final out = img.Image(width: width, height: height);
  for (final p in out) {
    final s = photoToSheet.map(p.x + 0.5, p.y + 0.5);
    double v;
    if (s.x < 0 || s.y < 0 || s.x > sheet.width - 1 || s.y > sheet.height - 1) {
      v = 95; // table
    } else {
      v = sheet.sample(s.x, s.y);
    }
    // Light falls off from the top-left to the bottom-right.
    final light = 1 - lightingGradient * ((p.x / width + p.y / height) / 2);
    v = v * light + (rnd.nextDouble() - 0.5) * 2 * noise;
    final c = v.round().clamp(0, 255);
    // Slightly warm paper tint, like indoor light.
    p
      ..r = (c * 1.0).round().clamp(0, 255)
      ..g = (c * 0.97).round().clamp(0, 255)
      ..b = (c * 0.9).round().clamp(0, 255);
  }
  return out;
}

/// Page corner positions for a sheet held upright, with mild perspective.
List<Vec2> uprightCorners({double tilt = 0}) => [
  Vec2(170 + tilt * 60, 140),
  Vec2(1030 - tilt * 60, 150),
  Vec2(1080, 1440),
  Vec2(120, 1430),
];

/// Rotates the corner assignment: k quarter-turns clockwise of the sheet in the photo.
List<Vec2> rotateCorners(List<Vec2> corners, int quarterTurns) => [
  for (var i = 0; i < 4; i++) corners[(i + quarterTurns) % 4],
];
