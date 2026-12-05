enum OmrErrorCode { unreadableImage, markersNotFound, invalidConfig }

/// Error raised by the OMR engine, carrying a message the UI can show as-is.
class OmrException implements Exception {
  const OmrException(this.code, [this.detail]);

  final OmrErrorCode code;
  final String? detail;

  String get message => switch (code) {
    OmrErrorCode.unreadableImage => 'This image could not be opened. Try taking the photo again.',
    OmrErrorCode.markersNotFound =>
      "Couldn't find the 4 black corner squares. Keep the whole sheet inside the frame, "
          'hold the phone flat above it and avoid strong shadows.',
    OmrErrorCode.invalidConfig => detail ?? 'The sheet settings are not valid.',
  };

  @override
  String toString() => 'OmrException($code): $message';
}
