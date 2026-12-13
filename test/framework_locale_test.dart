// The framework draws its own strings: a date picker's Cancel and OK, a back button's tooltip, a
// dialog's dismiss label. An app can declare Arabic, carry a full Arabic string table and still
// show English there, because the delegate that supplies them resolves to the framework's default.
// A test that only reads the app's own tables cannot see it.
//
// Two things are asserted, and the second is the one that catches a delegate that is present but
// still English: the resolved locale equals the app's, and at least one framework string actually
// differs between two declared languages.

import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkingplan/app.dart';
import 'package:walkingplan/core/state/app_state.dart';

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
  testWidgets('the framework speaks the app language too', (tester) async {
    await _pumpWith(tester, 'en');
    final declared = tester
        .widget<MaterialApp>(find.byType(MaterialApp))
        .supportedLocales
        .map((l) => l.languageCode)
        .toList();
    expect(declared, isNotEmpty,
        reason: 'the app declares no supported locale, so there is nothing to hold it to');

    final okLabels = <String, String>{};
    for (final code in declared) {
      await _pumpWith(tester, code);
      final context = tester.element(find.byType(Navigator).first);
      final resolved = Localizations.localeOf(context).languageCode;
      expect(
        resolved,
        code,
        reason: 'inside a $code app the framework resolved its own strings to $resolved: '
            'a delegate is missing or is falling back',
      );
      okLabels[code] = MaterialLocalizations.of(context).okButtonLabel;
    }

    if (declared.length > 1) {
      expect(
        okLabels.values.toSet().length,
        greaterThan(1),
        reason: 'every declared language returned the same framework label, so the delegate is '
            'present and resolving to one language: $okLabels',
      );
    }
  });
}
