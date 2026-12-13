// Temporary diagnostic, branch only. Does the provider's own future complete?
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkingplan/app.dart';
import 'package:walkingplan/core/data/plans.dart';
import 'package:walkingplan/core/state/app_state.dart';

void main() {
  testWidgets('diag: does plansProvider complete inside a widget test', (t) async {
    const state = WalkProgress(
      onboarded: true,
      disclaimerAccepted: true,
      levelId: 'zero',
      nextSlot: 3,
      localeCode: 'ar',
      lastDoneAt: '2026-12-11',
    );
    SharedPreferences.setMockInitialValues(
        {'walkingplan_progress_v1': jsonEncode(state.toJson())});
    final prefs = await SharedPreferences.getInstance();
    final container =
        ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    t.view.physicalSize = const Size(1500, 2600);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(
        container: container, child: const WalkingPlanApp()));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));

    // What the widget sees.
    // ignore: avoid_print
    print('DIAG spinner after pumps=${t.any(find.byType(CircularProgressIndicator))}');

    // The provider's future, awaited with real async allowed.
    var done = false;
    try {
      await t.runAsync(() async {
        final levels = await container.read(plansProvider.future)
            .timeout(const Duration(seconds: 10));
        // ignore: avoid_print
    print('DIAG provider resolved levels=${levels.length}');
        done = true;
      });
    } catch (e) {
      // ignore: avoid_print
    print('DIAG provider error: $e');
    }
    // ignore: avoid_print
    print('DIAG completed=$done');
    // ignore: avoid_print
    print('DIAG spinner after runAsync=${t.any(find.byType(CircularProgressIndicator))}');
    await t.pump(const Duration(seconds: 1));
    // ignore: avoid_print
    print('DIAG spinner after final pump=${t.any(find.byType(CircularProgressIndicator))}');

    // And the asset directly, for comparison.
    try {
      await t.runAsync(() async {
        final raw = await rootBundle.loadString('assets/plan/plans.json');
        // ignore: avoid_print
    print('DIAG direct asset chars=${raw.length}');
      });
    } catch (e) {
      // ignore: avoid_print
    print('DIAG direct asset error: $e');
    }
  });
}
