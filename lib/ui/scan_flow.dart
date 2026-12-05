import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../core/omr/omr_engine.dart';
import '../core/omr/omr_exception.dart';
import '../core/omr/scan_result.dart';
import '../core/omr/sheet_config.dart';

bool get cameraSupported =>
    kIsWeb || defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

/// Asks where the photo comes from. Skips the question when only files are possible.
Future<ImageSource?> chooseImageSource(BuildContext context) async {
  if (!cameraSupported) return ImageSource.gallery;
  return showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _ScanTips(),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Take photo'),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

class _ScanTips extends StatelessWidget {
  const _ScanTips();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    Widget tip(IconData i, String s) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(i, size: 18, color: t.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(s, style: t.textTheme.bodySmall)),
        ],
      ),
    );
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.colorScheme.secondaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          tip(Icons.crop_free, 'All 4 black corner squares must be in the photo.'),
          tip(Icons.wb_sunny_outlined, 'Use even light. Avoid your own shadow over the sheet.'),
          tip(Icons.straighten, 'Hold the phone flat above the sheet. Any rotation is fine.'),
        ],
      ),
    );
  }
}

/// Picks an image and reads it with the OMR engine in a background isolate.
/// Shows progress and error dialogs. Returns null if cancelled or unreadable.
Future<ScanResult?> scanSheet(BuildContext context, SheetConfig config, {ImageSource? source}) async {
  source ??= await chooseImageSource(context);
  if (source == null || !context.mounted) return null;

  final XFile? file;
  try {
    file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 2400,
      maxHeight: 2400,
      imageQuality: 92,
      requestFullMetadata: false,
    );
  } catch (e) {
    if (context.mounted) await _showError(context, 'Could not open the ${source.name}: $e');
    return null;
  }
  if (file == null || !context.mounted) return null;

  final bytes = await file.readAsBytes();
  if (!context.mounted) return null;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(child: Text('Reading sheet…')),
          ],
        ),
      ),
    ),
  );

  ScanResult? result;
  String? error;
  try {
    result = await compute(OmrEngine.processRequest, ScanRequest(bytes, config));
  } on OmrException catch (e) {
    error = e.message;
  } catch (e) {
    error = 'Something went wrong while reading the sheet ($e).';
  }
  if (!context.mounted) return null;
  Navigator.of(context, rootNavigator: true).pop();

  if (error != null) {
    final retry = await _showError(context, error, offerRetry: true);
    if (retry == true && context.mounted) return scanSheet(context, config, source: source);
    return null;
  }
  return result;
}

Future<bool?> _showError(BuildContext context, String message, {bool offerRetry = false}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.error_outline),
      title: const Text("Couldn't read the sheet"),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        if (offerRetry) FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Try again')),
      ],
    ),
  );
}
