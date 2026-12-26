import 'dart:math' as math;
import 'dart:typed_data';

import 'homography.dart';
import 'image_ops.dart';
import 'marker_detector.dart';
import 'omr_exception.dart';
import 'page_aligner.dart';

/// One grayscale camera frame (the Y plane of a YUV image), plain data so it
/// can cross isolates.
class LiveFrame {
  const LiveFrame(this.luma, this.width, this.height, this.bytesPerRow);
  final Uint8List luma;
  final int width;
  final int height;
  final int bytesPerRow;
}

/// Finds the sheet's four corner squares in a live camera frame
/// (FEATURES.md §3.2: automatic corner detection).
///
/// Returns the corner centres clockwise, normalised to 0..1 of the frame's
/// width and height, or null when the sheet isn't fully visible.
List<Vec2>? detectSheetInFrame(LiveFrame f, {int workingSize = 480}) {
  final g = _small(f, workingSize);
  if (g == null) return null;
  try {
    final quad = const MarkerDetector().findMarkerQuad(g, requireMark: true);
    return [for (final p in quad) Vec2(p.x / g.width, p.y / g.height)];
  } on OmrException {
    return null;
  }
}

/// The same for sheets without corner squares: finds the paper itself. Null
/// unless the whole page is in view, or when the desk is as light as the paper.
List<Vec2>? detectPageInFrame(LiveFrame f) {
  final g = _small(f, 480);
  final page = g == null ? null : findPaper(g);
  if (page == null) return null;
  const edge = 0.01;
  final corners = [for (final p in page) Vec2(p.x / g!.width, p.y / g.height)];
  final whole = corners.every((p) => p.x > edge && p.y > edge && p.x < 1 - edge && p.y < 1 - edge);
  return whole ? corners : null;
}

GrayImage? _small(LiveFrame f, int workingSize) {
  final step = math.max(1, (math.max(f.width, f.height) / workingSize).floor());
  final w = f.width ~/ step, h = f.height ~/ step;
  if (w < 40 || h < 40) return null;
  final g = GrayImage(w, h);
  for (var y = 0; y < h; y++) {
    final row = y * step * f.bytesPerRow;
    for (var x = 0; x < w; x++) {
      g.data[y * w + x] = f.luma[row + x * step];
    }
  }
  return g;
}

/// In batch mode, waits for the next sheet: after a photo, nothing is captured
/// until the marked sheet has been taken away (or clearly replaced).
class SheetChangeGate {
  SheetChangeGate({this.missesNeeded = 2, this.movedBy = 0.12});

  final int missesNeeded;

  /// Share of the frame every corner must move for it to be another sheet.
  final double movedBy;

  List<Vec2>? _captured;
  int _misses = 0;

  bool get waiting => _captured != null;

  void sheetCaptured(List<Vec2>? quad) {
    _captured = quad;
    _misses = 0;
  }

  /// Feeds one detection. Returns true when a sheet in view may be captured.
  bool allows(List<Vec2>? quad) {
    final last = _captured;
    if (last == null) return true;
    if (quad == null) {
      if (++_misses >= missesNeeded) _captured = null;
      return _captured == null;
    }
    _misses = 0;
    var moved = true;
    for (var i = 0; i < 4; i++) {
      final dx = (quad[i].x - last[i].x).abs(), dy = (quad[i].y - last[i].y).abs();
      if (dx < movedBy && dy < movedBy) moved = false;
    }
    if (moved) _captured = null;
    return _captured == null;
  }
}

/// Decides when to take the photo: the sheet must be found in [framesNeeded]
/// detections in a row, with no corner moving more than [tolerance] (a share
/// of the frame size) between them.
class SteadyTracker {
  SteadyTracker({this.framesNeeded = 4, this.tolerance = 0.015});

  final int framesNeeded;
  final double tolerance;

  List<Vec2>? _last;
  int _steadyCount = 0;

  /// How close the sheet is to being captured, 0..1.
  double get progress => _steadyCount / framesNeeded;

  /// Feeds one detection (null = sheet not found). Returns true when steady.
  bool add(List<Vec2>? quad) {
    if (quad == null) {
      reset();
      return false;
    }
    final last = _last;
    var moved = last == null;
    if (last != null) {
      for (var i = 0; i < 4; i++) {
        if ((quad[i].x - last[i].x).abs() > tolerance || (quad[i].y - last[i].y).abs() > tolerance) moved = true;
      }
    }
    _steadyCount = moved ? 1 : _steadyCount + 1;
    _last = quad;
    return _steadyCount >= framesNeeded;
  }

  void reset() {
    _last = null;
    _steadyCount = 0;
  }
}
