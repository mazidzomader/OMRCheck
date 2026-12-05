import 'package:material_ui/material_ui.dart';

/// Colors for grading outcomes, tuned per brightness. Read with
/// `Theme.of(context).extension<StatusColors>()!` (or `context.status`).
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.correct,
    required this.wrong,
    required this.blank,
    required this.review,
    required this.onStatus,
  });

  final Color correct;
  final Color wrong;
  final Color blank;
  final Color review;
  final Color onStatus;

  static const light = StatusColors(
    correct: Color(0xFF2E7D32),
    wrong: Color(0xFFC62828),
    blank: Color(0xFF8A8F94),
    review: Color(0xFFEF8F00),
    onStatus: Colors.white,
  );

  static const dark = StatusColors(
    correct: Color(0xFF66BB6A),
    wrong: Color(0xFFEF5350),
    blank: Color(0xFF9EA4A9),
    review: Color(0xFFFFB74D),
    onStatus: Color(0xFF111111),
  );

  @override
  StatusColors copyWith({Color? correct, Color? wrong, Color? blank, Color? review, Color? onStatus}) => StatusColors(
    correct: correct ?? this.correct,
    wrong: wrong ?? this.wrong,
    blank: blank ?? this.blank,
    review: review ?? this.review,
    onStatus: onStatus ?? this.onStatus,
  );

  @override
  StatusColors lerp(StatusColors? other, double t) {
    if (other == null) return this;
    return StatusColors(
      correct: Color.lerp(correct, other.correct, t)!,
      wrong: Color.lerp(wrong, other.wrong, t)!,
      blank: Color.lerp(blank, other.blank, t)!,
      review: Color.lerp(review, other.review, t)!,
      onStatus: Color.lerp(onStatus, other.onStatus, t)!,
    );
  }
}

extension StatusColorsX on BuildContext {
  StatusColors get status => Theme.of(this).extension<StatusColors>()!;
}

class AppTheme {
  static const seed = Color(0xFF00796B);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: b);
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      extensions: [b == Brightness.light ? StatusColors.light : StatusColors.dark],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        surfaceTintColor: scheme.surfaceTint,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
