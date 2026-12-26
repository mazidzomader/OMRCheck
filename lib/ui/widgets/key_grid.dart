import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/grading/answer_codes.dart';
import '../theme/app_theme.dart';
import 'bubble_row.dart';
import 'common.dart';

/// Answer-key editor: one row per question. Tap options to accept them (more
/// than one may be accepted); the end button cancels the question so everyone
/// gets the marks.
class KeyGrid extends StatelessWidget {
  const KeyGrid({
    super.key,
    required this.optionCount,
    required this.keys,
    required this.onChanged,
    this.flagged = const {},
  });

  final int optionCount;

  /// Bitmask entries, see answer_codes.dart.
  final List<int> keys;
  final void Function(int question, int key) onChanged;
  final Set<int> flagged;

  @override
  Widget build(BuildContext context) => Column(children: [for (var q = 0; q < keys.length; q++) _row(context, q)]);

  Widget _row(BuildContext context, int q) {
    final k = keys[q];
    final cancelled = k == keyCancelled;
    return BubbleRow(
      number: q + 1,
      looks: [for (var o = 0; o < optionCount; o++) keyAccepts(k, o) ? BubbleLook.chosen : BubbleLook.empty],
      replacement: cancelled ? context.l.cancelledRow : null,
      highlight: flagged.contains(q),
      onTap: (o) => onChanged(q, k <= 0 ? keyOf(o) : k ^ keyOf(o)),
      trailing: IconButton(
        tooltip: cancelled ? context.l.restoreQuestion : context.l.cancelQuestion,
        icon: Icon(cancelled ? Symbols.undo : Symbols.block, size: 20, color: context.colors.textMuted),
        onPressed: () => onChanged(q, cancelled ? keyUnset : keyCancelled),
      ),
    );
  }
}
