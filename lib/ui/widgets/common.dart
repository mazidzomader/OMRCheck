import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

extension L10nX on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this);
}

/// One serif line, one sentence of help and one action, left-aligned.
class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key, required this.title, required this.message, this.action});

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 40, AppTheme.gutter, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: context.text.titleLarge),
          const SizedBox(height: 8),
          Text(message, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

/// Serif heading that starts a section, with an optional action on the right.
class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.text, {
    super.key,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(AppTheme.gutter, 28, AppTheme.gutter, 8),
  });

  final String text;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: TitleAndAction(
      title: Semantics(header: true, child: Text(text, style: context.text.titleMedium)),
      action: trailing,
    ),
  );
}

/// A heading with a button at the end of the line, or below it when text is large.
class TitleAndAction extends StatelessWidget {
  const TitleAndAction({super.key, required this.title, this.action});
  final Widget title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => largeText(context)
      ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [title, ?action])
      : Row(
          children: [
            Expanded(child: title),
            ?action,
          ],
        );
}

/// The screen's main action, fixed at the bottom above a hairline.
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.paper,
      border: Border(top: BorderSide(color: context.colors.rule)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 12, AppTheme.gutter, 12), child: child),
    ),
  );
}

/// A serif number over its label. Numbers are the hero of every screen.
class Figure extends StatelessWidget {
  const Figure({super.key, required this.value, required this.label, this.color});

  final String value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: context.text.headlineSmall?.copyWith(color: color)),
        Text(label, style: context.text.labelMedium),
      ],
    ),
  );
}

/// A row of [Figure]s that wraps instead of shrinking when text is large.
class FigureRow extends StatelessWidget {
  const FigureRow(this.figures, {super.key});
  final List<Figure> figures;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 24, runSpacing: 12, children: figures);
}

/// "✓ 32 correct   ✕ 5 wrong   – 3 blank": glyph and word, never colour alone.
class OutcomeLine extends StatelessWidget {
  const OutcomeLine({super.key, required this.correct, required this.wrong, required this.blank});

  final int correct;
  final int wrong;
  final int blank;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget item(IconData icon, Color color, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 4),
        Text(text, style: context.text.bodyMedium),
      ],
    );
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        item(Symbols.check, c.correct, context.l.nCorrect(correct)),
        item(Symbols.close, c.redPen, context.l.nWrong(wrong)),
        item(Symbols.remove, c.graphite, context.l.nBlank(blank)),
      ],
    );
  }
}

/// A calm ochre line for something the teacher should look at.
class CheckNote extends StatelessWidget {
  const CheckNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 1),
        child: Icon(Symbols.flag, size: 18, color: context.colors.ochre),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(text, style: context.text.bodySmall?.copyWith(color: context.colors.ochre)),
      ),
    ],
  );
}

/// Room below the last line of a list on screens without a bottom bar, so it
/// can scroll clear of the phone's gesture bar.
double listEnd(BuildContext context) => 24 + MediaQuery.paddingOf(context).bottom;

/// With large text, things that normally sit side by side go under each other.
bool largeText(BuildContext context) => MediaQuery.textScalerOf(context).scale(10) > 13.5;

/// One line of a register: text on the left, marks on the right, hairline below.
class RegisterRow extends StatelessWidget {
  const RegisterRow({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.trailingNote,
    this.note,
    this.leading,
    this.serifTitle = false,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? trailing;
  final String? trailingNote;

  /// At most one status line per row.
  final Widget? note;
  final Widget? leading;
  final bool serifTitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final marks = trailing == null
        ? null
        : Column(
            crossAxisAlignment: largeText(context) ? CrossAxisAlignment.start : CrossAxisAlignment.end,
            children: [
              Text(trailing!, style: t.titleSmall),
              if (trailingNote != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(trailingNote!, style: t.bodySmall),
                ),
            ],
          );
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter, vertical: 12),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.colors.rule)),
        ),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 16)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title, style: serifTitle ? t.titleMedium : t.titleSmall),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(subtitle!, style: t.bodySmall),
                    ),
                  if (note != null) Padding(padding: const EdgeInsets.only(top: 4), child: note),
                  if (marks != null && largeText(context))
                    Padding(padding: const EdgeInsets.only(top: 4), child: marks),
                ],
              ),
            ),
            if (marks != null && !largeText(context)) ...[const SizedBox(width: 16), marks],
          ],
        ),
      ),
    );
  }
}

/// An item in a bottom sheet of choices.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({super.key, required this.icon, required this.title, this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle!),
    onTap: onTap,
  );
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Asks before doing something. Returns true only when the teacher agrees.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  String? body,
  required String action,
  bool destructive = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l.cancel)),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: context.colors.redPen, foregroundColor: context.colors.onInk)
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Tells the teacher something that needs reading, with a single button.
Future<void> inform(BuildContext context, {required String title, required String body}) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(title),
    content: SingleChildScrollView(child: Text(body)),
    actions: [FilledButton(onPressed: () => Navigator.pop(context), child: Text(context.l.ok))],
  ),
);

Future<T?> push<T>(BuildContext context, Widget screen) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => screen));
