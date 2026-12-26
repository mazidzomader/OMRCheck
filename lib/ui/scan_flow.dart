import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../core/omr/image_ops.dart';
import '../core/omr/omr_engine.dart';
import '../core/omr/omr_exception.dart';
import '../core/omr/scan_result.dart';
import '../core/omr/sheet_layout.dart';
import '../data/app_settings.dart';
import '../data/exam_repository.dart';
import '../data/mark_model.dart';
import '../data/marking.dart';
import '../data/models/exam.dart';
import '../data/models/student_result.dart';
import '../l10n/app_localizations.dart';
import 'messages.dart';
import 'screens/camera_scan_screen.dart';
import 'screens/review_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

enum ScanSource { camera, photos, pdf }

/// Resolution PDF pages are rendered at before reading (A4 ≈ 1240 × 1754 px).
const double pdfRenderDpi = 150;

/// Live camera with auto-capture runs on Android and iOS; elsewhere, or if it
/// can't start, the system camera or file picker is used.
bool get _hasCamera =>
    !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

/// Marks students' sheets for [exam]: each one checked by the teacher before it
/// is saved, or many in a batch with only the doubtful ones kept for checking.
Future<void> markSheets(BuildContext context, Exam exam) async {
  final source = await _chooseSource(context, offerBatch: true, advice: _advice(context, exam.template));
  if (source == null || !context.mounted) return;
  final checkEach = context.read<AppSettings>().checkEachSheet;
  if (source == ScanSource.camera) {
    checkEach ? await _cameraOneByOne(context, exam) : await _cameraBatch(context, exam);
    return;
  }
  final images = source == ScanSource.pdf ? await _pickPdf(context) : await _pickPhotos(context, multiple: true);
  if (images == null || !context.mounted) return;
  if (checkEach) {
    final results = await _readAll(context, images, exam.template);
    if (!context.mounted) return;
    for (var i = 0; i < results.length; i++) {
      final next = await push<bool>(
        context,
        ReviewScreen(
          exam: exam,
          input: ReviewInput.fromScan(results[i]),
          position: results.length > 1 ? (i + 1, results.length) : null,
        ),
      );
      if (next != true || !context.mounted) return;
    }
  } else {
    await _batch(context, exam, images);
  }
}

/// Reads one sheet, e.g. a master sheet for the answer key.
Future<ScanResult?> scanOneSheet(BuildContext context, SheetTemplate template) async {
  final source = await _chooseSource(context, offerBatch: false, advice: _advice(context, template));
  if (source == null || !context.mounted) return null;
  if (source == ScanSource.camera) return _scanWithCamera(context, template);
  final images = source == ScanSource.pdf ? await _pickPdf(context) : await _pickPhotos(context, multiple: false);
  if (images == null || !context.mounted) return null;
  final results = await _readAll(context, images, template, firstOnly: true);
  return results.isEmpty ? null : results.first;
}

/// A picture of a blank sheet the app didn't print, for setting it up.
Future<GrayImage?> pickBlankSheet(BuildContext context) async {
  final l = context.l;
  final source = await _chooseSource(context, offerBatch: false, advice: l.blankSheetAdvice, pdfNote: l.firstPageOnly);
  if (source == null || !context.mounted) return null;
  _SheetImage? image;
  try {
    if (source == ScanSource.camera) {
      final photo = await _takePhoto(context, wholePage: true);
      if (photo != null) image = _SheetImage(photo);
    } else {
      final images = source == ScanSource.pdf ? await _pickPdf(context) : await _pickPhotos(context, multiple: false);
      image = await images?.stream.first;
    }
    if (image == null) return null;
    return await compute(OmrEngine.openSheet, (image.bytes, image.width, image.height));
  } catch (_) {
    if (context.mounted) {
      await inform(context, title: l.couldNotRead, body: source == ScanSource.pdf ? l.pdfBroken : l.errImage);
    }
    return null;
  }
}

String _advice(BuildContext context, SheetTemplate t) => t.isOwnSheet ? context.l.scanAdvice : context.l.scanAdvicePage;

/// Asks where the sheets come from.
Future<ScanSource?> _chooseSource(
  BuildContext context, {
  required bool offerBatch,
  required String advice,
  String? pdfNote,
}) => showModalBottomSheet<ScanSource>(
  context: context,
  isScrollControlled: true,
  builder: (context) {
    final settings = context.watch<AppSettings>();
    final l = context.l;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
              child: Text(advice, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
            ),
            const SizedBox(height: 12),
            if (offerBatch) ...[
              const Divider(),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
                title: Text(l.checkEachSheet),
                subtitle: Text(settings.checkEachSheet ? l.checkEachOn : l.checkEachOff),
                value: settings.checkEachSheet,
                onChanged: settings.setCheckEachSheet,
              ),
              const Divider(),
            ],
            if (_hasCamera)
              ChoiceTile(
                icon: Symbols.photo_camera,
                title: l.sourceCamera,
                onTap: () => Navigator.pop(context, ScanSource.camera),
              ),
            ChoiceTile(
              icon: Symbols.photo_library,
              title: offerBatch ? l.sourcePhotos : l.sourcePhoto,
              onTap: () => Navigator.pop(context, ScanSource.photos),
            ),
            ChoiceTile(
              icon: Symbols.picture_as_pdf,
              title: l.sourcePdf,
              subtitle: offerBatch ? l.onePagePerStudent : pdfNote,
              onTap: () => Navigator.pop(context, ScanSource.pdf),
            ),
          ],
        ),
      ),
    );
  },
);

int _workingSize(BuildContext context) =>
    context.read<AppSettings>().lowEndMode ? OmrEngine.lowEndWorkingSize : OmrEngine.defaultWorkingSize;

// Camera.

Future<void> _cameraOneByOne(BuildContext context, Exam exam) async {
  while (true) {
    final scan = await _scanWithCamera(context, exam.template);
    if (scan == null || !context.mounted) return;
    final next = await push<bool>(context, ReviewScreen(exam: exam, input: ReviewInput.fromScan(scan)));
    if (next != true || !context.mounted) return;
  }
}

Future<ScanResult?> _scanWithCamera(BuildContext context, SheetTemplate template) async {
  final size = _workingSize(context);
  while (true) {
    final photo = await _takePhoto(context, wholePage: !template.isOwnSheet);
    if (photo == null || !context.mounted) return null;
    final (result, error) = await _withProgress(
      context,
      context.l.readingSheet,
      (_) => _read(context, ScanRequest(photo, template, workingSize: size)),
    );
    if (result != null || !context.mounted) return result;
    if (!await _askRetake(context, error!) || !context.mounted) return null;
  }
}

Future<Uint8List?> _takePhoto(BuildContext context, {required bool wholePage}) async {
  final live = await push<CameraScanResult>(context, CameraScanScreen(wholePage: wholePage));
  if (live == null || !context.mounted) return null;
  if (live.bytes != null) return live.bytes;
  // The live camera couldn't start: use the phone's own camera app.
  try {
    final file = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 2400,
      maxHeight: 2400,
      imageQuality: 92,
      requestFullMetadata: false,
    );
    return await file?.readAsBytes();
  } catch (e) {
    if (context.mounted) showMessage(context, context.l.couldNotOpenCamera);
    return null;
  }
}

Future<bool> _askRetake(BuildContext context, String error) async {
  final again = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.l.couldNotRead),
      content: Text(error),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.l.retake)),
      ],
    ),
  );
  return again ?? false;
}

/// Batch mode with the live camera: the camera stays open and each sheet is
/// photographed, marked and saved as it is put down.
Future<void> _cameraBatch(BuildContext context, Exam exam) async {
  final repo = context.read<ExamRepository>();
  final l = context.l;
  final size = _workingSize(context);
  final keepAll = !context.read<AppSettings>().lowEndMode;
  final tally = _Tally();
  StudentResult? previous;

  final end = await push<CameraScanResult>(
    context,
    CameraScanScreen(
      wholePage: !exam.template.isOwnSheet,
      onPhoto: (bytes) async {
        final ScanResult scan;
        try {
          scan = await readSheet(ScanRequest(bytes, exam.template, workingSize: size));
        } on OmrException catch (e) {
          return CameraFeedback.unread(l.omrError(e), counter: tally.line(l));
        } catch (_) {
          return CameraFeedback.unread(l.errImage, counter: tally.line(l));
        }
        final o = await saveBatchScan(repo, exam, scan, previous: previous, keepAllImages: keepAll);
        previous = o.result;
        tally.add(o.status);
        return CameraFeedback(
          switch (o.status) {
            BatchStatus.sameSheet => l.sameSheetAgain,
            BatchStatus.toCheck => l.batchToCheck(l.rollName(o.result.studentId)),
            BatchStatus.saved => l.batchSaved(l.rollName(o.result.studentId), _score(exam, o.result)),
          },
          counter: tally.line(l),
          problem: o.status == BatchStatus.toCheck,
        );
      },
    ),
  );
  if (!context.mounted) return;
  if (end != null && end.useSystemCamera) {
    // No live camera: fall back to one photo at a time.
    await _cameraOneByOne(context, exam);
  } else if (tally.total > 0) {
    showMessage(context, tally.line(l));
  }
}

String _score(Exam exam, StudentResult r) {
  final g = exam.gradeResult(r);
  return '${_fmt(g.score)}/${_fmt(g.maxScore)}';
}

String _fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

class _Tally {
  int saved = 0;
  int toCheck = 0;
  int get total => saved + toCheck;

  void add(BatchStatus s) {
    if (s == BatchStatus.saved) saved++;
    if (s == BatchStatus.toCheck) toCheck++;
  }

  String line(AppLocalizations l) =>
      [if (saved > 0 || toCheck == 0) l.nMarked(saved), if (toCheck > 0) l.nToCheck(toCheck)].join(' · ');
}

// Photos and PDFs.

/// One image to read: an encoded photo, or the raw pixels of a PDF page.
class _SheetImage {
  const _SheetImage(this.bytes, [this.width, this.height]);
  final Uint8List bytes;
  final int? width;
  final int? height;

  ScanRequest request(SheetTemplate t, int size) => width == null
      ? ScanRequest(bytes, t, workingSize: size)
      : ScanRequest.rgba(bytes, t, width: width!, height: height!, workingSize: size);
}

/// Images to read one after another, with how many there are when known.
class _SheetImages {
  const _SheetImages(this.stream, {this.count, required this.isPdf});
  final Stream<_SheetImage> stream;
  final int? count;
  final bool isPdf;
}

Future<_SheetImages?> _pickPhotos(BuildContext context, {required bool multiple}) async {
  final picker = ImagePicker();
  final List<XFile> files;
  try {
    if (multiple) {
      files = await picker.pickMultiImage(
        maxWidth: 2400,
        maxHeight: 2400,
        imageQuality: 92,
        requestFullMetadata: false,
      );
    } else {
      final one = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2400,
        maxHeight: 2400,
        imageQuality: 92,
        requestFullMetadata: false,
      );
      files = [?one];
    }
  } catch (_) {
    if (context.mounted) showMessage(context, context.l.couldNotOpenPhotos);
    return null;
  }
  if (files.isEmpty) return null;
  Stream<_SheetImage> read() async* {
    for (final f in files) {
      yield _SheetImage(await f.readAsBytes());
    }
  }

  return _SheetImages(read(), count: files.length, isPdf: false);
}

Future<_SheetImages?> _pickPdf(BuildContext context) async {
  final Uint8List pdf;
  try {
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['pdf']);
    if (files.isEmpty) return null;
    pdf = await files.first.readAsBytes();
  } catch (_) {
    if (context.mounted) showMessage(context, context.l.couldNotOpenFile);
    return null;
  }
  return _SheetImages(
    Printing.raster(pdf, dpi: pdfRenderDpi).map((page) => _SheetImage(page.pixels, page.width, page.height)),
    isPdf: true,
  );
}

/// Reads one sheet off the UI thread: the result, or a message to show.
Future<(ScanResult?, String?)> _read(BuildContext context, ScanRequest request) async {
  final l = context.l;
  try {
    return (await readSheet(request), null);
  } on OmrException catch (e) {
    return (null, l.omrError(e));
  } catch (_) {
    return (null, l.errImage);
  }
}

/// Reads every image, then lists the ones that couldn't be read.
Future<List<ScanResult>> _readAll(
  BuildContext context,
  _SheetImages images,
  SheetTemplate template, {
  bool firstOnly = false,
}) async {
  final results = <ScanResult>[];
  await _forEachSheet(context, images, template, (scan) async => results.add(scan), firstOnly: firstOnly);
  return results;
}

/// Marks and saves every image without stopping.
Future<void> _batch(BuildContext context, Exam exam, _SheetImages images) async {
  final repo = context.read<ExamRepository>();
  final keepAll = !context.read<AppSettings>().lowEndMode;
  final tally = _Tally();
  await _forEachSheet(context, images, exam.template, (scan) async {
    tally.add((await saveBatchScan(repo, exam, scan, keepAllImages: keepAll)).status);
  });
  if (context.mounted && tally.total > 0) showMessage(context, tally.line(context.l));
}

Future<void> _forEachSheet(
  BuildContext context,
  _SheetImages images,
  SheetTemplate template,
  Future<void> Function(ScanResult) onRead, {
  bool firstOnly = false,
}) async {
  final l = context.l;
  final size = _workingSize(context);
  final problems = <String>[];
  var i = 0, read = 0;
  var cancelled = false, broken = false;
  await _withProgress(context, images.isPdf ? l.readingPdf : l.readingSheet, onCancel: () => cancelled = true, (
    update,
  ) async {
    try {
      await for (final image in images.stream) {
        if (cancelled || !context.mounted) break;
        i++;
        final where = images.isPdf ? l.pageN(i) : l.photoN(i);
        if (images.count != 1) update(images.count == null ? where : l.nOfTotal(i, images.count!));
        final (scan, error) = await _read(context, image.request(template, size));
        if (scan == null) {
          problems.add('$where: $error');
        } else {
          read++;
          await onRead(scan);
          if (firstOnly) break;
        }
      }
    } catch (_) {
      broken = true;
    }
  });
  if (!context.mounted) return;
  if (broken) {
    await inform(context, title: l.couldNotRead, body: images.isPdf ? l.pdfBroken : l.errImage);
  } else if (problems.isNotEmpty && !(firstOnly && read > 0)) {
    await inform(context, title: l.nNotRead(problems.length, i), body: problems.join('\n\n'));
  }
}

/// Shows a small "Reading…" dialog while [work] runs.
Future<T> _withProgress<T>(
  BuildContext context,
  String text,
  Future<T> Function(void Function(String) update) work, {
  VoidCallback? onCancel,
}) async {
  final message = ValueNotifier(text);
  final navigator = Navigator.of(context, rootNavigator: true);
  var open = true;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5)),
            const SizedBox(width: 20),
            Expanded(
              child: ValueListenableBuilder(valueListenable: message, builder: (_, v, _) => Text(v)),
            ),
          ],
        ),
        actions: onCancel == null
            ? null
            : [
                TextButton(
                  onPressed: () {
                    message.value = context.l.stopping;
                    onCancel();
                  },
                  child: Text(context.l.stop),
                ),
              ],
      ),
    ),
  ).whenComplete(() => open = false);
  try {
    return await work((v) => message.value = v);
  } finally {
    if (open && navigator.mounted) navigator.pop();
  }
}
