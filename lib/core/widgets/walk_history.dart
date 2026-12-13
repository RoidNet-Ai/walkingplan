import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

/// The last two weeks at a glance: one small bar per day, filled when a walk
/// was finished that day.
///
/// It exists because the complaint people leave about the walking apps we are
/// up against is that the app counts for them but never shows them a pattern:
/// "please can we have the graph back, it helps to see patterns". A single
/// number of walks is not a pattern; fourteen days side by side is.
class WalkHistoryStrip extends StatelessWidget {
  const WalkHistoryStrip({
    super.key,
    required this.doneDates,
    this.today,
    this.days = 14,
  });

  /// Finished walks, as `yyyy-MM-dd`.
  final List<String> doneDates;
  final DateTime? today;
  final int days;

  /// Which of the [days] ending at [today] had a finished walk. Pure, so the
  /// arithmetic is tested without pumping a widget.
  static List<bool> flags(List<String> doneDates, DateTime today, int days) {
    final done = doneDates.toSet();
    final base = DateTime(today.year, today.month, today.day);
    return List<bool>.generate(days, (i) {
      final d = base.subtract(Duration(days: days - 1 - i));
      return done.contains(_key(d));
    });
  }

  static String _key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final now = today ?? DateTime.now();
    final marks = flags(doneDates, now, days);
    final theme = Theme.of(context);
    final on = theme.colorScheme.primary;
    final off = theme.colorScheme.onSurface.withValues(alpha: 0.12);
    final walked = marks.where((m) => m).length;
    final s = Strings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('historyTitle'),
                style: theme.textTheme.labelLarge,
              ),
            ),
            Text(
              context.tr('historyDays', {'n': '$walked'}),
              style: theme.textTheme.labelLarge
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < days; i++) ...[
              Expanded(
                child: Semantics(
                  label: marks[i]
                      ? context.tr('historyDone')
                      : context.tr('historyNone'),
                  // Every bar is the same height. A taller bar would read as
                  // "walked further", and this strip only knows walked or not.
                  child: Container(
                    key: ValueKey('history-bar-$i'),
                    height: 22,
                    decoration: BoxDecoration(
                      color: marks[i] ? on : off,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              if (i != days - 1) const SizedBox(width: 3),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Text(
            s.d(context.tr('historyToday')),
            style: theme.textTheme.labelSmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
