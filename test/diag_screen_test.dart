// Temporary diagnostic, branch only. Is the bank slow, or stuck?
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkingplan/app.dart';
import 'package:walkingplan/core/state/app_state.dart';

void main() {
  testWidgets('diag: does the bank ever arrive', (t) async {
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
    for (var i = 0; i < 200; i++) {
      await t.pump(const Duration(milliseconds: 100));
      if (i % 20 == 0) {
        final texts = t
            .widgetList<Text>(find.byType(Text))
            .map((w) => w.data ?? '')
            .where((d) => d.trim().isNotEmpty)
            .length;
        // ignore: avoid_print
        print('DIAG t=${(i + 1) * 100}ms texts=$texts '
            'spinner=${t.any(find.byType(CircularProgressIndicator))}');
      }
      if (!t.any(find.byType(CircularProgressIndicator))) {
        // ignore: avoid_print
        print('DIAG resolved at ${(i + 1) * 100}ms');
        break;
      }
    }
    // ignore: avoid_print
    print('DIAG final spinner=${t.any(find.byType(CircularProgressIndicator))}');
  });
}
