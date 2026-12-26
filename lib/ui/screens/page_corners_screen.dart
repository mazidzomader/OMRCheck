import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/omr/homography.dart';
import '../../core/omr/image_ops.dart';
import '../../core/omr/sheet_builder.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// A blank sheet laid flat: its picture and its size in mm.
class FlatPage {
  const FlatPage(this.image, this.jpg, this.width, this.height);
  final GrayImage image;
  final Uint8List jpg;
  final double width;
  final double height;
}

/// A photo ready for marking out the page, with a first guess at its corners.
class PagePhoto {
  const PagePhoto(this.image, this.jpg, this.corners);
  final GrayImage image;
  final Uint8List jpg;

  /// Clockwise from the top left of the page, in pixels of [image].
  final List<Vec2> corners;

  /// For `compute()`.
  static PagePhoto prepare(GrayImage g) => PagePhoto(g, encodeSheet(g), guessPageCorners(g));

  static PagePhoto turned(PagePhoto p) {
    final from = p.image, to = GrayImage(from.height, from.width);
    for (var y = 0; y < to.height; y++) {
      for (var x = 0; x < to.width; x++) {
        to.data[y * to.width + x] = from.data[(from.height - 1 - x) * from.width + y];
      }
    }
    Vec2 turn(Vec2 c) => Vec2(from.height - c.y, c.x);
    // The corner that was at the bottom left is now at the top left.
    return PagePhoto(to, encodeSheet(to), [for (var i = 0; i < 4; i++) turn(p.corners[(i + 3) % 4])]);
  }
}

/// First step of adding a sheet the app didn't print: the teacher checks where
/// the page's corners are. Pops with a [FlatPage].
class PageCornersScreen extends StatefulWidget {
  const PageCornersScreen({super.key, required this.photo});
  final PagePhoto photo;

  @override
  State<PageCornersScreen> createState() => _PageCornersScreenState();
}

class _PageCornersScreenState extends State<PageCornersScreen> {
  late PagePhoto _photo = widget.photo;
  late List<Vec2> _corners = [...widget.photo.corners];
  late PaperSize _paper = _guessPaper();
  int? _dragging;
  bool _busy = false;

  double _side(int i) => math.sqrt((_corners[i] - _corners[(i + 1) % 4]).lengthSquared);
  double get _across => _side(0) + _side(2);
  double get _down => _side(1) + _side(3);
  bool get _landscape => _across > _down;

  /// Letter paper is squatter and legal paper longer than A4; the photo's tilt
  /// blurs the difference, so A4 unless it is clearly something else.
  PaperSize _guessPaper() {
    final long = math.max(_across, _down) / math.max(1, math.min(_across, _down));
    return long > 1.55 ? PaperSize.legal : PaperSize.a4;
  }

  Future<void> _turn() async {
    setState(() => _busy = true);
    final p = await compute(PagePhoto.turned, PagePhoto(_photo.image, _photo.jpg, _corners));
    if (!mounted) return;
    setState(() {
      _photo = p;
      _corners = [...p.corners];
      _busy = false;
    });
  }

  static FlatPage _flatten((GrayImage, List<Vec2>, double, double) job) {
    final (photo, corners, w, h) = job;
    final flat = flattenPage(photo, corners, w, h);
    return FlatPage(flat, encodeSheet(flat), w, h);
  }

  Future<void> _continue() async {
    setState(() => _busy = true);
    final (w, h) = _landscape ? (_paper.height, _paper.width) : (_paper.width, _paper.height);
    try {
      final page = await compute(_flatten, (_photo.image, _corners, w, h));
      if (mounted) Navigator.of(context).pop(page);
    } catch (_) {
      // Three corners in a line: there is no page to flatten.
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(context, context.l.pageCornersHelp);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final image = _photo.image;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.pageCorners),
        actions: [
          IconButton(
            tooltip: l.turnPicture,
            onPressed: _busy ? null : _turn,
            icon: const Icon(Symbols.rotate_90_degrees_cw),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 0, AppTheme.gutter, 12),
            child: Text(l.pageCornersHelp, style: context.text.bodyMedium),
          ),
          Expanded(
            child: Padding(
              // Room for a ring that sits on the very edge of the photo.
              padding: const EdgeInsets.all(DragRing.reach / 2),
              child: Center(
                child: AspectRatio(
                  aspectRatio: image.width / image.height,
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final scale = c.maxWidth / image.width;
                      Offset at(int i) => Offset(_corners[i].x * scale, _corners[i].y * scale);
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: Image.memory(
                              _photo.jpg,
                              fit: BoxFit.fill,
                              gaplessPlayback: true,
                              excludeFromSemantics: true,
                            ),
                          ),
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _OutlinePainter([for (var i = 0; i < 4; i++) at(i)], AppColors.light.correct),
                            ),
                          ),
                          for (var i = 0; i < 4; i++)
                            DragRing(
                              at: at(i),
                              label: l.cornerN(i + 1),
                              onStart: () => setState(() => _dragging = i),
                              onMove: (d) => setState(() {
                                final p = _corners[i];
                                _corners[i] = Vec2(
                                  (p.x + d.dx / scale).clamp(0, image.width.toDouble()),
                                  (p.y + d.dy / scale).clamp(0, image.height.toDouble()),
                                );
                              }),
                              onEnd: () => setState(() => _dragging = null),
                            ),
                          if (_dragging != null) DragMagnifier(at: at(_dragging!), area: c.biggest),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 12, AppTheme.gutter, 16),
            child: DropdownButtonFormField<PaperSize>(
              initialValue: _paper,
              isExpanded: true,
              style: context.text.bodyLarge,
              decoration: InputDecoration(labelText: l.paperSize),
              items: const [
                DropdownMenuItem(value: PaperSize.a4, child: Text('A4')),
                DropdownMenuItem(value: PaperSize.letter, child: Text('Letter')),
                DropdownMenuItem(value: PaperSize.legal, child: Text('Legal')),
              ],
              onChanged: (v) => setState(() => _paper = v ?? _paper),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        child: FilledButton(onPressed: _busy ? null : _continue, child: Text(l.continueLabel)),
      ),
    );
  }
}

class _OutlinePainter extends CustomPainter {
  _OutlinePainter(this.points, this.color);
  final List<Offset> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()..addPolygon(points, true),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2,
  );

  @override
  bool shouldRepaint(_OutlinePainter old) => true;
}

/// A ring to drag onto something in a picture. The middle stays open so the
/// thing under it can be seen.
class DragRing extends StatelessWidget {
  const DragRing({
    super.key,
    required this.at,
    required this.label,
    required this.onStart,
    required this.onMove,
    required this.onEnd,
    this.scale = 1,
  });

  /// Size of the area that reacts to touch.
  static const double reach = 56;

  final Offset at;
  final String label;
  final VoidCallback onStart;
  final ValueChanged<Offset> onMove;
  final VoidCallback onEnd;

  /// Zoom of the picture the ring lies on; the ring itself keeps its size.
  final double scale;

  @override
  Widget build(BuildContext context) {
    final size = reach / scale;
    return Positioned(
      left: at.dx - size / 2,
      top: at.dy - size / 2,
      width: size,
      height: size,
      child: Semantics(
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          // The ring stays under the finger from the first touch.
          dragStartBehavior: DragStartBehavior.down,
          onPanStart: (_) => onStart(),
          onPanUpdate: (d) => onMove(d.delta),
          onPanEnd: (_) => onEnd(),
          onPanCancel: onEnd,
          child: CustomPaint(painter: _RingPainter(scale)),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.scale);
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    Paint pen(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width / scale;
    // White under ink, to show on paper and on a dark desk alike.
    canvas
      ..drawCircle(c, 14 / scale, pen(AppColors.printedPaper, 6))
      ..drawCircle(c, 14 / scale, pen(AppColors.light.ink, 3));
    final tick = pen(AppColors.light.redPen, 1.5);
    canvas
      ..drawLine(c - Offset(5 / scale, 0), c + Offset(5 / scale, 0), tick)
      ..drawLine(c - Offset(0, 5 / scale), c + Offset(0, 5 / scale), tick);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.scale != scale;
}

/// Enlarges what is under the finger while a ring is dragged.
class DragMagnifier extends StatelessWidget {
  const DragMagnifier({super.key, required this.at, required this.area, this.scale = 1});

  final Offset at;
  final Size area;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final size = 112 / scale, gap = 84 / scale;
    // Above the finger, or below it near the top edge.
    final dy = at.dy - gap - size / 2 < 0 ? gap : -gap;
    final centre = Offset(at.dx.clamp(size / 2, math.max(size / 2, area.width - size / 2)), at.dy + dy);
    return Positioned(
      left: centre.dx - size / 2,
      top: centre.dy - size / 2,
      child: IgnorePointer(
        child: RawMagnifier(
          size: Size.square(size),
          magnificationScale: 2,
          focalPointOffset: at - centre,
          decoration: MagnifierDecoration(
            shape: CircleBorder(
              side: BorderSide(color: AppColors.light.ink, width: 2 / scale),
            ),
          ),
        ),
      ),
    );
  }
}
