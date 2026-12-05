import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../core/omr/sheet_config.dart';
import '../../core/omr/sheet_layout.dart';
import '../../core/pdf/sheet_pdf.dart';

/// Live preview of the exact printable sheet (FEATURES.md §3.1). It renders the
/// same PDF that gets printed, so what the teacher sees is what prints.
class SheetLivePreview extends StatefulWidget {
  const SheetLivePreview({super.key, required this.config, required this.title, this.subtitle = ''});

  /// Null while the inputs are invalid.
  final SheetConfig? config;
  final String title;
  final String subtitle;

  @override
  State<SheetLivePreview> createState() => _SheetLivePreviewState();
}

class _SheetLivePreviewState extends State<SheetLivePreview> {
  ui.Image? _image;
  Timer? _debounce;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(SheetLivePreview old) {
    super.didUpdateWidget(old);
    if (old.config != widget.config || old.title != widget.title || old.subtitle != widget.subtitle) _schedule();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _image?.dispose();
    super.dispose();
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _render);
  }

  Future<void> _render() async {
    final config = widget.config;
    if (config == null) return;
    final gen = ++_generation;
    try {
      final pdf = await buildSheetPdf(config: config, title: widget.title, subtitle: widget.subtitle);
      final raster = await Printing.raster(pdf, dpi: 72).first;
      final image = await raster.toImage();
      if (!mounted || gen != _generation) {
        image.dispose();
        return;
      }
      setState(() {
        _image?.dispose();
        _image = image;
      });
    } catch (_) {
      // Preview is best-effort; printing still works from the sheet screen.
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return AspectRatio(
      aspectRatio: SheetLayout.pageWidth / SheetLayout.pageHeight,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: t.colorScheme.outlineVariant),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_image != null) RawImage(image: _image, fit: BoxFit.contain),
            if (widget.config == null)
              Container(
                color: t.colorScheme.surface.withValues(alpha: 0.85),
                alignment: Alignment.center,
                padding: const EdgeInsets.all(16),
                child: Text('Fix the settings above to see the sheet.', style: t.textTheme.bodyMedium),
              ),
          ],
        ),
      ),
    );
  }
}
