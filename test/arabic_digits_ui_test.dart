// Nothing a parent reads in Arabic may show a Latin digit, whatever widget
// drew it. This walks the real screens and inspects every rendered Text,
// including the big display numbers that are easiest to miss.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkingplan/app.dart';
import 'package:walkingplan/core/state/app_state.dart';

final _arabicIndic = RegExp(r'[٠-٩]');

List<String> _renderedText(WidgetTester t) {
  final out = <String>[];
  for (final widget in t.widgetList<Text>(find.byType(Text))) {
    if (widget.data != null) out.add(widget.data!);
    final span = widget.textSpan;
    if (span != null) out.add(span.toPlainText());
  }
  return out;
}


String _yesterday() {
  final d = DateTime.now().subtract(const Duration(days: 1));
  return '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

void main() {
  testWidgets('every rendered number on the Arabic screens is Latin',
      (t) async {
    final state = WalkProgress(
      onboarded: true,
      disclaimerAccepted: true,
      levelId: 'zero',
      nextSlot: 3,
      localeCode: 'ar',
      // A recent date: with a stale one the app shows the missed-days card
      // instead of the home screen, and the hero is not on screen at all.
      lastDoneAt: _yesterday(),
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
    await _waitForBank(t);

    final texts = _renderedText(t);
    final offenders = texts.where(_arabicIndic.hasMatch).toList();
    expect(offenders, isEmpty, reason: offenders.join(' | '));

    // The hero number specifically: the biggest numeral on the screen.
    // Found by its key rather than by shape: the hero used to be the only bare
    // numeric Text on the screen, and any widget change broke this test for a
    // reason that had nothing to do with digits.
    final hero = find.byKey(const ValueKey('hero-minutes'));
    expect(hero, findsOneWidget, reason: 'the hero number must render');
    final minutes = t.widget<Text>(hero).data ?? '';
    expect(RegExp(r'^[0-9]+$').hasMatch(minutes), isTrue,
        reason: 'the hero number must be Latin digits, got "$minutes"');

    // The plan screen renders content straight out of plans.json, which is
    // where the Latin digits in its summary came from.
    await t.tap(find.text('الخطة'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    // If the tap missed, the assertions below would read tonight's screen and
    // pass without ever seeing the plan.
    expect(find.textContaining('الأسبوع'), findsWidgets,
        reason: 'the plan screen did not open');
    final planOffenders =
        _renderedText(t).where(_arabicIndic.hasMatch).toList();
    expect(planOffenders, isEmpty,
        reason: 'the plan screen shows Arabic-Indic digits: '
            '${planOffenders.join(' | ')}');

  });
}

/// Wait for the plan bank to arrive. The screen reads it through a
/// FutureProvider, and inside a widget test the asset read only advances on the
/// real event loop: pumping fake time alone does not complete it once the file
/// is large enough, so the assertions used to run against a spinner. This
/// alternates real time with a frame until the spinner is gone.
Future<void> _waitForBank(WidgetTester t) async {
  for (var i = 0; i < 40; i++) {
    if (!t.any(find.byType(CircularProgressIndicator))) return;
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump();
  }
}
