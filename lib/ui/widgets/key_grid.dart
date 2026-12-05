import 'package:material_ui/material_ui.dart';

import '../../core/grading/answer_codes.dart';
import '../../core/omr/sheet_config.dart';
import '../theme/app_theme.dart';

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
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: keys.length,
      itemExtent: 52,
      itemBuilder: (context, q) => _row(context, q),
    );
  }

  Widget _row(BuildContext context, int q) {
    final t = Theme.of(context);
    final s = context.status;
    final k = keys[q];
    final cancelled = k == keyCancelled;
    return Container(
      decoration: BoxDecoration(
        color: flagged.contains(q) ? s.review.withValues(alpha: 0.10) : null,
        border: Border(bottom: BorderSide(color: t.colorScheme.outlineVariant.withValues(alpha: 0.5))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              '${q + 1}',
              textAlign: TextAlign.right,
              style: t.textTheme.titleSmall?.copyWith(
                color: t.colorScheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 10),
          if (cancelled)
            Expanded(
              child: Text(
                'Cancelled · full marks to everyone',
                style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
              ),
            )
          else ...[
            for (var o = 0; o < optionCount; o++) _option(context, q, o),
            const Spacer(),
          ],
          IconButton(
            tooltip: cancelled ? 'Restore question' : 'Cancel question',
            icon: Icon(cancelled ? Icons.undo : Icons.block, size: 20),
            onPressed: () => onChanged(q, cancelled ? keyUnset : keyCancelled),
          ),
        ],
      ),
    );
  }

  Widget _option(BuildContext context, int q, int o) {
    final t = Theme.of(context);
    final selected = keyAccepts(keys[q], o);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: InkResponse(
        radius: 24,
        onTap: () => onChanged(q, keys[q] <= 0 ? keyOf(o) : keys[q] ^ keyOf(o)),
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? t.colorScheme.primary : Colors.transparent,
            border: Border.all(color: selected ? t.colorScheme.primary : t.colorScheme.outline, width: 1.5),
          ),
          child: Text(
            optionLabels[o],
            style: t.textTheme.labelLarge?.copyWith(
              color: selected ? t.colorScheme.onPrimary : t.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
