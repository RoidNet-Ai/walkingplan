import 'package:flutter_test/flutter_test.dart';
import 'package:walkingplan/features/walk/walk_clock.dart';

void main() {
  final t0 = DateTime(2026, 12, 13, 9);

  test('counts from the moment the stretch started', () {
    expect(
      elapsedSeconds(
          runningSince: t0,
          banked: Duration.zero,
          now: t0.add(const Duration(seconds: 90))),
      90,
    );
  });

  test('a suspended app catches up: only the wall clock matters', () {
    // The process slept for a minute and a half. A tick counter would say one
    // second; the walk says ninety-one.
    expect(
      elapsedSeconds(
          runningSince: t0,
          banked: Duration.zero,
          now: t0.add(const Duration(seconds: 91))),
      91,
    );
  });

  test('paused time is banked and does not grow', () {
    expect(
      elapsedSeconds(
          runningSince: null,
          banked: const Duration(seconds: 45),
          now: t0.add(const Duration(minutes: 30))),
      45,
    );
  });

  test('resuming adds to what was banked', () {
    expect(
      elapsedSeconds(
          runningSince: t0,
          banked: const Duration(seconds: 45),
          now: t0.add(const Duration(seconds: 15))),
      60,
    );
  });

  test('a clock that jumps backwards never returns a negative', () {
    expect(
      elapsedSeconds(
          runningSince: t0,
          banked: Duration.zero,
          now: t0.subtract(const Duration(minutes: 5))),
      0,
    );
    expect(
      elapsedSeconds(
          runningSince: t0,
          banked: const Duration(seconds: -5),
          now: t0),
      0,
    );
  });

  test('partial seconds do not round up', () {
    expect(
      elapsedSeconds(
          runningSince: t0,
          banked: Duration.zero,
          now: t0.add(const Duration(milliseconds: 1999))),
      1,
    );
  });
}
