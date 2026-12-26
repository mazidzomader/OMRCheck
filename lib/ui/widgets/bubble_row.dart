import 'package:material_ui/material_ui.dart';

import '../../core/omr/sheet_config.dart';
import '../theme/app_theme.dart';

/// How one answer bubble is drawn.
enum BubbleLook {
  empty,

  /// Solid ink, like a filled bubble on paper.
  chosen,
  correct,
  wrong,

  /// The right answer the student didn't mark: a green ring.
  missed,
}

/// Question number, option bubbles and a note, laid out like the printed sheet.
class BubbleRow extends StatelessWidget {
  const BubbleRow({
    super.key,
    required this.number,
    required this.looks,
    required this.onTap,
    this.trailing,
    this.replacement,
    this.highlight = false,
  });

  static const double height = 52;

  final int number;
  final List<BubbleLook> looks;
  final void Function(int option)? onTap;

  /// Shown at the right end, at least 56 wide.
  final Widget? trailing;

  /// Text shown instead of the bubbles (a cancelled question).
  final String? replacement;

  /// Marks a row that needs checking.
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: height),
      decoration: BoxDecoration(
        color: highlight ? c.ledger : null,
        border: Border(bottom: BorderSide(color: c.rule)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
      child: Row(
        children: [
          // The letters live inside fixed circles, so their scaling is capped.
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.4,
            child: SizedBox(
              width: 36,
              child: Text('$number', textAlign: TextAlign.right, style: context.text.titleSmall),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: replacement != null
                ? Text(replacement!, style: context.text.bodySmall)
                : Row(
                    children: [
                      for (var o = 0; o < looks.length; o++)
                        Flexible(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 52),
                            child: _Bubble(
                              label: optionLabels[o],
                              question: number,
                              look: looks[o],
                              onTap: onTap == null ? null : () => onTap!(o),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
          if (trailing != null) ConstrainedBox(constraints: const BoxConstraints(minWidth: 48), child: trailing),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.label, required this.question, required this.look, required this.onTap});
  final String label;
  final int question;
  final BubbleLook look;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (fill, border, text) = switch (look) {
      BubbleLook.empty => (Colors.transparent, c.graphite, c.text),
      BubbleLook.chosen => (c.ink, c.ink, c.onInk),
      BubbleLook.correct => (c.correct, c.correct, c.onInk),
      BubbleLook.wrong => (c.redPen, c.redPen, c.onInk),
      BubbleLook.missed => (Colors.transparent, c.correct, c.correct),
    };
    final filled = look == BubbleLook.chosen || look == BubbleLook.correct || look == BubbleLook.wrong;
    return Semantics(
      button: onTap != null,
      selected: filled,
      label: '$question $label',
      excludeSemantics: true,
      child: InkResponse(
        radius: 24,
        onTap: onTap,
        child: SizedBox(
          height: BubbleRow.height - 1,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fill,
                border: Border.all(color: border, width: look == BubbleLook.missed ? 2.5 : 1.2),
              ),
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.4,
                child: Text(label, style: context.text.labelLarge?.copyWith(color: text, height: 1)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
