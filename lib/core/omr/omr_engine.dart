import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'fill_classifier.dart';
import 'homography.dart';
import 'image_ops.dart';
import 'marker_detector.dart';
import 'omr_exception.dart';
import 'scan_result.dart';
import 'sheet_layout.dart';

/// Input for [OmrEngine.processRequest]; plain data so it can cross isolates.
class ScanRequest {
  const ScanRequest(this.imageBytes, this.template);
  final Uint8List imageBytes;
  final SheetTemplate template;
}

/// Reads an OMR sheet photo. Pure Dart: safe to run in a background isolate.
class OmrEngine {
  const OmrEngine({this.maxWorkingSize = 1600, this.pixelsPerMm = 4, this.checkQuality = true});

  /// Long side the photo is downscaled to before processing.
  final int maxWorkingSize;

  /// Resolution of the flattened sheet image.
  final double pixelsPerMm;

  /// Reject blurred or glare-washed photos (FEATURES.md §3.2 quality check).
  final bool checkQuality;

  /// Share of bubbles whose printed outline may be invisible before the photo is rejected.
  static const double maxInvisibleOutlineShare = 0.2;

  /// Top-level function for `compute()` / `Isolate.run()`.
  static ScanResult processRequest(ScanRequest r) => const OmrEngine().process(r.imageBytes, r.template);

  ScanResult process(Uint8List imageBytes, SheetTemplate template) {
    return processImage(_decode(imageBytes), template);
  }

  ScanResult processImage(img.Image photo, SheetTemplate t) {
    final gray = GrayImage.fromImage(_downscale(photo));
    final mmToImage = const MarkerDetector().locateSheet(gray);

    // Flatten the sheet into a canonical image: canonical px → mm → photo px.
    final s = pixelsPerMm;
    final outW = (SheetLayout.pageWidth * s).round();
    final outH = (SheetLayout.pageHeight * s).round();
    final canonicalToImage = Homography.fromPoints(
      [for (final m in t.markerCenters) Vec2(m.x * s, m.y * s)],
      [for (final m in t.markerCenters) mmToImage.map(m.x, m.y)],
    );
    final sheet = warp(gray, canonicalToImage, outW, outH);

    final r = t.bubbleRadius * s;
    _Bubble measure(MmPoint b) => _measure(sheet, b.x * s, b.y * s, r);

    final q = [
      for (final row in t.questionBubbles) [for (final b in row) measure(b)],
    ];
    final id = [
      for (final col in t.idBubbles) [for (final b in col) measure(b)],
    ];
    final set = [for (final b in t.setBubbles) measure(b)];

    final classifier = FillClassifier.fit([
      for (final row in q) ...row.map((b) => b.fill),
      for (final row in id) ...row.map((b) => b.fill),
      ...set.map((b) => b.fill),
    ]);

    if (checkQuality) _checkQuality([...q.expand((e) => e), ...id.expand((e) => e), ...set], classifier.threshold);

    List<double> fills(List<_Bubble> row) => [for (final b in row) b.fill];
    return ScanResult(
      template: t,
      questions: [for (final row in q) classifier.classify(fills(row))],
      idDigits: [for (final row in id) classifier.classify(fills(row))],
      setCode: set.isEmpty ? null : classifier.classify(fills(set)),
      threshold: classifier.threshold,
      sheetImageJpg: Uint8List.fromList(img.encodeJpg(sheet.toImage(), quality: 80)),
      pixelsPerMm: s,
    );
  }

  /// Every printed bubble has a thin outline. When many outlines can't be
  /// seen, the photo is too blurred (or washed out by glare) to trust.
  void _checkQuality(List<_Bubble> bubbles, double threshold) {
    final invisible = bubbles.where((b) => b.outline < 0.05 && b.fill < threshold).toList();
    if (invisible.length <= bubbles.length * maxInvisibleOutlineShare) return;
    final washedOut = invisible.where((b) => b.paper >= 245).length;
    throw OmrException(washedOut > invisible.length / 2 ? OmrErrorCode.glare : OmrErrorCode.blurry);
  }

  img.Image _decode(Uint8List bytes) {
    img.Image? image;
    try {
      image = img.decodeImage(bytes);
    } catch (_) {
      image = null;
    }
    if (image == null) throw const OmrException(OmrErrorCode.unreadableImage);
    return img.bakeOrientation(image);
  }

  img.Image _downscale(img.Image image) {
    final longSide = math.max(image.width, image.height);
    if (longSide <= maxWorkingSize) return image;
    return image.width >= image.height
        ? img.copyResize(image, width: maxWorkingSize, interpolation: img.Interpolation.average)
        : img.copyResize(image, height: maxWorkingSize, interpolation: img.Interpolation.average);
  }

  /// Measures the bubble centred at (cx, cy) (canonical px, radius r):
  ///  * fill: how much darker the inside is than the paper just around it, so
  ///    a shadow over part of the sheet doesn't read as a mark;
  ///  * outline: how visible the printed circle is (for the quality check).
  _Bubble _measure(GrayImage sheet, double cx, double cy, double r) {
    final innerR = r * 0.6, ringIn = r * 1.15, ringOut = r * 1.45;
    final reach = ringOut.ceil();
    var innerSum = 0, innerN = 0;
    final ring = <int>[];
    final x0 = cx.round(), y0 = cy.round();
    for (var dy = -reach; dy <= reach; dy++) {
      final y = y0 + dy;
      if (y < 0 || y >= sheet.height) continue;
      for (var dx = -reach; dx <= reach; dx++) {
        final x = x0 + dx;
        if (x < 0 || x >= sheet.width) continue;
        final d = math.sqrt(math.pow(x + 0.5 - cx, 2) + math.pow(y + 0.5 - cy, 2));
        final v = sheet.data[y * sheet.width + x];
        if (d <= innerR) {
          innerSum += v;
          innerN++;
        } else if (d >= ringIn && d <= ringOut) {
          ring.add(v);
        }
      }
    }
    if (innerN == 0 || ring.isEmpty) return const _Bubble(0, 0, 0);
    ring.sort();
    final paper = ring[ring.length ~/ 2].toDouble();
    if (paper < 1) return const _Bubble(0, 0, 0);
    final fill = ((paper - innerSum / innerN) / paper).clamp(0.0, 1.0);

    // Outline: darkest point along short radial lines across the printed circle.
    var outlineSum = 0.0;
    const angles = 16;
    for (var a = 0; a < angles; a++) {
      final th = a * 2 * math.pi / angles;
      final c = math.cos(th), sn = math.sin(th);
      var darkest = 255.0;
      for (final f in const [0.85, 0.95, 1.05, 1.15]) {
        darkest = math.min(darkest, sheet.sample(cx + c * r * f, cy + sn * r * f));
      }
      outlineSum += darkest;
    }
    final outline = ((paper - outlineSum / angles) / paper).clamp(0.0, 1.0);
    return _Bubble(fill, outline, paper);
  }
}

class _Bubble {
  const _Bubble(this.fill, this.outline, this.paper);
  final double fill;
  final double outline;
  final double paper;
}
