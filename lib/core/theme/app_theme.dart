import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Outdoors identity: coral and deep green, big round shapes, numbers as the
/// hero. Daylight, movement, open air.
class AppColors {
  static const Color coral = Color(0xFFE2562F);
  static const Color coralSoft = Color(0xFFF58A63);
  static const Color green = Color(0xFF14432E);
  static const Color greenSoft = Color(0xFF2C6B49);
  static const Color cream = Color(0xFFFFF6EE);
  static const Color sand = Color(0xFFF3E4D3);
  static const Color ink = Color(0xFF14251C);
}

class AppTheme {
  /// Arabic text is always drawn in Almarai, which is bundled with the app
  /// (assets/fonts/almarai, SIL OFL 1.1). When the app runs in Arabic the whole
  /// theme switches to Almarai so digits inside Arabic sentences match; in any
  /// other locale Almarai stays as the fallback that picks up Arabic glyphs.
  static ThemeData build(Brightness brightness, {bool arabic = false}) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.coral,
      brightness: brightness,
    ).copyWith(
      surface: dark ? AppColors.green : AppColors.cream,
      primary: AppColors.coral,
      secondary: AppColors.greenSoft,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: arabic ? 'Almarai' : null,
      scaffoldBackgroundColor: dark ? const Color(0xFF0E2A1D) : AppColors.cream,
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: dark ? AppColors.green : AppColors.sand.withValues(alpha: 0.55),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: dark ? AppColors.cream : AppColors.ink,
        elevation: 0,
        // A transparent AppBar makes Flutter guess the bar is dark and draw
        // white status icons, which vanish on the sand ground. Say it
        // explicitly so the icons follow the page, not the guess.
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: dark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness:
              dark ? Brightness.light : Brightness.dark,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(64),
          backgroundColor: AppColors.coral,
          foregroundColor: Colors.white,
          textStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            fontFamily: arabic ? 'Almarai' : null,
            fontFamilyFallback: const ['Almarai'],
          ),
          shape: const StadiumBorder(),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? AppColors.green : AppColors.sand,
        indicatorColor: AppColors.coral.withValues(alpha: 0.22),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          fontFamily: arabic ? 'Almarai' : null,
          fontFamilyFallback: const ['Almarai'],
        )),
      ),
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamilyFallback: const ['Almarai']),
      primaryTextTheme:
          base.primaryTextTheme.apply(fontFamilyFallback: const ['Almarai']),
    );
  }
}
