import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/ads/ads_init.dart';
import 'core/capture_seed.dart';
import 'core/state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  // Capture builds only: a couple of ordinary weeks, so no frame opens on zeros.
  await seedCaptureHistory(prefs);

  // Smart review prompt: on the 2nd open, 3 seconds after launch.
  final opens = (prefs.getInt('open_count') ?? 0) + 1;
  await prefs.setInt('open_count', opens);
  if (opens == 2) {
    Future.delayed(const Duration(seconds: 3), () async {
      try {
        final r = InAppReview.instance;
        if (await r.isAvailable()) await r.requestReview();
      } catch (_) {
        // Review prompt is best-effort only.
      }
    });
  }

  // Consent and the ads SDK run beside the first frame, never in front of it.
  // start() does not throw: a build that cannot initialise ads runs with them
  // off instead of taking the app down.
  unawaited(AdsInit.start());
  runApp(ProviderScope(
    overrides: [prefsProvider.overrideWithValue(prefs)],
    child: const WalkingPlanApp(),
  ));
}
