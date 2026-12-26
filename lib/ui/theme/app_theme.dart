import 'package:material_ui/material_ui.dart';

/// "Ink & Paper" colour tokens (docs/UI_GUIDE.md). The only place in the app
/// where raw colour values live. Read with `context.colors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.paper,
    required this.sheet,
    required this.ledger,
    required this.rule,
    required this.ink,
    required this.onInk,
    required this.text,
    required this.textMuted,
    required this.correct,
    required this.redPen,
    required this.ochre,
    required this.graphite,
  });

  /// App background.
  final Color paper;

  /// Cards, sheets and dialogs.
  final Color sheet;

  /// Table headers and grouped sections.
  final Color ledger;

  /// Hairlines and borders.
  final Color rule;

  /// Primary: buttons and selected states.
  final Color ink;
  final Color onInk;
  final Color text;
  final Color textMuted;

  /// Outcomes. Colour carries meaning only here, and always with a glyph or label.
  final Color correct;
  final Color redPen;
  final Color ochre;

  /// Unanswered. For glyphs only: too light for text (use [textMuted]).
  final Color graphite;

  static const light = AppColors(
    paper: Color(0xFFFAF8F3),
    sheet: Color(0xFFFFFFFF),
    ledger: Color(0xFFF2EFE7),
    rule: Color(0xFFE3DED3),
    ink: Color(0xFF1F2A44),
    onInk: Color(0xFFFFFFFF),
    text: Color(0xFF1B1C1F),
    textMuted: Color(0xFF5B5E66),
    correct: Color(0xFF2E6B3F),
    redPen: Color(0xFFB3261E),
    ochre: Color(0xFF946000),
    graphite: Color(0xFF85888E),
  );

  static const dark = AppColors(
    paper: Color(0xFF121417),
    sheet: Color(0xFF1A1D22),
    ledger: Color(0xFF22262C),
    rule: Color(0xFF2E333A),
    ink: Color(0xFFA9B8DA),
    onInk: Color(0xFF121417),
    text: Color(0xFFE7E5E0),
    textMuted: Color(0xFFA3A6AD),
    correct: Color(0xFF7DBF8E),
    redPen: Color(0xFFF08A80),
    ochre: Color(0xFFE0A940),
    graphite: Color(0xFF8E9299),
  );

  /// The camera view is always dark, whatever the app theme.
  static const Color cameraBackground = Color(0xFF000000);
  static const Color cameraForeground = Color(0xFFFFFFFF);

  /// The printed sheet is always white paper.
  static const Color printedPaper = Color(0xFFFFFFFF);

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      paper: mix(paper, other.paper),
      sheet: mix(sheet, other.sheet),
      ledger: mix(ledger, other.ledger),
      rule: mix(rule, other.rule),
      ink: mix(ink, other.ink),
      onInk: mix(onInk, other.onInk),
      text: mix(text, other.text),
      textMuted: mix(textMuted, other.textMuted),
      correct: mix(correct, other.correct),
      redPen: mix(redPen, other.redPen),
      ochre: mix(ochre, other.ochre),
      graphite: mix(graphite, other.graphite),
    );
  }
}

extension AppThemeX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  TextTheme get text => Theme.of(this).textTheme;
}

class AppTheme {
  static const serif = 'Source Serif 4';
  static const sans = 'IBM Plex Sans';
  static const _serifFallback = ['Noto Serif Bengali'];
  static const _sansFallback = ['Noto Sans Bengali'];
  static const tabular = [FontFeature.tabularFigures()];

  static const double cardRadius = 8;
  static const double buttonRadius = 6;

  /// Horizontal padding of every screen.
  static const double gutter = 20;

  static ThemeData light() => _build(Brightness.light, AppColors.light);
  static ThemeData dark() => _build(Brightness.dark, AppColors.dark);

  static TextTheme _textTheme(AppColors c) {
    TextStyle serifStyle(double size, {double height = 1.25}) => TextStyle(
      fontFamily: serif,
      fontFamilyFallback: _serifFallback,
      fontWeight: FontWeight.w600,
      fontSize: size,
      height: height,
      letterSpacing: 0,
      color: c.text,
      fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()],
    );
    TextStyle sansStyle(double size, {FontWeight weight = FontWeight.w400, Color? color, double height = 1.4}) =>
        TextStyle(
          fontFamily: sans,
          fontFamilyFallback: _sansFallback,
          fontWeight: weight,
          fontSize: size,
          height: height,
          letterSpacing: 0,
          color: color ?? c.text,
          fontFeatures: tabular,
        );
    return TextTheme(
      displayLarge: serifStyle(34),
      displayMedium: serifStyle(34),
      displaySmall: serifStyle(34),
      headlineLarge: serifStyle(26),
      headlineMedium: serifStyle(26),
      headlineSmall: serifStyle(22),
      titleLarge: serifStyle(22),
      titleMedium: serifStyle(18, height: 1.3),
      titleSmall: sansStyle(15, weight: FontWeight.w600),
      bodyLarge: sansStyle(15),
      bodyMedium: sansStyle(15),
      bodySmall: sansStyle(13, color: c.textMuted),
      labelLarge: sansStyle(15, weight: FontWeight.w500),
      labelMedium: sansStyle(13, weight: FontWeight.w500, color: c.textMuted),
      labelSmall: sansStyle(12, color: c.textMuted),
    );
  }

  static ThemeData _build(Brightness b, AppColors c) {
    final text = _textTheme(c);
    final scheme = ColorScheme(
      brightness: b,
      primary: c.ink,
      onPrimary: c.onInk,
      primaryContainer: c.ledger,
      onPrimaryContainer: c.text,
      secondary: c.ink,
      onSecondary: c.onInk,
      secondaryContainer: c.ledger,
      onSecondaryContainer: c.text,
      tertiary: c.ink,
      onTertiary: c.onInk,
      error: c.redPen,
      onError: c.onInk,
      surface: c.paper,
      onSurface: c.text,
      onSurfaceVariant: c.textMuted,
      surfaceDim: c.ledger,
      surfaceBright: c.sheet,
      surfaceContainerLowest: c.sheet,
      surfaceContainerLow: c.sheet,
      surfaceContainer: c.sheet,
      surfaceContainerHigh: c.sheet,
      surfaceContainerHighest: c.ledger,
      outline: c.textMuted,
      outlineVariant: c.rule,
      inverseSurface: c.text,
      onInverseSurface: c.paper,
      inversePrimary: c.onInk,
      surfaceTint: Colors.transparent,
      shadow: Colors.transparent,
    );

    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(buttonRadius));
    final boxShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(cardRadius),
      side: BorderSide(color: c.rule),
    );
    OutlineInputBorder inputBorder(Color color, [double width = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(cardRadius),
      borderSide: BorderSide(color: color, width: width),
    );

    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: sans,
      fontFamilyFallback: _sansFallback,
      textTheme: text,
      primaryTextTheme: text,
      scaffoldBackgroundColor: c.paper,
      splashFactory: InkRipple.splashFactory,
      extensions: [c],
      iconTheme: IconThemeData(color: c.text, size: 24, weight: 300, opticalSize: 24),
      dividerTheme: DividerThemeData(color: c.rule, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: c.paper,
        foregroundColor: c.text,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.titleLarge,
        titleSpacing: gutter,
        iconTheme: IconThemeData(color: c.text, size: 24, weight: 300, opticalSize: 24),
      ),
      cardTheme: CardThemeData(elevation: 0, color: c.sheet, margin: EdgeInsets.zero, shape: boxShape),
      dialogTheme: DialogThemeData(
        elevation: 0,
        backgroundColor: c.sheet,
        shape: boxShape,
        titleTextStyle: text.titleMedium,
        contentTextStyle: text.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        elevation: 0,
        modalElevation: 0,
        backgroundColor: c.sheet,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(cardRadius))),
      ),
      popupMenuTheme: PopupMenuThemeData(
        elevation: 0,
        color: c.sheet,
        shape: boxShape,
        textStyle: text.bodyMedium,
        labelTextStyle: WidgetStatePropertyAll(text.bodyMedium),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: gutter),
        titleTextStyle: text.bodyLarge,
        subtitleTextStyle: text.bodySmall,
        leadingAndTrailingTextStyle: text.bodyMedium,
        iconColor: c.text,
        minVerticalPadding: 12,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.sheet,
        border: inputBorder(c.rule),
        enabledBorder: inputBorder(c.graphite),
        focusedBorder: inputBorder(c.ink, 2),
        errorBorder: inputBorder(c.redPen),
        focusedErrorBorder: inputBorder(c.redPen, 2),
        disabledBorder: inputBorder(c.rule),
        labelStyle: text.bodyMedium?.copyWith(color: c.textMuted),
        hintStyle: text.bodyMedium?.copyWith(color: c.textMuted),
        helperStyle: text.bodySmall,
        errorStyle: text.bodySmall?.copyWith(color: c.redPen),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: buttonShape,
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          iconSize: 20,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          foregroundColor: c.ink,
          side: BorderSide(color: c.graphite),
          shape: buttonShape,
          textStyle: text.labelLarge,
          iconSize: 20,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          foregroundColor: c.ink,
          shape: buttonShape,
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          iconSize: 20,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          shape: WidgetStatePropertyAll(buttonShape),
          side: WidgetStatePropertyAll(BorderSide(color: c.graphite)),
          backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.ink : c.sheet),
          foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.onInk : c.text),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.onInk : c.textMuted),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.ink : c.sheet),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.ink : c.graphite,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: c.text,
        unselectedLabelColor: c.textMuted,
        labelStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        unselectedLabelStyle: text.labelLarge,
        indicatorColor: c.ink,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: c.rule,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.ink, linearTrackColor: c.ledger),
      snackBarTheme: SnackBarThemeData(
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.text,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.paper),
        actionTextColor: c.paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(buttonRadius)),
      ),
    );
  }
}
