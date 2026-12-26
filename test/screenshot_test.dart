// STATUS 26 Dec 2026, second pass with a full clone (the first pass read a
// shallow one and its range queries were worthless):
// - the committed frame fastlane/screenshots/en-US/raw/01.png was last written
//   15 Dec (a09e897), and FOURTEEN commits have touched lib since, so the app
//   moved a long way after the frame. "No shell art shipped" was wrong.
// - the test seeds exactly one key, 'walkingplan_progress_v1', at line 71.
// - the app has its own capture seed, lib/core/capture_seed.dart, called from
//   lib/main.dart:17. It writes THE SAME KEY, gated on AdConfig.captureMode
//   (the CAPTURE_MODE dart-define) and on 'capture_seeded' being unset.
// Next: decide which seed is meant to win. If the app's seed overwrites the
// test's, the harness's state never reaches the screen and the three nav labels
// are what is left - that is the empty-set shape. A widget test that pumps the
// app widget rather than main() would skip seedCaptureHistory entirely, so
// check which of the two is running before changing either.
// STATUS 24 Dec 2026: this capture test FAILS at head with its own gate, and it
// is the harness rather than the app. With the seed applied the pumped screen
// renders only three texts - اليوم / الخطة / الإعدادات, the bottom navigation -
// so the home body never appears and the finder for the duration line throws
// "Bad state: No element". The committed capture in fastlane/screenshots shows a
// FULL home (ring, "A comfortable middle", "Days walked: 11", Start the walk),
// so the app can render it and this harness has lost the step. Ruled out: the
// storage key (walkingplan_progress_v1, app_state.dart:113), the seeded level id
// ('zero' is still real, plans.dart:23), and the seed's values (replacing them
// with the app's own capture seed, levelId 'little' / nextSlot 7 / today's
// dates, changes nothing). pumpAndSettle does not help. Next: dump the rendered
// text tree after a settle, and compare against the app's shipped capture seed.
// Renders the Arabic screens with the bundled Almarai font and writes PNGs:
//   flutter test test/screenshot_test.dart --update-goldens
// The goldens land in test/screenshots/ar/.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkingplan/app.dart';
import 'package:walkingplan/core/state/app_state.dart';
import 'package:walkingplan/features/paywall/paywall_page.dart';
import 'package:walkingplan/features/walk/walk_page.dart';

Future<void> _loadIcons() async {
  final loader = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await loader.load();
}

Future<void> _loadFonts() async {
  for (final f in [
    'Almarai-Regular.ttf',
    'Almarai-Bold.ttf',
    'Almarai-ExtraBold.ttf',
  ]) {
    final loader = FontLoader('Almarai')
      ..addFont(rootBundle.load('assets/fonts/almarai/$f'));
    await loader.load();
  }
}

final bool _runShots = Platform.environment['STORE_SHOTS'] == '1';

void main() {
  testWidgets('arabic screens render in Almarai', skip: !_runShots, (t) async {
    await _loadFonts();
    await _loadIcons();
    final state = const WalkProgress(
      onboarded: true,
      disclaimerAccepted: true,
      levelId: 'zero',
      nextSlot: 3,
      localeCode: 'ar',
      lastDoneAt: '2026-12-11',
      // A few finished walks, so the two-week strip shows a pattern rather
      // than an empty row in the store shot.
      doneDates: [
        '2026-12-01',
        '2026-12-03',
        '2026-12-05',
        '2026-12-07',
        '2026-12-09',
        '2026-12-11',
      ],
    );
    SharedPreferences.setMockInitialValues(
        {'walkingplan_progress_v1': jsonEncode(state.toJson())});
    final prefs = await SharedPreferences.getInstance();
    final container =
        ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const WalkingPlanApp(),
    ));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));

    // The Arabic body text must resolve to Almarai, not the Latin default.
    final element = t.element(find.textContaining('دقائق').first);
    final style = DefaultTextStyle.of(element).style;
    expect([style.fontFamily, ...?style.fontFamilyFallback], contains('Almarai'));

    // The hero's big number is the most visible numeral in the app, so the
    // golden test states it outright: Latin digits even in Arabic.
    final hero = t
        .widgetList<Text>(find.byType(Text))
        .map((w) => w.data)
        .firstWhere((d) => d != null && RegExp(r'^[0-9]+$').hasMatch(d),
            orElse: () => null);
    expect(hero, isNotNull, reason: 'the dial number must render');
    expect(hero, isNot(matches(RegExp(r'[٠-٩]'))));

    Directory('test/screenshots/ar').createSync(recursive: true);
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('screenshots/ar/today.png'));

    // The paywall as it looks with no store products yet: a message and a way
    // out, never a dead button.
    await t.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(useMaterial3: true, fontFamily: 'Almarai'),
        home: const PaywallPage(),
      ),
    ));
    await t.pump(const Duration(seconds: 1));
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('screenshots/ar/paywall.png'));

    // The walk itself: one number in a ring, one button.
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(useMaterial3: true, fontFamily: 'Almarai'),
      home: const WalkPage(args: WalkArgs(minutes: 5, title: 'أول خطوة')),
    ));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 70));
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('screenshots/ar/walk.png'));
  });
}
