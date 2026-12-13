// Temporary diagnostic, branch only. It loads the bank exactly the way the app
// does and prints what happened, so the failure is named instead of guessed.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:walkingplan/core/models/plan.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('diag: load the plan bank the way the app does', () async {
    try {
      final raw = await rootBundle.loadString('assets/plan/plans.json');
      // ignore: avoid_print
      print('DIAG loaded chars=${raw.length}');
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final levels = (j['levels'] as List)
          .map((e) => PlanLevel.fromJson(e as Map<String, dynamic>))
          .toList();
      final days = levels.fold<int>(0, (a, l) => a + l.totalDays);
      // ignore: avoid_print
      print('DIAG parsed levels=${levels.length} days=$days');
      final first = levels.first.weeks.first.days.first;
      // ignore: avoid_print
      print('DIAG first indoorAr length=${first.indoorAr.length}');
    } catch (e, s) {
      // ignore: avoid_print
      print('DIAG error: $e');
      // ignore: avoid_print
      print('DIAG stack: ${s.toString().split('\n').take(4).join(' | ')}');
    }
  });
}
