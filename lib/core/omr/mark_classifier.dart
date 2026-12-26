import 'dart:math' as math;
import 'dart:typed_data';

import 'fill_classifier.dart';
import 'image_ops.dart';

/// How likely one bubble is empty, filled in, or rubbed out. Sums to 1.
class MarkProbabilities {
  const MarkProbabilities(this.empty, this.filled, this.erased);
  final double empty;
  final double filled;
  final double erased;

  /// Chosen by the student: filled in rather than empty or rubbed out.
  bool get isMarked => filled >= 0.5;

  /// The probability of the decision [isMarked].
  double get certainty => isMarked ? filled : 1 - filled;
}

/// Looks at pictures of single bubbles (FEATURES.md §4: mark classification by
/// a small on-device model). An interface, so the engine stays pure Dart and
/// works without a model.
abstract interface class MarkClassifier {
  /// [crops] holds [count] pictures of [MarkCrop.size]² values, one after another.
  List<MarkProbabilities> classify(Float32List crops, int count);
}

/// Cuts bubbles out of the flattened sheet the way the model was trained
/// (tool/train_mark_model.py).
class MarkCrop {
  static const int size = 24;
  static const double pixelsPerMm = 4;

  /// Bubble size the model knows; others are scaled to it.
  static const double bubbleRadius = 2.2;
  static const int length = size * size;

  /// Writes the bubble at ([cx], [cy]) of [sheet] into [out] at [offset],
  /// relative to the brightness of the [paper] around it.
  static void write(
    GrayImage sheet, {
    required double cx,
    required double cy,
    required double paper,
    required double sheetPixelsPerMm,
    required double radius,
    required Float32List out,
    required int offset,
  }) {
    final step = sheetPixelsPerMm / pixelsPerMm * radius / bubbleRadius;
    var i = offset;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final v = sheet.sample(cx + (x + 0.5 - size / 2) * step - 0.5, cy + (y + 0.5 - size / 2) * step - 0.5);
        out[i++] = (v / math.max(1, paper)).clamp(0.0, 1.25);
      }
    }
  }
}

/// Below this the model's opinion is only a doubt, not a different reading.
const double _sure = 0.8;

/// Combines the reading from how dark each bubble is ([row]) with what the
/// model sees ([marks]).
///
/// Where they agree nothing changes. Where they don't, the row is always
/// flagged for the teacher, and shows the model's reading if it is sure.
RowReading combineReadings(RowReading row, List<MarkProbabilities> marks) {
  final marked = [
    for (var i = 0; i < marks.length; i++)
      if (marks[i].isMarked) i,
  ];
  final status = switch (marked.length) {
    0 => ReadStatus.blank,
    1 => ReadStatus.single,
    _ => ReadStatus.multiple,
  };
  final selected = status == ReadStatus.single ? marked.single : null;
  final certainty = marks.map((m) => m.certainty).reduce(math.min);

  if (status == row.status && selected == row.selected) return row;

  const flagged = RowReading.reviewThreshold * 0.6;
  final confidence = math.min(row.confidence, flagged);
  if (certainty < _sure) return row.copyWith(confidence: confidence);
  return RowReading(status: status, selected: selected, fills: row.fills, confidence: confidence);
}
