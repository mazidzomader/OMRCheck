import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Text drawn as a picture, with its size in PDF points.
class RasterText {
  const RasterText(this.png, this.width, this.height);
  final Uint8List png;
  final double width;
  final double height;
}

/// Draws [text] as an image. The PDF library can't join Bangla letters
/// (conjuncts, vowel signs), so such text is drawn by the app's own text engine
/// and placed as a picture.
typedef TextRasterizer = Future<RasterText> Function(
  String text, {
  required double fontSize,
  required bool heading,
  required double maxWidth,
});

/// Font files for PDFs. The app loads them from its assets.
class PdfFontData {
  const PdfFontData({required this.regular, required this.semibold, required this.heading});
  final ByteData regular;
  final ByteData semibold;
  final ByteData heading;
}

/// Text for PDFs in the app's typefaces, in any script the phone can draw.
///
/// Building a PDF page is synchronous, so text that needs drawing is prepared
/// first with [prepare].
class PdfTextKit {
  PdfTextKit({PdfFontData? fonts, this.rasterizer})
    : regular = fonts == null ? pw.Font.helvetica() : pw.Font.ttf(fonts.regular),
      semibold = fonts == null ? pw.Font.helveticaBold() : pw.Font.ttf(fonts.semibold),
      heading = fonts == null ? pw.Font.helveticaBold() : pw.Font.ttf(fonts.heading),
      hasFonts = fonts != null;

  final pw.Font regular;
  final pw.Font semibold;
  final pw.Font heading;
  final bool hasFonts;
  final TextRasterizer? rasterizer;

  final Map<(String, double, bool), RasterText> _drawn = {};

  pw.ThemeData get theme => pw.ThemeData.withFont(base: regular, bold: semibold);

  /// True when the bundled Latin fonts can't show [text].
  static bool needsDrawing(String text) =>
      text.runes.any((r) => r > 0x24F && !(r >= 0x2010 && r <= 0x2027) && r != 0x2713 && r != 0x2212);

  Future<void> prepare(
    Iterable<String> texts, {
    required double fontSize,
    bool heading = false,
    double maxWidth = 500,
  }) async {
    final draw = rasterizer;
    if (draw == null) return;
    for (final t in texts.toSet()) {
      if (!needsDrawing(t) || _drawn.containsKey((t, fontSize, heading))) continue;
      _drawn[(t, fontSize, heading)] = await draw(t, fontSize: fontSize, heading: heading, maxWidth: maxWidth);
    }
  }

  /// [text] as a widget; pass the same size and heading as in [prepare].
  pw.Widget text(
    String text, {
    required double fontSize,
    bool heading = false,
    bool bold = false,
    PdfColor? color,
    pw.TextAlign? align,
  }) {
    final drawn = _drawn[(text, fontSize, heading)];
    if (drawn != null) {
      return pw.Image(pw.MemoryImage(drawn.png), width: drawn.width, height: drawn.height);
    }
    return pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(font: heading ? this.heading : (bold ? semibold : regular), fontSize: fontSize, color: color),
    );
  }
}
