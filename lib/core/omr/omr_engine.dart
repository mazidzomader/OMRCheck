import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'fill_classifier.dart';
import 'homography.dart';
import 'image_ops.dart';
import 'mark_classifier.dart';
import 'marker_detector.dart';
import 'omr_exception.dart';
import 'page_aligner.dart';
import 'scan_result.dart';
import 'sheet_layout.dart';

/// Input for [OmrEngine.processRequest]; plain data so it can cross isolates.
class ScanRequest {
  const ScanRequest(this.imageBytes, this.template, {this.workingSize = OmrEngine.defaultWorkingSize})
    : width = null,
      height = null;

  /// Raw RGBA pixels, e.g. a rendered PDF page.
  const ScanRequest.rgba(
    this.imageBytes,
    this.template, {
    required int this.width,
    required int this.height,
    this.workingSize = OmrEngine.defaultWorkingSize,
  });
  final Uint8List imageBytes;

  /// Set only for raw pixels; otherwise [imageBytes] is an encoded photo.
  final int? width;
  final int? height;
  final SheetTemplate template;

  /// Long side the photo is reduced to; smaller is faster on old phones.
  final int workingSize;
}

/// Reads an OMR sheet photo. Pure Dart: safe to run in a background isolate.
class OmrEngine {
  const OmrEngine({
    this.maxWorkingSize = defaultWorkingSize,
    this.pixelsPerMm = 4,
    this.checkQuality = true,
    this.markClassifier,
  });

  static const int defaultWorkingSize = 1600;

  /// Used in low-end device mode (FEATURES.md §3.8): about half the pixels.
  static const int lowEndWorkingSize = 1150;

  /// Long side the photo is downscaled to before processing.
  final int maxWorkingSize;

  /// Resolution of the flattened sheet image.
  final double pixelsPerMm;

  /// Reject blurred or glare-washed photos (FEATURES.md §3.2 quality check).
  final bool checkQuality;

  /// Second opinion on every bubble; without it only darkness decides.
  final MarkClassifier? markClassifier;

  /// Share of bubbles whose printed outline may be invisible before the photo is rejected.
  static const double maxInvisibleOutlineShare = 0.2;

  /// Top-level function for `compute()` / `Isolate.run()`.
  static ScanResult processRequest(ScanRequest r, {MarkClassifier? markClassifier}) {
    final engine = OmrEngine(maxWorkingSize: r.workingSize, markClassifier: markClassifier);
    return engine.processImage(_open(r.imageBytes, r.width, r.height), r.template);
  }

  /// Opens a picture of a blank sheet for the template builder.
  static GrayImage openSheet((Uint8List bytes, int? width, int? height) picture) =>
      GrayImage.fromImage(const OmrEngine()._downscale(_open(picture.$1, picture.$2, picture.$3)));

  static img.Image _open(Uint8List src, int? width, int? height) {
    if (width == null || height == null) return _decode(src);
    // A rendered PDF page can leave unprinted paper transparent: that is white.
    final page = img.Image(width: width, height: height);
    final out = page.toUint8List();
    for (var i = 0, o = 0; o < out.length; i += 4, o += 3) {
      final a = src[i + 3], white = 255 * (255 - a);
      out[o] = (src[i] * a + white) ~/ 255;
      out[o + 1] = (src[i + 1] * a + white) ~/ 255;
      out[o + 2] = (src[i + 2] * a + white) ~/ 255;
    }
    return page;
  }

  ScanResult process(Uint8List imageBytes, SheetTemplate template) {
    return processImage(_decode(imageBytes), template);
  }

  ScanResult processImage(img.Image photo, SheetTemplate t) {
    final gray = GrayImage.fromImage(_downscale(photo));
    final picture = t.picture;
    final blank = picture == null ? null : GrayImage.fromImage(_decode(picture.jpg));
    final mmToImage = blank == null
        ? const MarkerDetector().locateSheet(gray)
        : PageAligner(blank, SheetPicture.scale).locate(gray);

    // Flatten the sheet into a canonical image: canonical px → mm → photo px.
    final s = pixelsPerMm;
    final outW = (t.pageWidth * s).round();
    final outH = (t.pageHeight * s).round();
    final canonicalToImage = Homography.fromPoints(
      [for (final m in t.markerCenters) Vec2(m.x * s, m.y * s)],
      [for (final m in t.markerCenters) mmToImage.map(m.x, m.y)],
    );
    final sheet = warp(gray, canonicalToImage, outW, outH);

    final r = t.bubbleRadius * s;
    final blankSheet = blank == null ? null : _resample(blank, outW, outH);
    _Bubble measure(MmPoint b) {
      final m = _measure(sheet, b.x * s, b.y * s, r);
      if (blankSheet == null) return m;
      // A letter printed inside the bubble isn't a mark.
      final printed = math.min(0.6, _measure(blankSheet, b.x * s, b.y * s, r).fill);
      return _Bubble(math.max(0, (m.fill - printed) / (1 - printed)), m.outline, m.paper, m.x, m.y);
    }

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

    // For a sheet the app didn't print, finding the page already needed a sharp photo.
    if (checkQuality && blank == null) {
      _checkQuality([...q.expand((e) => e), ...id.expand((e) => e), ...set], classifier.threshold);
    }

    final read = _reader(sheet, t.bubbleRadius, classifier, [...q, ...id, if (set.isNotEmpty) set]);
    return ScanResult(
      template: t,
      questions: [for (final row in q) read(row)],
      idDigits: [for (final row in id) read(row)],
      setCode: set.isEmpty ? null : read(set),
      threshold: classifier.threshold,
      sheetImageJpg: Uint8List.fromList(img.encodeJpg(sheet.toImage(), quality: 80)),
      pixelsPerMm: s,
    );
  }

  /// Reads one row of bubbles. The model, when there is one, looks at the whole
  /// sheet in a single go first.
  RowReading Function(List<_Bubble>) _reader(
    GrayImage sheet,
    double radius,
    FillClassifier classifier,
    List<List<_Bubble>> rows,
  ) {
    RowReading byDarkness(List<_Bubble> row) => classifier.classify([for (final b in row) b.fill]);
    final model = markClassifier;
    if (model == null) return byDarkness;

    final bubbles = [for (final row in rows) ...row];
    final crops = Float32List(bubbles.length * MarkCrop.length);
    for (final (i, b) in bubbles.indexed) {
      MarkCrop.write(
        sheet,
        cx: b.x,
        cy: b.y,
        paper: b.paper,
        sheetPixelsPerMm: pixelsPerMm,
        radius: radius,
        out: crops,
        offset: i * MarkCrop.length,
      );
    }
    final marks = Map<_Bubble, MarkProbabilities>.identity()
      ..addEntries(model.classify(crops, bubbles.length).indexed.map((e) => MapEntry(bubbles[e.$1], e.$2)));
    return (row) => combineReadings(byDarkness(row), [for (final b in row) marks[b]!]);
  }

  /// Every printed bubble has a thin outline. When many outlines can't be
  /// seen, the photo is too blurred (or washed out by glare) to trust.
  void _checkQuality(List<_Bubble> bubbles, double threshold) {
    final invisible = bubbles.where((b) => b.outline < 0.05 && b.fill < threshold).toList();
    if (invisible.length <= bubbles.length * maxInvisibleOutlineShare) return;
    final washedOut = invisible.where((b) => b.paper >= 245).length;
    throw OmrException(washedOut > invisible.length / 2 ? OmrErrorCode.glare : OmrErrorCode.blurry);
  }

  static img.Image _decode(Uint8List bytes) {
    img.Image? image;
    try {
      image = img.decodeImage(bytes);
    } catch (_) {
      image = null;
    }
    if (image == null) throw const OmrException(OmrErrorCode.unreadableImage);
    return img.bakeOrientation(image);
  }

  static GrayImage _resample(GrayImage g, int width, int height) => warp(
    g,
    Homography.fromPoints(
      [const Vec2(0, 0), Vec2(width * 1.0, 0), Vec2(width * 1.0, height * 1.0), Vec2(0, height * 1.0)],
      [const Vec2(0, 0), Vec2(g.width * 1.0, 0), Vec2(g.width * 1.0, g.height * 1.0), Vec2(0, g.height * 1.0)],
    ),
    width,
    height,
  );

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
    if (innerN == 0 || ring.isEmpty) return _Bubble(0, 0, 0, cx, cy);
    ring.sort();
    final paper = ring[ring.length ~/ 2].toDouble();
    if (paper < 1) return _Bubble(0, 0, 0, cx, cy);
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
    return _Bubble(fill, outline, paper, cx, cy);
  }
}

class _Bubble {
  _Bubble(this.fill, this.outline, this.paper, this.x, this.y);
  final double fill;
  final double outline;
  final double paper;
  final double x;
  final double y;
}
