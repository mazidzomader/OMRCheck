enum OmrErrorCode { unreadableImage, markersNotFound, pageNotFound, invalidConfig, blurry, glare }

/// Error raised by the OMR engine, carrying a message the UI can show as-is.
class OmrException implements Exception {
  const OmrException(this.code, [this.detail]);

  final OmrErrorCode code;
  final String? detail;

  /// Quality problems the teacher fixes by taking the photo again.
  bool get isQualityProblem =>
      code == OmrErrorCode.markersNotFound ||
      code == OmrErrorCode.pageNotFound ||
      code == OmrErrorCode.blurry ||
      code == OmrErrorCode.glare;

  String get message => switch (code) {
    OmrErrorCode.unreadableImage => 'This image could not be opened. Try taking the photo again.',
    OmrErrorCode.markersNotFound =>
      "Couldn't find all four black corner squares. A corner may be cut off. Keep the whole sheet "
          'inside the photo and avoid strong shadows.',
    OmrErrorCode.pageNotFound =>
      "This doesn't look like the sheet chosen for this exam. Keep the whole page inside the photo, on a "
          'darker surface.',
    OmrErrorCode.blurry => 'The photo is blurred. Hold the phone still, let it focus, and take it again.',
    OmrErrorCode.glare => 'Light is reflecting off the sheet. Tilt the sheet or move away from the lamp, then retake.',
    OmrErrorCode.invalidConfig => detail ?? 'The sheet settings are not valid.',
  };

  @override
  String toString() => 'OmrException($code): $message';
}
