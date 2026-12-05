import 'dart:typed_data';

import '../grading/answer_codes.dart';
import 'fill_classifier.dart';
import 'sheet_config.dart';

/// Everything the engine read from one photo.
class ScanResult {
  const ScanResult({
    required this.config,
    required this.questions,
    required this.idDigits,
    required this.threshold,
    required this.sheetImageJpg,
    required this.pixelsPerMm,
  });

  final SheetConfig config;
  final List<RowReading> questions;
  final List<RowReading> idDigits;

  /// The adaptive fill threshold the classifier learned for this sheet.
  final double threshold;

  /// Flattened, cropped grayscale image of the sheet (A4 portrait) for overlays.
  final Uint8List sheetImageJpg;
  final double pixelsPerMm;

  /// Answers in storage form: option index, [answerBlank] or [answerMultiple].
  List<int> get answers => [for (final q in questions) encodeReading(q)];

  /// Student ID with '?' for unreadable digits; empty when the sheet has no ID block.
  String get studentId => idDigits.map((d) => d.status == ReadStatus.single ? '${d.selected}' : '?').join();

  int get flaggedQuestionCount => questions.where((q) => q.needsReview).length;
  bool get idNeedsReview => idDigits.any((d) => d.needsReview || d.status != ReadStatus.single);
}

int encodeReading(RowReading r) => switch (r.status) {
  ReadStatus.single => r.selected!,
  ReadStatus.blank => answerBlank,
  ReadStatus.multiple => answerMultiple,
};
