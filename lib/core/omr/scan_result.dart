import 'dart:typed_data';

import '../grading/answer_codes.dart';
import 'fill_classifier.dart';
import 'sheet_config.dart';
import 'sheet_layout.dart';

/// Everything the engine read from one photo.
class ScanResult {
  const ScanResult({
    required this.template,
    required this.questions,
    required this.idDigits,
    required this.setCode,
    required this.threshold,
    required this.sheetImageJpg,
    required this.pixelsPerMm,
  });

  final SheetTemplate template;
  final List<RowReading> questions;
  final List<RowReading> idDigits;

  /// Reading of the set code row; null when the sheet has none.
  final RowReading? setCode;

  /// The adaptive fill threshold the classifier learned for this sheet.
  final double threshold;

  /// Flattened, cropped grayscale image of the sheet (A4 portrait) for overlays.
  final Uint8List sheetImageJpg;
  final double pixelsPerMm;

  SheetConfig get config => template.config;

  /// Answers in storage form: option index, [answerBlank] or [answerMultiple].
  List<int> get answers => [for (final q in questions) encodeReading(q)];

  /// Student ID with '?' for unreadable digits; empty when the sheet has no ID block.
  String get studentId => idDigits.map((d) => d.status == ReadStatus.single ? '${d.selected}' : '?').join();

  /// Set index 0–3, or null when absent or unreadable.
  int? get setIndex => setCode?.status == ReadStatus.single ? setCode!.selected : null;

  int get flaggedQuestionCount => questions.where((q) => q.needsReview).length;
  bool get idNeedsReview => idDigits.any((d) => d.needsReview || d.status != ReadStatus.single);
}

int encodeReading(RowReading r) => switch (r.status) {
  ReadStatus.single => r.selected!,
  ReadStatus.blank => answerBlank,
  ReadStatus.multiple => answerMultiple,
};
