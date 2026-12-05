import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../core/omr/omr_engine.dart';
import '../core/omr/omr_exception.dart';
import '../core/omr/scan_result.dart';
import '../core/omr/sheet_layout.dart';
import 'screens/camera_scan_screen.dart';

enum ScanSource { camera, gallery, pdf }

bool get cameraSupported =>
    kIsWeb || defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

/// Resolution PDF pages are rendered at before reading (A4 ≈ 1240 × 1754 px).
const double pdfRenderDpi = 150;

/// Asks where the sheet comes from: camera, a photo, or a PDF (one page per student).
Future<ScanSource?> chooseScanSource(BuildContext context) async {
  return showModalBottomSheet<ScanSource>(
    context: context,
    builder: (context) {
      final t = Theme.of(context);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 20, 0, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'All four black corner squares must be in the photo. Use even light and hold the '
                  'phone flat above the sheet; any rotation is fine.',
                  style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: 12),
              if (cameraSupported)
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Take photo'),
                  onTap: () => Navigator.pop(context, ScanSource.camera),
                ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose photo'),
                onTap: () => Navigator.pop(context, ScanSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: const Text('Import PDF'),
                subtitle: const Text('One page per student'),
                onTap: () => Navigator.pop(context, ScanSource.pdf),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// One page of a PDF import that couldn't be read.
class PageProblem {
  const PageProblem(this.page, this.message);
  final int page;
  final String message;
}

/// Sheets read in one go: a single photo, or every page of a PDF.
class ScanBatch {
  const ScanBatch(this.results, {this.problems = const [], this.fromPdf = false});
  final List<ScanResult> results;
  final List<PageProblem> problems;
  final bool fromPdf;
}

/// Gets sheet image(s) from the chosen source and reads them off the UI thread.
/// Returns null if cancelled or nothing could be read.
Future<ScanBatch?> scanSheets(BuildContext context, SheetTemplate template, {ScanSource? source}) async {
  source ??= await chooseScanSource(context);
  if (source == null || !context.mounted) return null;
  return source == ScanSource.pdf ? _importPdf(context, template) : _scanPhoto(context, template, source);
}

/// Live camera with auto-capture runs on Android and iOS; elsewhere, or if it
/// can't start, the system camera / file picker is used.
bool get liveCameraSupported =>
    !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

Future<ScanBatch?> _scanPhoto(BuildContext context, SheetTemplate template, ScanSource source) async {
  if (source == ScanSource.camera && liveCameraSupported) {
    final live = await Navigator.of(context).push<CameraScanResult>(
      MaterialPageRoute(builder: (_) => const CameraScanScreen()),
    );
    if (live == null || !context.mounted) return null;
    if (live.bytes != null) return _read(context, template, live.bytes!, source);
  }
  final XFile? file;
  try {
    file = await ImagePicker().pickImage(
      source: source == ScanSource.camera ? ImageSource.camera : ImageSource.gallery,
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
  return _read(context, template, bytes, source);
}

Future<ScanBatch?> _read(BuildContext context, SheetTemplate template, Uint8List bytes, ScanSource source) async {
  final progress = _Progress.show(context, 'Reading sheet…');
  ScanResult? result;
  OmrException? omrError;
  String? error;
  try {
    result = await compute(OmrEngine.processRequest, ScanRequest(bytes, template));
  } on OmrException catch (e) {
    omrError = e;
    error = e.message;
  } catch (e) {
    error = 'Something went wrong while reading the sheet ($e).';
  }
  if (!context.mounted) return null;
  progress.close();

  if (error != null) {
    final retake = omrError?.isQualityProblem ?? true;
    final again = await _showError(context, error, retryLabel: source == ScanSource.camera && retake ? 'Retake' : 'Try again');
    if (again == true && context.mounted) return _scanPhoto(context, template, source);
    return null;
  }
  return ScanBatch([result!]);
}

Future<ScanBatch?> _importPdf(BuildContext context, SheetTemplate template) async {
  final List<PlatformFile> files;
  try {
    files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['pdf']);
  } catch (e) {
    if (context.mounted) await _showError(context, 'Could not open the file: $e');
    return null;
  }
  if (files.isEmpty || !context.mounted) return null;
  final pdf = await files.first.readAsBytes();
  if (!context.mounted) return null;

  final progress = _Progress.show(context, 'Reading PDF…');
  final results = <ScanResult>[];
  final problems = <PageProblem>[];
  var page = 0;
  try {
    await for (final raster in Printing.raster(pdf, dpi: pdfRenderDpi)) {
      page++;
      progress.update('Reading page $page…');
      try {
        final png = await raster.toPng();
        results.add(await compute(OmrEngine.processRequest, ScanRequest(png, template)));
      } on OmrException catch (e) {
        problems.add(PageProblem(page, e.message));
      }
    }
  } catch (e) {
    if (context.mounted) {
      progress.close();
      await _showError(context, 'This PDF could not be opened ($e).');
    }
    return null;
  }
  if (!context.mounted) return null;
  progress.close();

  if (problems.isNotEmpty) {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${problems.length} of $page pages could not be read'),
        content: SingleChildScrollView(
          child: Text([for (final p in problems) 'Page ${p.page}: ${p.message}'].join('\n\n')),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(results.isEmpty ? 'Close' : 'Check the other ${results.length}'),
          ),
        ],
      ),
    );
  }
  if (results.isEmpty) return null;
  return ScanBatch(results, problems: problems, fromPdf: true);
}

class _Progress {
  _Progress._(this._context, this._text);

  final BuildContext _context;
  final ValueNotifier<String> _text;
  bool _open = true;

  static _Progress show(BuildContext context, String text) {
    final notifier = ValueNotifier(text);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5)),
              const SizedBox(width: 20),
              Expanded(
                child: ValueListenableBuilder(valueListenable: notifier, builder: (_, v, _) => Text(v)),
              ),
            ],
          ),
        ),
      ),
    );
    return _Progress._(context, notifier);
  }

  void update(String text) => _text.value = text;

  void close() {
    if (!_open) return;
    _open = false;
    Navigator.of(_context, rootNavigator: true).pop();
  }
}

Future<bool?> _showError(BuildContext context, String message, {String? retryLabel}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text("Couldn't read the sheet"),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        if (retryLabel != null) FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(retryLabel)),
      ],
    ),
  );
}
