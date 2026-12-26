import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/grading/answer_codes.dart';
import '../../core/omr/sheet_layout.dart';
import '../theme/app_theme.dart';

typedef BubbleTap = void Function({required BubbleKind kind, required int group, required int index});

/// The flattened sheet photo marked the way a teacher would by hand: green
/// rings and ticks, red crosses, and the right answer ringed where it was missed.
/// Pinch to zoom; tap a bubble to change the reading.
class SheetOverlay extends StatelessWidget {
  const SheetOverlay({
    super.key,
    required this.template,
    required this.imageJpg,
    required this.answers,
    required this.idDigits,
    this.setIndex,
    this.answerKey,
    this.flaggedQuestions = const {},
    this.flaggedIdDigits = const {},
    this.markedBubbles = const {},
    this.onTap,
  });

  final SheetTemplate template;
  final Uint8List imageJpg;
  final List<int> answers;
  final List<int?> idDigits;

  /// Set code read or chosen (0–3), null when unknown or absent.
  final int? setIndex;

  /// Key bitmasks for the student's set (answer_codes.dart).
  final List<int>? answerKey;
  final Set<int> flaggedQuestions;
  final Set<int> flaggedIdDigits;

  /// Bubbles the engine considered filled, as (question, option); used to show
  /// which ones caused a "multiple" reading.
  final Set<(int, int)> markedBubbles;
  final BubbleTap? onTap;

  @override
  Widget build(BuildContext context) => InteractiveViewer(
    maxScale: 6,
    child: Center(
      child: AspectRatio(
        aspectRatio: template.pageWidth / template.pageHeight,
        child: LayoutBuilder(
          builder: (context, c) {
            final scale = c.maxWidth / template.pageWidth;
            return GestureDetector(
              onTapUp: onTap == null
                  ? null
                  : (d) {
                      final hit = template.hitTest(MmPoint(d.localPosition.dx / scale, d.localPosition.dy / scale));
                      if (hit != null) onTap!(kind: hit.kind, group: hit.group, index: hit.index);
                    },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.memory(imageJpg, fit: BoxFit.fill, gaplessPlayback: true),
                  CustomPaint(
                    // The photo is always light paper, so the pen colours are
                    // the light ones in both themes.
                    painter: _PenPainter(this, AppColors.light),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _PenPainter extends CustomPainter {
  _PenPainter(this.w, this.c);

  final SheetOverlay w;
  final AppColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final t = w.template;
    final s = size.width / t.pageWidth;
    final r = t.bubbleRadius * s;
    Offset at(MmPoint p) => Offset(p.x * s, p.y * s);
    Paint pen(Color color, [double width = 0.22]) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = r * width;
    void ring(MmPoint p, Color color) => canvas.drawCircle(at(p), r * 1.3, pen(color));
    void dot(MmPoint p, Color color) => canvas.drawCircle(at(p), r, Paint()..color = color.withValues(alpha: 0.45));
    void box(MmPoint a, MmPoint b) => canvas.drawRRect(
      RRect.fromLTRBR(
        at(a).dx - r * 1.7,
        at(a).dy - r * 1.6,
        at(b).dx + r * 1.7,
        at(b).dy + r * 1.6,
        Radius.circular(r),
      ),
      pen(c.ochre, 0.28),
    );
    void tick(Offset o) => canvas.drawPath(
      Path()
        ..moveTo(o.dx - r * 0.6, o.dy)
        ..lineTo(o.dx - r * 0.15, o.dy + r * 0.5)
        ..lineTo(o.dx + r * 0.7, o.dy - r * 0.6),
      pen(c.correct, 0.26),
    );
    void cross(Offset o) {
      final d = r * 0.5;
      canvas.drawLine(o + Offset(-d, -d), o + Offset(d, d), pen(c.redPen, 0.26));
      canvas.drawLine(o + Offset(d, -d), o + Offset(-d, d), pen(c.redPen, 0.26));
    }

    for (var q = 0; q < t.questionBubbles.length; q++) {
      final row = t.questionBubbles[q];
      final a = q < w.answers.length ? w.answers[q] : answerBlank;
      final key = w.answerKey;
      final k = key == null || q >= key.length ? keyUnset : key[q];
      // Ticks and crosses go in the margin just after the last option.
      final margin = at(row.last) + Offset(r * 2.35, 0);

      if (w.flaggedQuestions.contains(q)) box(row.first, row.last);
      if (a == answerMultiple) {
        for (var o = 0; o < row.length; o++) {
          if (w.markedBubbles.contains((q, o))) dot(row[o], c.ochre);
        }
        if (k > keyUnset) cross(margin);
      } else if (a >= 0 && a < row.length) {
        if (k <= keyUnset) {
          ring(row[a], c.ink);
        } else if (keyAccepts(k, a)) {
          ring(row[a], c.correct);
          tick(margin);
        } else {
          ring(row[a], c.redPen);
          cross(margin);
        }
      }
      if (!keyAccepts(k, a)) {
        for (final o in acceptedOptions(k)) {
          if (o < row.length) ring(row[o], c.correct);
        }
      }
    }

    for (var d = 0; d < t.idBubbles.length; d++) {
      final col = t.idBubbles[d];
      final v = d < w.idDigits.length ? w.idDigits[d] : null;
      if (w.flaggedIdDigits.contains(d) || v == null) box(col.first, col.last);
      if (v != null) ring(col[v], c.ink);
    }

    final set = t.setBubbles;
    if (set.isNotEmpty) {
      final i = w.setIndex;
      i == null ? box(set.first, set.last) : ring(set[i], c.ink);
    }
  }

  @override
  bool shouldRepaint(_PenPainter old) => true;
}
