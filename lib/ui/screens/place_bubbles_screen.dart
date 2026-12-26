import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/omr/image_ops.dart';
import '../../core/omr/sheet_builder.dart';
import '../../core/omr/sheet_config.dart';
import '../../core/omr/sheet_layout.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/sheet_bubbles.dart';
import 'page_corners_screen.dart';

/// Second step of adding a sheet the app didn't print: the teacher says where
/// the questions, roll number and set code are. Pops with the [SheetTemplate].
class PlaceBubblesScreen extends StatefulWidget {
  const PlaceBubblesScreen({super.key, required this.page});
  final FlatPage page;

  @override
  State<PlaceBubblesScreen> createState() => _PlaceBubblesScreenState();
}

class _PlaceBubblesScreenState extends State<PlaceBubblesScreen> {
  final _view = TransformationController();
  final List<BubbleBlock> _blocks = [];
  int _selected = -1;
  final _selectedRow = GlobalKey();

  /// The corner being dragged: true for the last bubble.
  bool? _dragging;

  /// Raised by every change, so a late answer for an old position is dropped.
  int _change = 0;

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  Iterable<BubbleBlock> get _questionBlocks => _blocks.where((b) => b.kind == BlockKind.questions);
  int get _questions => _questionBlocks.fold(0, (n, b) => n + b.rows);
  int? get _options => _questionBlocks.isEmpty ? null : _questionBlocks.first.cols;
  bool _has(BlockKind k) => _blocks.any((b) => b.kind == k);

  /// Number of the first question in block [i].
  int _firstQuestion(int i) =>
      1 + _blocks.take(i).where((b) => b.kind == BlockKind.questions).fold(0, (n, b) => n + b.rows);

  String _title(int i) {
    final b = _blocks[i], l = context.l;
    return switch (b.kind) {
      BlockKind.questions => l.blockQuestionsLine(_firstQuestion(i), _firstQuestion(i) + b.rows - 1),
      BlockKind.roll => l.blockRollLine(b.cols),
      BlockKind.set => l.setCode,
    };
  }

  Future<void> _add() async {
    final l = context.l;
    final kind = await showModalBottomSheet<BlockKind>(
      context: context,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_questions < SheetLayout.absoluteMaxQuestions)
                ChoiceTile(
                  icon: Symbols.checklist,
                  title: l.blockQuestions,
                  subtitle: l.blockQuestionsHelp,
                  onTap: () => Navigator.pop(context, BlockKind.questions),
                ),
              if (!_has(BlockKind.roll))
                ChoiceTile(icon: Symbols.pin, title: l.blockRoll, onTap: () => Navigator.pop(context, BlockKind.roll)),
              if (!_has(BlockKind.set))
                ChoiceTile(icon: Symbols.abc, title: l.setCodeAtoD, onTap: () => Navigator.pop(context, BlockKind.set)),
            ],
          ),
        ),
      ),
    );
    if (kind == null || !mounted) return;
    var size = (rows: 1, cols: SheetConfig.setCount, firstDigit: 0);
    if (kind != BlockKind.set) {
      final chosen = await showDialog<_BlockSize>(
        context: context,
        builder: (_) => _BlockDialog(
          kind: kind,
          maxQuestions: SheetLayout.absoluteMaxQuestions - _questions,
          options: _options,
          likeLast: _questionBlocks.isEmpty ? null : _questionBlocks.last.rows,
        ),
      );
      if (chosen == null || !mounted) return;
      size = chosen;
    }
    setState(() {
      _change++;
      _blocks.add(_start(kind, size));
      _selected = _blocks.length - 1;
    });
    // Its status line stays in view while it is being placed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _selectedRow.currentContext;
      if (row != null) Scrollable.ensureVisible(row, alignment: 1);
    });
  }

  /// A first position to drag from: beside the last column of questions, or
  /// the middle of the page.
  BubbleBlock _start(BlockKind kind, _BlockSize size) {
    final w = widget.page.width, h = widget.page.height;
    final empty = BubbleBlock(
      kind: kind,
      rows: size.rows,
      cols: size.cols,
      firstDigit: size.firstDigit,
      topLeft: const MmPoint(0, 0),
      topRight: const MmPoint(0, 0),
      bottomLeft: const MmPoint(0, 0),
    );
    MmPoint inside(double x, double y) => MmPoint(x.clamp(4, w - 4), y.clamp(4, h - 4));
    if (kind == BlockKind.questions && _questionBlocks.isNotEmpty) {
      final last = _questionBlocks.last;
      final dx = (last.topRight.x - last.topLeft.x) * 1.9;
      final dy = last.rows > 1 ? (last.bottomLeft.y - last.topLeft.y) / (last.rows - 1) * (size.rows - 1) : 0;
      if (last.topRight.x + dx < w) {
        return empty.between(
          inside(last.topLeft.x + dx, last.topLeft.y),
          inside(last.topRight.x + dx, last.topLeft.y + dy),
        );
      }
    }
    final bw = (size.cols - 1) * 7.0, bh = (size.rows - 1) * 6.0;
    return empty.between(inside((w - bw) / 2, (h - bh) / 2), inside((w + bw) / 2, (h + bh) / 2));
  }

  void _drag(bool last, Offset mm) {
    final b = _blocks[_selected];
    final a = b.topLeft, z = b.bottomRight;
    MmPoint moved(MmPoint p) =>
        MmPoint((p.x + mm.dx).clamp(0, widget.page.width), (p.y + mm.dy).clamp(0, widget.page.height));
    setState(() {
      _change++;
      _blocks[_selected] = last ? b.between(a, moved(z)) : b.between(moved(a), z);
    });
  }

  static BubbleBlock? _snap((GrayImage, BubbleBlock) job) => snapToCircles(job.$1, SheetPicture.scale, job.$2);

  Future<void> _dropped() async {
    setState(() => _dragging = null);
    final index = _selected, change = ++_change;
    final found = await compute(_snap, (widget.page.image, _blocks[index]));
    if (!mounted || change != _change || found == null) return;
    HapticFeedback.selectionClick();
    setState(() => _blocks[index] = found);
  }

  void _remove(int i) => setState(() {
    _change++;
    _blocks.removeAt(i);
    _selected = _blocks.length - 1;
  });

  Future<void> _save() async {
    final l = context.l;
    if (_blocks.any((b) => !b.snapped)) {
      final go = await confirm(context, title: l.notLinedUpTitle, body: l.notLinedUpBody, action: l.save);
      if (!go || !mounted) return;
    }
    final name = await showDialog<String>(context: context, builder: (_) => const _NameDialog());
    if (name == null || !mounted) return;
    Navigator.of(context).pop(
      buildTemplate(
        name: name,
        sheetJpg: widget.page.jpg,
        width: widget.page.width,
        height: widget.page.height,
        blocks: _blocks,
      ),
    );
  }

  Future<void> _leave() async {
    final l = context.l;
    final go = await confirm(context, title: l.discardSheetTitle, body: l.discardSheetBody, action: l.leave);
    if (go && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final selected = _selected >= 0 ? _blocks[_selected] : null;
    return PopScope(
      canPop: _blocks.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l.placeBubbles)),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 0, AppTheme.gutter, 12),
              child: Text(selected == null ? l.placeHelpStart : l.placeHelpDrag, style: context.text.bodyMedium),
            ),
            Expanded(flex: 3, child: _sheet(context)),
            const Divider(),
            if (_blocks.isNotEmpty)
              Flexible(
                child: SingleChildScrollView(
                  child: Column(children: [for (var i = 0; i < _blocks.length; i++) _row(context, i)]),
                ),
              ),
          ],
        ),
        bottomNavigationBar: BottomBar(
          child: Row(
            children: [
              Expanded(
                child: _questions > 0
                    ? OutlinedButton(onPressed: _add, child: Text(l.addBubbles))
                    : FilledButton(onPressed: _add, child: Text(l.addBubbles)),
              ),
              if (_questions > 0) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(onPressed: _save, child: Text(l.saveSheet)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, int i) {
    final l = context.l, b = _blocks[i], c = context.colors;
    return ListTile(
      key: i == _selected ? _selectedRow : null,
      contentPadding: const EdgeInsets.only(left: AppTheme.gutter, right: 8),
      selected: i == _selected,
      title: Text(_title(i)),
      subtitle: Text(
        b.snapped ? l.placeSnapped : l.placeNotSnapped,
        style: context.text.bodySmall?.copyWith(color: b.snapped ? c.correct : c.ochre),
      ),
      leading: Icon(b.snapped ? Symbols.check : Symbols.flag, color: b.snapped ? c.correct : c.ochre),
      trailing: IconButton(tooltip: l.remove, icon: const Icon(Symbols.close, size: 20), onPressed: () => _remove(i)),
      onTap: () => setState(() => _selected = i),
    );
  }

  Widget _sheet(BuildContext context) {
    final page = widget.page, l = context.l;
    return ClipRect(
      child: InteractiveViewer(
        transformationController: _view,
        maxScale: 8,
        child: Center(
          child: AspectRatio(
            aspectRatio: page.width / page.height,
            child: LayoutBuilder(
              builder: (context, c) => ListenableBuilder(
                listenable: _view,
                builder: (context, _) {
                  final s = c.maxWidth / page.width;
                  final zoom = _view.value.getMaxScaleOnAxis();
                  final b = _selected >= 0 ? _blocks[_selected] : null;
                  Offset at(MmPoint p) => Offset(p.x * s, p.y * s);
                  DragRing ring(bool last, MmPoint p) => DragRing(
                    at: at(p),
                    label: last ? l.lastBubble : l.firstBubble,
                    scale: zoom,
                    onStart: () => setState(() => _dragging = last),
                    onMove: (d) => _drag(last, d / s),
                    onEnd: _dropped,
                  );
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: Image.memory(
                          page.jpg,
                          fit: BoxFit.fill,
                          gaplessPlayback: true,
                          excludeFromSemantics: true,
                        ),
                      ),
                      Positioned.fill(child: CustomPaint(painter: _painter())),
                      if (b != null) ...[ring(false, b.topLeft), ring(true, b.bottomRight)],
                      if (b != null && _dragging != null)
                        DragMagnifier(at: at(_dragging! ? b.bottomRight : b.topLeft), area: c.biggest, scale: zoom),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  SheetBubblesPainter _painter() {
    const c = AppColors.light;
    MmPoint before(BubbleBlock b, int row) => MmPoint(b.at(row, 0).x - b.radius - 1, b.at(row, 0).y);
    return SheetBubblesPainter(
      pageWidth: widget.page.width,
      groups: [
        for (final b in _blocks)
          (
            at: [
              for (var r = 0; r < b.rows; r++)
                for (var k = 0; k < b.cols; k++) b.at(r, k),
            ],
            radius: b.radius,
            color: b.snapped ? c.correct : c.ochre,
          ),
      ],
      numbers: [
        for (final (i, b) in _blocks.indexed)
          if (b.kind == BlockKind.questions) ...[
            (at: before(b, 0), text: '${_firstQuestion(i)}'),
            if (b.rows > 1) (at: before(b, b.rows - 1), text: '${_firstQuestion(i) + b.rows - 1}'),
          ] else if (b.kind == BlockKind.roll) ...[
            (at: before(b, 0), text: '${b.firstDigit}'),
            (at: before(b, 9), text: '${(b.firstDigit + 9) % 10}'),
          ],
      ],
    );
  }
}

typedef _BlockSize = ({int rows, int cols, int firstDigit});

/// How many bubbles a block has.
class _BlockDialog extends StatefulWidget {
  const _BlockDialog({required this.kind, required this.maxQuestions, this.options, this.likeLast});
  final BlockKind kind;
  final int maxQuestions;

  /// Options per question, once the first column has set it for the sheet.
  final int? options;
  final int? likeLast;

  @override
  State<_BlockDialog> createState() => _BlockDialogState();
}

class _BlockDialogState extends State<_BlockDialog> {
  late final _rows = TextEditingController(text: '${(widget.likeLast ?? 20).clamp(1, widget.maxQuestions)}');
  late int _options = widget.options ?? 4;
  int _digits = 6;
  int _firstDigit = 0;

  bool get _isRoll => widget.kind == BlockKind.roll;
  int get _count => int.tryParse(_rows.text) ?? 0;
  bool get _valid => _isRoll || (_count >= 1 && _count <= widget.maxQuestions);

  @override
  void dispose() {
    _rows.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AlertDialog(
      title: Text(_isRoll ? l.blockRoll : l.blockQuestions),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _isRoll
              ? [
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    initialValue: _digits,
                    isExpanded: true,
                    style: context.text.bodyLarge,
                    decoration: InputDecoration(labelText: l.rollDigits),
                    items: [
                      for (var d = 1; d <= SheetConfig.maxIdDigits; d++)
                        DropdownMenuItem(value: d, child: Text(l.nDigits(d))),
                    ],
                    onChanged: (v) => setState(() => _digits = v ?? _digits),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    initialValue: _firstDigit,
                    isExpanded: true,
                    style: context.text.bodyLarge,
                    decoration: InputDecoration(labelText: l.firstRow),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('0 (0–9)')),
                      DropdownMenuItem(value: 1, child: Text('1 (1–9, 0)')),
                    ],
                    onChanged: (v) => setState(() => _firstDigit = v ?? _firstDigit),
                  ),
                ]
              : [
                  const SizedBox(height: 8),
                  TextField(
                    controller: _rows,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                    decoration: InputDecoration(
                      labelText: l.questionsInColumn,
                      errorText: _valid ? null : l.errRange(1, widget.maxQuestions),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (widget.options == null) ...[
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      initialValue: _options,
                      isExpanded: true,
                      style: context.text.bodyLarge,
                      decoration: InputDecoration(labelText: l.optionsPerQuestion),
                      items: [
                        for (var o = SheetConfig.minOptions; o <= SheetConfig.maxOptions; o++)
                          DropdownMenuItem(value: o, child: Text('$o (A–${optionLabels[o - 1]})')),
                      ],
                      onChanged: (v) => setState(() => _options = v ?? _options),
                    ),
                  ],
                ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: !_valid
              ? null
              : () => Navigator.pop<_BlockSize>(
                  context,
                  _isRoll
                      ? (rows: 10, cols: _digits, firstDigit: _firstDigit)
                      : (rows: _count, cols: _options, firstDigit: 0),
                ),
          child: Text(l.add),
        ),
      ],
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog();

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l, name = _name.text.trim();
    return AlertDialog(
      title: Text(l.sheetName),
      content: TextField(
        controller: _name,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: l.sheetNameHint),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(onPressed: name.isEmpty ? null : () => Navigator.pop(context, name), child: Text(l.save)),
      ],
    );
  }
}
