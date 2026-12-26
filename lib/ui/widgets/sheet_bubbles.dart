import 'package:material_ui/material_ui.dart';

import '../../core/omr/sheet_layout.dart';
import '../theme/app_theme.dart';

/// Rings drawn over the bubbles of a sheet the app didn't print, with the
/// first and last question of each column numbered, so the teacher can see
/// that the layout matches.
class SheetBubblesPainter extends CustomPainter {
  SheetBubblesPainter({required this.groups, required this.pageWidth, this.numbers = const []});

  final List<({Iterable<MmPoint> at, double radius, Color color})> groups;
  final List<({MmPoint at, String text})> numbers;
  final double pageWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / pageWidth;
    for (final g in groups) {
      final pen = Paint()
        ..color = g.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5 * s;
      for (final p in g.at) {
        canvas.drawCircle(Offset(p.x * s, p.y * s), (g.radius + 0.35) * s, pen);
      }
    }
    for (final n in numbers) {
      final text = TextPainter(
        text: TextSpan(
          text: n.text,
          style: TextStyle(
            fontFamily: AppTheme.sans,
            fontSize: 3.6 * s,
            fontWeight: FontWeight.w600,
            color: AppColors.light.ink,
            backgroundColor: AppColors.printedPaper,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(n.at.x * s - text.width, n.at.y * s - text.height / 2));
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(SheetBubblesPainter old) => true;
}

/// The blank sheet of [template] with its bubbles ringed.
class PrintedSheetPreview extends StatelessWidget {
  const PrintedSheetPreview(this.template, {super.key});
  final SheetTemplate template;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(border: Border.all(color: context.colors.rule)),
    child: AspectRatio(
      aspectRatio: template.pageWidth / template.pageHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(template.picture!.jpg, fit: BoxFit.fill, gaplessPlayback: true, excludeFromSemantics: true),
          CustomPaint(
            painter: SheetBubblesPainter(
              pageWidth: template.pageWidth,
              groups: [(at: template.allBubbles, radius: template.bubbleRadius, color: AppColors.light.correct)],
            ),
          ),
        ],
      ),
    ),
  );
}
