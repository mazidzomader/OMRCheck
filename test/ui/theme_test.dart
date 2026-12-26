import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omr_check/ui/theme/app_theme.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  // docs/UI_GUIDE.md: text meets WCAG AA (4.5:1) in both themes.
  for (final (name, c) in [('light', AppColors.light), ('dark', AppColors.dark)]) {
    test('text colours are readable: $name', () {
      for (final background in [c.paper, c.sheet, c.ledger]) {
        for (final (what, text) in [
          ('text', c.text),
          ('muted', c.textMuted),
          ('ink', c.ink),
          ('red pen', c.redPen),
          ('ochre', c.ochre),
          ('correct', c.correct),
        ]) {
          expect(contrast(text, background), greaterThanOrEqualTo(4.5), reason: '$what on $background');
        }
      }
      for (final fill in [c.ink, c.redPen, c.correct]) {
        expect(contrast(c.onInk, fill), greaterThanOrEqualTo(4.5), reason: 'text on $fill');
      }
    });
  }
}
