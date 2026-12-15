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
  /// Both faces are bundled with the app, each under SIL OFL 1.1: Almarai in
  /// assets/fonts/almarai for Arabic, Noto Sans in assets/fonts/noto for
  /// English. The theme picks the face for the language on screen and keeps the
  /// other as the fallback, so a stray word in the other script still draws.
  /// English used to name no face at all and was drawn by whatever the device
  /// provided: invisible on a phone, and a store frame showing a face the app
  /// does not ship.
  static ThemeData build(Brightness brightness, {bool arabic = false}) {
    final dark = brightness == Brightness.dark;
    // The app draws with faces it carries, never with the device's.
    final family = arabic ? 'Almarai' : 'Noto Sans';
    final fallback = arabic ? const ['Noto Sans'] : const ['Almarai'];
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
      fontFamily: family,
      scaffoldBackgroundColor: dark ? const Color(0xFF14301F) : AppColors.cream,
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
            fontFamily: family,
            fontFamilyFallback: fallback,
          ),
          shape: const StadiumBorder(),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 74,
        backgroundColor: dark ? const Color(0xFF1D4A30) : AppColors.sand,
        indicatorColor: AppColors.coral.withValues(alpha: 0.30),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          fontFamily: family,
          fontFamilyFallback: fallback,
        )),
      ),
    );
    // Large, bold, easy to read: one step per page (owner rule 2026-12-15).
    final bigText = base.textTheme.copyWith(
      headlineMedium: base.textTheme.headlineMedium
          ?.copyWith(fontSize: 32, fontWeight: FontWeight.w800, height: 1.25),
      headlineSmall: base.textTheme.headlineSmall
          ?.copyWith(fontSize: 27, fontWeight: FontWeight.w800, height: 1.3),
      titleLarge: base.textTheme.titleLarge
          ?.copyWith(fontSize: 23, fontWeight: FontWeight.w800, height: 1.35),
      titleMedium: base.textTheme.titleMedium
          ?.copyWith(fontSize: 19, fontWeight: FontWeight.w700, height: 1.4),
      bodyLarge: base.textTheme.bodyLarge
          ?.copyWith(fontSize: 18, height: 1.55),
      bodyMedium: base.textTheme.bodyMedium
          ?.copyWith(fontSize: 16, height: 1.5),
      labelLarge: base.textTheme.labelLarge
          ?.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
    );
    return base.copyWith(
      textTheme: bigText.apply(fontFamilyFallback: fallback),
      primaryTextTheme:
          base.primaryTextTheme.apply(fontFamilyFallback: fallback),
    );
  }
}
