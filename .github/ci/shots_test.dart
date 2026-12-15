// Store-shot walker for walkingplan.
//
// Runs on an iOS simulator through integration_test and writes the frames it
// sees plus a manifest naming them, which is the format scripts/capture_done.sh
// and tool/capture_run.sh read.
//
// The app builds its widgets from package:material_ui, so this walker imports
// that too: a walker importing flutter/material.dart gets classes the app never
// builds and every finder comes back empty.
//
// It walks by the app's own text, in the same order the Android capture uses,
// and drops a frame that repeats one already written so the set is ten distinct
// screens rather than the same screen ten times.

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:walkingplan/main.dart' as app;

Future<void> settle(WidgetTester t, [int ms = 1200]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('store shots', (t) async {
    const dirPath = String.fromEnvironment('SHOT_DIR', defaultValue: '/tmp/shots/x');
    const lang = String.fromEnvironment('SHOT_LANG', defaultValue: 'en');
    Directory(dirPath).createSync(recursive: true);
    final manifest = File('$dirPath/manifest.txt')..writeAsStringSync('');

    var n = 0;
    var calls = 0;
    final hashes = <int>[];

    int hashOf(List<int> bytes) {
      var h = 17;
      for (var i = 0; i < bytes.length; i += 7) {
        h = (h * 31 + bytes[i]) & 0x7fffffff;
      }
      return h ^ bytes.length;
    }

    Future<bool> shot(String label) async {
      for (var attempt = 0; attempt < 3; attempt++) {
        try {
          await binding.convertFlutterSurfaceToImage();
        } catch (_) {
          // Android-only; on the iOS simulator the surface is already an image.
        }
        await t.pump();
        final bytes = await binding.takeScreenshot('s${calls++}');
        final h = hashOf(bytes);
        if (hashes.contains(h)) {
          debugPrint('SKIP $label: same frame as an earlier one (try ${attempt + 1})');
          await settle(t, 800);
          continue;
        }
        hashes.add(h);
        final p = '$dirPath/${(++n).toString().padLeft(2, '0')}.png';
        File(p).writeAsBytesSync(bytes);
        manifest.writeAsStringSync('$p $label#$n\n', mode: FileMode.append);
        debugPrint('SHOT $n $label');
        return true;
      }
      return false;
    }

    Future<bool> tapText(List<String> patterns) async {
      for (final pattern in patterns) {
        final f = find.textContaining(pattern);
        if (f.evaluate().isEmpty) continue;
        try {
          await t.tap(f.first);
          await settle(t, 1600);
          debugPrint('TAP $pattern');
          return true;
        } catch (_) {}
      }
      return false;
    }

    app.main();
    await settle(t, 4000);
    await shot('home');

    await tapText(['Choose my level', 'Start', 'Begin']);
    await shot('choose-level');

    await tapText(['I walk a little', 'walk a little', 'I walk']);
    await shot('level-picked');

    await tapText(['I understand', 'Got it', 'Continue', 'Next']);
    await shot('understand');

    await tapText(['Start the walk', 'Start']);
    await shot('walk');

    await tapText(['Plan']);
    await shot('plan');

    await tapText(['History', 'Past walks']);
    await shot('history');

    await tapText(['Settings']);
    await shot('settings');

    await tapText(['About', 'Disclaimer', 'Privacy']);
    await shot('about');

    debugPrint('FLUSH ok frames=$n lang=$lang');
  });
}
