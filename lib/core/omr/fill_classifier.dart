import 'image_ops.dart';

enum ReadStatus { blank, single, multiple }

/// The engine's reading of one row of bubbles (a question or an ID digit).
class RowReading {
  const RowReading({required this.status, required this.selected, required this.fills, required this.confidence});

  final ReadStatus status;

  /// Index of the chosen bubble when [status] is single, otherwise null.
  final int? selected;

  /// Fill score (0 = empty paper, 1 = solid ink) for each bubble in the row.
  final List<double> fills;

  /// 0..1; below [reviewThreshold] the UI asks the teacher to check it.
  final double confidence;

  static const double reviewThreshold = 0.5;
  bool get needsReview => confidence < reviewThreshold;

  RowReading copyWith({ReadStatus? status, int? selected, bool clearSelected = false, double? confidence}) {
    return RowReading(
      status: status ?? this.status,
      selected: clearSelected ? null : (selected ?? this.selected),
      fills: fills,
      confidence: confidence ?? this.confidence,
    );
  }
}

/// Decides which bubbles are marked.
///
/// Rather than one fixed darkness cut-off, the threshold is learned from the
/// sheet itself: on a normal sheet the fill scores form two clusters (empty
/// and marked) and Otsu's method finds the best split. This adapts to pencil vs
/// pen, light vs heavy marking, and camera exposure. A blank or nearly blank
/// sheet has no second cluster, so a conservative prior is used instead.
class FillClassifier {
  FillClassifier(this.threshold);

  static const double priorThreshold = 0.35;
  static const double minThreshold = 0.2;
  static const double maxThreshold = 0.6;

  /// A mark this much darker than the runner-up wins (the lighter one is
  /// treated as an erased answer), but the row is still flagged for review.
  static const double erasureGap = 0.3;

  final double threshold;

  factory FillClassifier.fit(List<double> allFills) {
    if (allFills.length < 4) return FillClassifier(priorThreshold);
    final o = otsu(allFills);
    final separated = o.meanHigh - o.meanLow >= 0.25 && o.meanHigh >= 0.3;
    if (!separated) return FillClassifier(priorThreshold);
    // Otsu finds the split; with well-separated clusters every split in the gap
    // scores the same, so place the cut midway between the two cluster means.
    return FillClassifier(((o.meanLow + o.meanHigh) / 2).clamp(minThreshold, maxThreshold));
  }

  RowReading classify(List<double> fills) {
    final t = threshold;
    final order = List<int>.generate(fills.length, (i) => i)..sort((a, b) => fills[b].compareTo(fills[a]));
    final top = fills[order.first];
    final second = fills.length > 1 ? fills[order[1]] : 0.0;
    final scale = t * 0.5;
    double conf(double margin) => (margin / scale).clamp(0.0, 1.0);

    if (top < t) {
      return RowReading(status: ReadStatus.blank, selected: null, fills: fills, confidence: conf(t - top));
    }
    if (second >= t) {
      if (top - second >= erasureGap) {
        return RowReading(status: ReadStatus.single, selected: order.first, fills: fills, confidence: 0.4);
      }
      return RowReading(status: ReadStatus.multiple, selected: null, fills: fills, confidence: conf(second - t));
    }
    final margin = (top - t) < (t - second) ? (top - t) : (t - second);
    return RowReading(status: ReadStatus.single, selected: order.first, fills: fills, confidence: conf(margin));
  }
}
