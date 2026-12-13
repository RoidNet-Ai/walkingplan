import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:walkingplan/core/theme/app_theme.dart';

/// The status bar sits on the app's own sand (light) or green (dark) ground.
/// Icons must contrast with it on every screen, including the ones that use an
/// AppBar, so the AppBar's overlay style has to say which way to go instead of
/// letting Flutter guess from a transparent background.
void main() {
  test('status icons follow the page ground in both themes', () {
    final light = AppTheme.build(Brightness.light);
    final dark = AppTheme.build(Brightness.dark);

    expect(light.appBarTheme.systemOverlayStyle?.statusBarIconBrightness,
        Brightness.dark,
        reason: 'light theme draws dark icons on a sand bar');
    expect(light.appBarTheme.systemOverlayStyle?.statusBarBrightness,
        Brightness.light);
    expect(dark.appBarTheme.systemOverlayStyle?.statusBarIconBrightness,
        Brightness.light,
        reason: 'dark theme draws light icons on a green bar');
    expect(dark.appBarTheme.systemOverlayStyle?.statusBarBrightness,
        Brightness.dark);
    expect(light.appBarTheme.systemOverlayStyle?.systemNavigationBarIconBrightness,
        Brightness.dark);
    expect(dark.appBarTheme.systemOverlayStyle?.systemNavigationBarIconBrightness,
        Brightness.light);
    expect(light.appBarTheme.systemOverlayStyle, isA<SystemUiOverlayStyle>());
  });
}
