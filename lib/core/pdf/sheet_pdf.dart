import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../omr/sheet_config.dart';
import '../omr/sheet_layout.dart';
import 'pdf_text.dart';

/// Builds a printable A4 answer sheet whose geometry matches [SheetLayout]
/// exactly. Every feature is positioned absolutely in millimetres. [text]
/// supplies the typefaces and draws Bangla titles; it never moves a bubble.
Future<Uint8List> buildSheetPdf({
  required SheetConfig config,
  required String title,
  String subtitle = '',
  int copies = 1,
  PdfTextKit? text,
}) async {
  // Exams saved before the 100-question cap must still print the sheet they had.
  final sheetLayout = SheetLayout(config, legacy: config.questionCount > SheetLayout.absoluteMaxQuestions);
  final kit = text ?? PdfTextKit();
  await kit.prepare([title], fontSize: _SheetPage.titleSize, heading: true, maxWidth: _SheetPage.mm(166));
  await kit.prepare([subtitle], fontSize: _SheetPage.subtitleSize, maxWidth: _SheetPage.mm(166));
  final doc = pw.Document(title: title.isEmpty ? 'Answer sheet' : title, creator: 'OMRCheck');
  for (var i = 0; i < copies; i++) {
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        theme: kit.theme,
        build: (_) => _SheetPage(sheetLayout: sheetLayout, title: title, subtitle: subtitle, kit: kit),
      ),
    );
  }
  return doc.save();
}

class _SheetPage extends pw.StatelessWidget {
  _SheetPage({required this.sheetLayout, required this.title, required this.subtitle, required this.kit});

  final SheetLayout sheetLayout;
  final String title;
  final String subtitle;
  final PdfTextKit kit;

  static const double titleSize = 15;
  static const double subtitleSize = 9;

  static double mm(double v) => v * PdfPageFormat.mm;

  static const ink = PdfColors.black;
  static const bubbleInk = PdfColor.fromInt(0xFF444444);
  static const faint = PdfColor.fromInt(0xFF777777);

  pw.Widget _at(double xMm, double yMm, pw.Widget child) => pw.Positioned(left: mm(xMm), top: mm(yMm), child: child);

  pw.Widget _box(double cx, double cy, double size) =>
      _at(cx - size / 2, cy - size / 2, pw.Container(width: mm(size), height: mm(size), color: ink));

  pw.Widget _bubble(MmPoint c) {
    const r = SheetLayout.bubbleRadius;
    return _at(
      c.x - r,
      c.y - r,
      pw.Container(
        width: mm(2 * r),
        height: mm(2 * r),
        decoration: pw.BoxDecoration(
          shape: pw.BoxShape.circle,
          border: pw.Border.all(color: bubbleInk, width: 0.7),
        ),
      ),
    );
  }

  /// Text centred horizontally on [cx], vertically on [cy].
  pw.Widget _centeredText(double cx, double cy, String text, {double size = 7, double width = 8}) => _at(
    cx - width / 2,
    cy - size * 0.18,
    pw.SizedBox(
      width: mm(width),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(fontSize: size, color: faint),
      ),
    ),
  );

  pw.Widget _line(double x, double y, double width) =>
      _at(x, y, pw.Container(width: mm(width), height: 0.6, color: faint));

  @override
  pw.Widget build(pw.Context context) {
    final c = sheetLayout.config;
    final children = <pw.Widget>[
      for (final m in SheetLayout.markerCenters) _box(m.x, m.y, SheetLayout.markerSize),
      _box(SheetLayout.orientationCenter.x, SheetLayout.orientationCenter.y, SheetLayout.orientationSize),

      // Header (title optional, FEATURES.md §3.1).
      _at(
        22,
        21,
        pw.SizedBox(
          width: mm(166),
          child: pw.Column(
            children: [
              if (title.isNotEmpty) kit.text(title, fontSize: titleSize, heading: true, align: pw.TextAlign.center),
              if (subtitle.isNotEmpty)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 2),
                  child: kit.text(subtitle, fontSize: subtitleSize, color: faint, align: pw.TextAlign.center),
                ),
            ],
          ),
        ),
      ),
      // Optional write-in fields (not read by the scanner).
      if (c.showName) ...[
        _at(22, 38, pw.Text('Name', style: const pw.TextStyle(fontSize: 8))),
        _line(32, 41.5, c.showDate ? 104 : 156),
      ],
      if (c.showDate) ...[
        _at(c.showName ? 142 : 22, 38, pw.Text('Date', style: const pw.TextStyle(fontSize: 8))),
        _line(c.showName ? 151 : 31, 41.5, 37),
      ],
    ];

    // Set / version code row.
    if (c.hasSetCode) {
      children.add(
        _at(
          sheetLayout.setLabelLeft,
          sheetLayout.setRowY - 1.6,
          pw.Text('Set code', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
        ),
      );
      for (var i = 0; i < sheetLayout.setBubbles.length; i++) {
        final b = sheetLayout.setBubbles[i];
        children.add(_bubble(b));
        children.add(_centeredText(b.x, b.y - SheetLayout.pitch, setLabels[i], size: 7, width: 5));
      }
    }

    // ID block.
    if (c.hasIdBlock) {
      children.add(
        _at(
          sheetLayout.idLeft,
          SheetLayout.idLabelY - 2,
          pw.Text('Roll / ID', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
        ),
      );
      for (var d = 0; d < c.idDigits; d++) {
        final x = sheetLayout.idBubbles[d].first.x;
        children.add(
          _at(
            x - SheetLayout.pitch / 2 + 0.3,
            SheetLayout.idWriteBoxY - 1,
            pw.Container(
              width: mm(SheetLayout.pitch - 0.6),
              height: mm(5.2),
              decoration: pw.BoxDecoration(border: pw.Border.all(color: faint, width: 0.5)),
            ),
          ),
        );
        for (final b in sheetLayout.idBubbles[d]) {
          children.add(_bubble(b));
        }
      }
      for (var v = 0; v < 10; v++) {
        children.add(_centeredText(sheetLayout.idLeft - 2.2, sheetLayout.idBubbles[0][v].y, '$v', size: 6, width: 4));
      }
      children.add(
        _at(
          sheetLayout.idRight + 10,
          SheetLayout.idLabelY,
          pw.Container(
            width: mm(188 - sheetLayout.idRight - 10),
            padding: const pw.EdgeInsets.all(6),
            decoration: pw.BoxDecoration(border: pw.Border.all(color: faint, width: 0.5)),
            child: _instructions(),
          ),
        ),
      );
    } else {
      children.add(_at(22, 50, pw.SizedBox(width: mm(166), child: _instructions())));
    }

    // Questions.
    for (var col = 0; col < sheetLayout.columnCount; col++) {
      final first = col * sheetLayout.rowsPerColumn;
      if (first >= c.questionCount) break;
      for (var o = 0; o < c.optionCount; o++) {
        final b = sheetLayout.questionBubbles[first][o];
        children.add(_centeredText(b.x, sheetLayout.optionHeaderY, optionLabels[o], size: 7, width: 5));
      }
    }
    for (var q = 0; q < c.questionCount; q++) {
      final a = sheetLayout.questionLabelAnchors[q];
      children.add(
        _at(
          a.x - 7,
          a.y - 1.25,
          pw.SizedBox(
            width: mm(7),
            child: pw.Text('${q + 1}', textAlign: pw.TextAlign.right, style: const pw.TextStyle(fontSize: 7)),
          ),
        ),
      );
      for (final b in sheetLayout.questionBubbles[q]) {
        children.add(_bubble(b));
      }
    }

    children.add(
      _at(
        22,
        290,
        pw.SizedBox(
          width: mm(166),
          child: pw.Text(
            'OMRCheck · do not fold or staple · keep the four black squares clean',
            textAlign: pw.TextAlign.center,
            style: const pw.TextStyle(fontSize: 6, color: faint),
          ),
        ),
      ),
    );

    return pw.SizedBox(
      width: mm(SheetLayout.pageWidth),
      height: mm(SheetLayout.pageHeight),
      child: pw.Stack(children: children),
    );
  }

  /// Bullet item; the dot is drawn because the built-in PDF font has no bullet glyph.
  pw.Widget _li(String text, pw.TextStyle style) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 1),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Container(
          width: 2.4,
          height: 2.4,
          decoration: const pw.BoxDecoration(shape: pw.BoxShape.circle, color: ink),
        ),
        pw.SizedBox(width: 4),
        pw.Text(text, style: style),
      ],
    ),
  );

  pw.Widget _instructions() {
    const style = pw.TextStyle(fontSize: 7.5);
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('Instructions', style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 3),
        _li('Use a black/blue ball-point pen or a dark (2B) pencil.', style),
        _li('Fill the circle completely. Mark only one answer per question.', style),
        if (sheetLayout.config.hasIdBlock)
          _li('Write your roll in the boxes and fill one circle in each column.', style),
        if (sheetLayout.config.hasSetCode) _li('Fill the circle for the set code on your question paper.', style),
        _li('Do not make any marks near the black corner squares.', style),
        pw.SizedBox(height: 4),
        pw.Row(
          children: [
            pw.Text('Correct: ', style: style),
            pw.Container(
              width: 8,
              height: 8,
              decoration: const pw.BoxDecoration(shape: pw.BoxShape.circle, color: ink),
            ),
            pw.SizedBox(width: 10),
            pw.Text('Wrong: ', style: style),
            pw.Container(
              width: 8,
              height: 8,
              alignment: pw.Alignment.center,
              decoration: pw.BoxDecoration(shape: pw.BoxShape.circle, border: pw.Border.all(width: 0.6)),
              child: pw.Text('x', style: const pw.TextStyle(fontSize: 6)),
            ),
          ],
        ),
      ],
    );
  }
}
