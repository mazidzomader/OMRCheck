import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/grading/answer_codes.dart';
import '../../core/omr/sheet_layout.dart';
import '../theme/app_theme.dart';

typedef BubbleTap = void Function({required BubbleKind kind, required int group, required int index});

/// The flattened sheet photo with the engine's reading drawn on top.
/// Pinch to zoom; tap a bubble to change the reading.
class SheetOverlay extends StatelessWidget {
  const SheetOverlay({
    super.key,
    required this.layout,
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

  final SheetLayout layout;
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
  Widget build(BuildContext context) {
    return InteractiveViewer(
      maxScale: 6,
      child: Center(
        child: AspectRatio(
          aspectRatio: SheetLayout.pageWidth / SheetLayout.pageHeight,
          child: LayoutBuilder(
            builder: (context, c) {
              final scale = c.maxWidth / SheetLayout.pageWidth;
              return GestureDetector(
                onTapUp: onTap == null
                    ? null
                    : (d) {
                        final hit = layout.hitTest(MmPoint(d.localPosition.dx / scale, d.localPosition.dy / scale));
                        if (hit != null) onTap!(kind: hit.kind, group: hit.group, index: hit.index);
                      },
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.memory(imageJpg, fit: BoxFit.fill, gaplessPlayback: true),
                    CustomPaint(
                      painter: _OverlayPainter(
                        layout: layout,
                        answers: answers,
                        idDigits: idDigits,
                        setIndex: setIndex,
                        answerKey: answerKey,
                        flaggedQuestions: flaggedQuestions,
                        flaggedIdDigits: flaggedIdDigits,
                        markedBubbles: markedBubbles,
                        colors: context.status,
                        primary: Theme.of(context).colorScheme.primary,
                      ),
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
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter({
    required this.layout,
    required this.answers,
    required this.idDigits,
    required this.setIndex,
    required this.answerKey,
    required this.flaggedQuestions,
    required this.flaggedIdDigits,
    required this.markedBubbles,
    required this.colors,
    required this.primary,
  });

  final SheetLayout layout;
  final List<int> answers;
  final List<int?> idDigits;
  final int? setIndex;
  final List<int>? answerKey;
  final Set<int> flaggedQuestions;
  final Set<int> flaggedIdDigits;
  final Set<(int, int)> markedBubbles;
  final StatusColors colors;
  final Color primary;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / SheetLayout.pageWidth;
    final r = SheetLayout.bubbleRadius * s;
    Offset at(MmPoint p) => Offset(p.x * s, p.y * s);
    Paint fill(Color c) => Paint()..color = c.withValues(alpha: 0.55);
    Paint ring(Color c, [double w = 2]) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;

    for (var q = 0; q < layout.questionBubbles.length; q++) {
      final row = layout.questionBubbles[q];
      final a = q < answers.length ? answers[q] : answerBlank;
      final k = answerKey == null || q >= answerKey!.length ? keyUnset : answerKey![q];

      if (flaggedQuestions.contains(q)) {
        final left = row.first, right = row.last;
        canvas.drawRRect(
          RRect.fromLTRBR(
            at(left).dx - r * 1.6,
            at(left).dy - r * 1.5,
            at(right).dx + r * 1.6,
            at(right).dy + r * 1.5,
            Radius.circular(r),
          ),
          ring(colors.review, 2.5),
        );
      }
      if (a == answerMultiple) {
        for (var o = 0; o < row.length; o++) {
          if (markedBubbles.contains((q, o))) canvas.drawCircle(at(row[o]), r, fill(colors.review));
        }
      } else if (a >= 0 && a < row.length) {
        final c = k <= keyUnset ? primary : (keyAccepts(k, a) ? colors.correct : colors.wrong);
        canvas.drawCircle(at(row[a]), r, fill(c));
        canvas.drawCircle(at(row[a]), r * 1.25, ring(c));
      }
      // Show the correct answer(s) where the student didn't mark them.
      if (!keyAccepts(k, a)) {
        for (final o in acceptedOptions(k)) {
          if (o < row.length) canvas.drawCircle(at(row[o]), r * 1.25, ring(colors.correct, 2));
        }
      }
    }

    for (var d = 0; d < layout.idBubbles.length; d++) {
      final col = layout.idBubbles[d];
      final v = d < idDigits.length ? idDigits[d] : null;
      if (flaggedIdDigits.contains(d) || v == null) {
        canvas.drawRRect(
          RRect.fromLTRBR(
            at(col.first).dx - r * 1.5,
            at(col.first).dy - r * 1.6,
            at(col.last).dx + r * 1.5,
            at(col.last).dy + r * 1.6,
            Radius.circular(r),
          ),
          ring(colors.review, 2.5),
        );
      }
      if (v != null) {
        canvas.drawCircle(at(col[v]), r, fill(primary));
        canvas.drawCircle(at(col[v]), r * 1.25, ring(primary));
      }
    }
    _paintSet(canvas, s, r);
  }

  void _paintSet(Canvas canvas, double s, double r) {
    final bubbles = layout.setBubbles;
    if (bubbles.isEmpty) return;
    Offset at(MmPoint p) => Offset(p.x * s, p.y * s);
    final c = setIndex == null ? colors.review : primary;
    if (setIndex == null) {
      canvas.drawRRect(
        RRect.fromLTRBR(
          at(bubbles.first).dx - r * 1.6,
          at(bubbles.first).dy - r * 1.5,
          at(bubbles.last).dx + r * 1.6,
          at(bubbles.last).dy + r * 1.5,
          Radius.circular(r),
        ),
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    } else if (setIndex! < bubbles.length) {
      canvas.drawCircle(at(bubbles[setIndex!]), r, Paint()..color = c.withValues(alpha: 0.55));
    }
  }

  @override
  bool shouldRepaint(_OverlayPainter old) => true;
}
