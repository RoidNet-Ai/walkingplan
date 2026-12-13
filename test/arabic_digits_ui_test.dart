// Nothing a parent reads in Arabic may show a Latin digit, whatever widget
// drew it. This walks the real screens and inspects every rendered Text,
// including the big display numbers that are easiest to miss.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkingplan/app.dart';
import 'package:walkingplan/core/l10n/digits.dart';
import 'package:walkingplan/core/state/app_state.dart';

final _latinDigit = RegExp(r'[0-9]');

List<String> _renderedText(WidgetTester t) {
  final out = <String>[];
  for (final widget in t.widgetList<Text>(find.byType(Text))) {
    if (widget.data != null) out.add(widget.data!);
    final span = widget.textSpan;
    if (span != null) out.add(span.toPlainText());
  }
  return out;
}

void main() {
  testWidgets('every rendered number on the Arabic screens is Arabic-Indic',
      (t) async {
    final state = const WalkProgress(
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
    // A wide surface: this test is about numerals, not layout, and the test
    // font is wider than the bundled one.
    t.view.physicalSize = const Size(1500, 2600);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(
        container: container, child: const WalkingPlanApp()));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));

    final texts = _renderedText(t);
    final offenders = texts.where(_latinDigit.hasMatch).toList();
    expect(offenders, isEmpty, reason: offenders.join(' | '));

    // The dial's hero number specifically: the biggest numeral on the screen.
    final minutes = t
        .widgetList<Text>(find.byType(Text))
        .map((w) => w.data)
        .where((d) => d != null && RegExp(r'^[٠-٩]+$').hasMatch(d))
        .toList();
    expect(minutes, isNotEmpty, reason: 'the dial number must render');
    expect(minutes.first, arabicDigits(minutes.first!));

    // The plan screen renders content straight out of plans.json, which is
    // where the Latin digits in its summary came from.
    await t.tap(find.text('الخطة'));
    // Wait for the screen rather than for a fixed number of frames. The plan
    // screen reads its bank through a FutureProvider, and a fixed two pumps
    // was a race that a heavier suite lost: the screen was still on its
    // loading spinner when the assertions ran, so they read an empty tree.
    await _settlePlan(t);
    // If the tap missed, the assertions below would read tonight's screen and
    // pass without ever seeing the plan.
    expect(find.textContaining('الأسبوع'), findsWidgets,
        reason: 'the plan screen did not open');
    final planOffenders =
        _renderedText(t).where(_latinDigit.hasMatch).toList();
    expect(planOffenders, isEmpty,
        reason: 'the plan screen shows Latin digits: '
            '${planOffenders.join(' | ')}');

  });
}

/// Pump until the plan screen shows its list, or give up after a bounded wait.
/// A spinner animates forever, so pumpAndSettle would time out rather than
/// settle: this waits on the thing the test actually needs.
Future<void> _settlePlan(WidgetTester t) async {
  for (var i = 0; i < 40; i++) {
    await t.pump(const Duration(milliseconds: 50));
    if (t.any(find.byType(ListTile))) return;
  }
}
