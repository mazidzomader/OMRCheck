import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'fill_classifier.dart';
import 'homography.dart';
import 'image_ops.dart';
import 'marker_detector.dart';
import 'omr_exception.dart';
import 'scan_result.dart';
import 'sheet_config.dart';
import 'sheet_layout.dart';

/// Input for [OmrEngine.processRequest]; plain data so it can cross isolates.
class ScanRequest {
  const ScanRequest(this.imageBytes, this.config);
  final Uint8List imageBytes;
  final SheetConfig config;
}

/// Reads an OMR sheet photo. Pure Dart: safe to run in a background isolate.
class OmrEngine {
  const OmrEngine({this.maxWorkingSize = 1600, this.pixelsPerMm = 4});

  /// Long side the photo is downscaled to before processing.
  final int maxWorkingSize;

  /// Resolution of the flattened sheet image.
  final double pixelsPerMm;

  /// Top-level function for `compute()` / `Isolate.run()`.
  static ScanResult processRequest(ScanRequest r) => const OmrEngine().process(r.imageBytes, r.config);

  ScanResult process(Uint8List imageBytes, SheetConfig config) {
    final SheetLayout layout;
    try {
      layout = SheetLayout(config);
    } on SheetLayoutException catch (e) {
      throw OmrException(OmrErrorCode.invalidConfig, e.message);
    }
    final decoded = _decode(imageBytes);
    return processImage(decoded, layout);
  }

  ScanResult processImage(img.Image photo, SheetLayout layout) {
    final gray = GrayImage.fromImage(_downscale(photo));
    final mmToImage = const MarkerDetector().locateSheet(gray);

    // Flatten the sheet into a canonical image: canonical px → mm → photo px.
    final s = pixelsPerMm;
    final outW = (SheetLayout.pageWidth * s).round();
    final outH = (SheetLayout.pageHeight * s).round();
    final canonicalToImage = Homography.fromPoints(
      [for (final m in SheetLayout.markerCenters) Vec2(m.x * s, m.y * s)],
      [for (final m in SheetLayout.markerCenters) mmToImage.map(m.x, m.y)],
    );
    final sheet = warp(gray, canonicalToImage, outW, outH);

    final questionFills = [
      for (final row in layout.questionBubbles) [for (final b in row) _fill(sheet, b.x * s, b.y * s)],
    ];
    final idFills = [
      for (final col in layout.idBubbles) [for (final b in col) _fill(sheet, b.x * s, b.y * s)],
    ];

    final classifier = FillClassifier.fit([for (final r in questionFills) ...r, for (final r in idFills) ...r]);

    return ScanResult(
      config: layout.config,
      questions: [for (final f in questionFills) classifier.classify(f)],
      idDigits: [for (final f in idFills) classifier.classify(f)],
      threshold: classifier.threshold,
      sheetImageJpg: Uint8List.fromList(img.encodeJpg(sheet.toImage(), quality: 80)),
      pixelsPerMm: s,
    );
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

  /// Fill score of the bubble centred at (cx, cy) in canonical pixels.
  /// Compares the inside of the bubble with the paper just around it, so a
  /// shadow over part of the sheet doesn't read as a mark.
  double _fill(GrayImage sheet, double cx, double cy) {
    final r = SheetLayout.bubbleRadius * pixelsPerMm;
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
    if (innerN == 0 || ring.isEmpty) return 0;
    ring.sort();
    final paper = ring[ring.length ~/ 2].toDouble();
    if (paper < 1) return 0;
    final inner = innerSum / innerN;
    return ((paper - inner) / paper).clamp(0.0, 1.0);
  }
}
