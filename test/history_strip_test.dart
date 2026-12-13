import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:walkingplan/core/l10n/strings.dart';
import 'package:walkingplan/core/widgets/walk_history.dart';

void main() {
  final today = DateTime(2026, 12, 13);

  group('which days count as walked', () {
    test('a finished walk fills its own day and nothing else', () {
      final flags = WalkHistoryStrip.flags(['2026-12-13'], today, 14);
      expect(flags.length, 14);
      expect(flags.where((f) => f).length, 1);
      expect(flags.last, isTrue, reason: 'today is the last bar');
    });

    test('a walk older than the window is not shown', () {
      final flags = WalkHistoryStrip.flags(['2026-11-01'], today, 14);
      expect(flags.where((f) => f).isEmpty, isTrue);
    });

    test('a walk exactly on the first day of the window is shown', () {
      // 14 days ending today: 2026-11-30 .. 2026-12-13
      final flags = WalkHistoryStrip.flags(['2026-11-30'], today, 14);
      expect(flags.first, isTrue);
    });

    test('repeated dates cannot fill a day twice', () {
      final flags = WalkHistoryStrip.flags(
          ['2026-12-12', '2026-12-12', '2026-12-12'], today, 14);
      expect(flags.where((f) => f).length, 1);
    });
  });

  testWidgets('the strip draws one bar per day and counts the walked ones',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: WalkHistoryStrip(
          doneDates: const ['2026-12-11', '2026-12-13'],
          today: today,
        ),
      ),
    ));
    for (var i = 0; i < 14; i++) {
      expect(find.byKey(ValueKey('history-bar-$i')), findsOneWidget);
    }
    expect(find.text('Days walked: 2'), findsOneWidget);
    expect(find.text('Last 14 days'), findsOneWidget);
  });

  test('the strip speaks Arabic when the table says so', () {
    expect(Strings('ar').t('historyTitle'), 'آخر أربعة عشر يومًا');
    expect(Strings('ar').t('historyDays', {'n': '٣'}), 'أيام فيها مشي: ٣');
  });
}
