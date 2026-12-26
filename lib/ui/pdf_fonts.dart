import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/pdf/pdf_text.dart';
import 'theme/app_theme.dart';

PdfFontData? _fonts;

/// The app's typefaces for PDFs, plus a way to draw scripts the PDF library
/// can't shape, such as Bangla.
Future<PdfTextKit> loadPdfText() async {
  Future<ByteData> font(String name) => rootBundle.load('assets/fonts/$name.ttf');
  final fonts = _fonts ??= PdfFontData(
    regular: await font('IBMPlexSans-Regular'),
    semibold: await font('IBMPlexSans-SemiBold'),
    heading: await font('SourceSerif4-Semibold'),
  );
  return PdfTextKit(fonts: fonts, rasterizer: _drawText);
}

/// Draws [text] at print resolution, in at most two lines.
Future<RasterText> _drawText(
  String text, {
  required double fontSize,
  required bool heading,
  required double maxWidth,
}) async {
  const pixelsPerPoint = 5.0; // 360 dpi
  final theme = heading ? AppTheme.light().textTheme.titleMedium : AppTheme.light().textTheme.bodyMedium;
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: theme?.copyWith(fontSize: fontSize, height: 1.25, color: AppColors.light.text),
    ),
    textDirection: TextDirection.ltr,
    maxLines: heading ? 2 : 1,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);
  final w = math.max(1.0, painter.width), h = math.max(1.0, painter.height);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(pixelsPerPoint);
  painter.paint(canvas, Offset.zero);
  final image = await recorder.endRecording().toImage((w * pixelsPerPoint).ceil(), (h * pixelsPerPoint).ceil());
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  painter.dispose();
  return RasterText(png!.buffer.asUint8List(), w, h);
}
