// A pushed page and a dialog both take their direction from above the Navigator, not from the
// screen that opens them. Set at the app root, every route and every dialog inherits it. Set on a
// screen, everything that screen opens falls back to the MaterialApp default, which is left to
// right: an Arabic page and six Arabic dialogs shipped laid out LTR that way in a sibling app whose
// home screen was correctly RTL.
//
// The guard reads the app's own supportedLocales and holds it to them, so a product decision about
// which languages ship cannot leave this test asserting a language the app no longer has. It
// asserts nothing per page on purpose: when the root sets the direction, a per-page direction test
// cannot fail, and a test that cannot fail is not a guard.

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:walkingplan/app.dart';
import 'package:walkingplan/core/state/app_state.dart';

/// Right-to-left languages, as a set rather than a single case: the expected direction is derived
/// from the locale, so it never has to be edited when the app's language list changes.
const _rtl = {'ar', 'fa', 'he', 'ur'};

Future<void> _pumpWith(WidgetTester tester, String localeCode) async {
  SharedPreferences.setMockInitialValues({
    'walkingplan_progress_v1': jsonEncode({
      'onboarded': true,
      'disclaimerAccepted': true,
      'localeCode': localeCode,
    }),
  });
  final prefs = await SharedPreferences.getInstance();
  final container =
      ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
  addTearDown(container.dispose);
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(UncontrolledProviderScope(
  // A key per language: pumpWidget reuses State when the widget type matches, so without this the
  // second language would be read through the first one's state and the case would pass without
  // ever running in its own locale. Keep it when you add a third locale.
    key: ValueKey(localeCode),
    container: container,
    child: const WalkingPlanApp(),
  ));
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('the root resolves every locale it declares to that locale\'s direction',
      (tester) async {
    await _pumpWith(tester, 'en');
    final declared = tester
        .widget<MaterialApp>(find.byType(MaterialApp))
        .supportedLocales
        .map((l) => l.languageCode)
        .toSet();
    expect(declared, isNotEmpty,
        reason: 'the app declares no supported locale, so there is nothing to hold it to');

    for (final code in declared) {
      await _pumpWith(tester, code);
      final direction = Directionality.of(tester.element(find.byType(Navigator).first));
      expect(
        direction,
        _rtl.contains(code) ? TextDirection.rtl : TextDirection.ltr,
        reason: 'locale $code must reach the Navigator: a pushed route and a dialog both read '
            'their direction from there, not from the screen that opens them',
      );
    }
  });
}
