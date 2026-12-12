import 'package:material_ui/material_ui.dart';

class AppColors {
  static const Color seed = Color(0xFF3F7D58); // calm walking-path green
  static const Color _accentLight = Color(0xFF2E6B4A);
  static const Color _accentDark = Color(0xFF9FD8B4);

  static bool _isLight(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light;

  static Color accent(BuildContext context) =>
      _isLight(context) ? _accentLight : _accentDark;
}

class AppTheme {
  /// Arabic text is always drawn in Almarai, which is bundled with the app
  /// (assets/fonts/almarai, SIL OFL 1.1). When the app runs in Arabic the whole
  /// theme switches to Almarai so digits inside Arabic sentences match; in any
  /// other locale Almarai stays as the fallback that picks up Arabic glyphs.
  static ThemeData build(Brightness brightness, {bool arabic = false}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: brightness,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: arabic ? 'Almarai' : null,
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      appBarTheme: const AppBarTheme(centerTitle: false),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          textStyle: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            fontFamily: arabic ? 'Almarai' : null,
            fontFamilyFallback: const ['Almarai'],
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamilyFallback: const ['Almarai']),
      primaryTextTheme:
          base.primaryTextTheme.apply(fontFamilyFallback: const ['Almarai']),
    );
  }
}
