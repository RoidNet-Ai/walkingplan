// The theme is what decides which face draws the text, and it used to decide
// that English draws in nothing at all. This pins the decision where a widget
// test can see it, so the store frames and the app cannot drift apart: English
// asks for the bundled Latin face, Arabic asks for the bundled Arabic face, and
// each keeps the other as its fallback so a stray word in the other script still
// draws from a face the app carries.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:walkingplan/core/theme/app_theme.dart';

void main() {
  final en = AppTheme.build(Brightness.light);
  final ar = AppTheme.build(Brightness.light, arabic: true);

  test('English is set in the bundled Latin face, Arabic in Almarai', () {
    // ThemeData applies fontFamily to the text theme, so this is the family the
    // body text is set in, not only the one the theme was built with.
    expect(en.textTheme.bodyMedium?.fontFamily, 'Noto Sans');
    expect(ar.textTheme.bodyMedium?.fontFamily, 'Almarai');
    expect(en.textTheme.bodyMedium?.fontFamilyFallback, contains('Almarai'));
    expect(ar.textTheme.bodyMedium?.fontFamilyFallback, contains('Noto Sans'));
  });

  test('the two styles the theme sets by hand follow the same rule', () {
    // A TextStyle of its own does not inherit the theme's family, so the button
    // and the tab labels name one, and they are where the app is loudest.
    expect(
      en.filledButtonTheme.style?.textStyle?.resolve({})?.fontFamily,
      'Noto Sans',
    );
    expect(
      ar.filledButtonTheme.style?.textStyle?.resolve({})?.fontFamily,
      'Almarai',
    );
    expect(
      en.navigationBarTheme.labelTextStyle?.resolve({})?.fontFamily,
      'Noto Sans',
    );
    expect(
      ar.navigationBarTheme.labelTextStyle?.resolve({})?.fontFamily,
      'Almarai',
    );
  });
}
