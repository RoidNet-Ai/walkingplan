import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/billing/billing.dart';
import '../../core/billing/gating.dart';
import '../../core/data/plans.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/plan.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/locked_day.dart';

class PlanPage extends ConsumerWidget {
  const PlanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = Localizations.localeOf(context).languageCode;
    final plans = ref.watch(plansProvider);
    final progress = ref.watch(walkProvider);
    final billing = ref.watch(billingProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('planTitle')),
        actions: [
          IconButton(
            tooltip: context.tr('planChangeLevel'),
            icon: const Icon(Icons.tune),
            onPressed: () => context.go('/levels'),
          ),
        ],
      ),
      body: plans.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(context.tr('retry'))),
        data: (levels) {
          final level = levelById(levels, progress.levelId);
          if (level == null) {
            return Center(child: Text(context.tr('chooseLevelTitle')));
          }
          var index = 0;
          final current = progress.nextSlot;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(trData(context, level.name(code)),
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(trData(context, level.summary(code)),
                        style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 4),
                    Text(
                      freeLockedLabel(
                        context,
                        total: level.totalDays,
                        unlocked: unlockedDaysFor(
                          level,
                          pro: billing.pro,
                          rewardedExtra:
                              progress.rewardedExtra[level.id] ?? 0,
                        ),
                      ),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
              for (final week in level.weeks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              Strings.of(context).weekTitle(week.number),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(trData(context, week.focus(code)),
                              style: Theme.of(context).textTheme.bodyMedium),
                          const SizedBox(height: 8),
                          for (final PlanDay day in week.days)
                            Builder(builder: (_) {
                              final slotIndex = index;
                              final isCurrent = slotIndex == current;
                              final unlocked = isDayUnlocked(
                                level,
                                slotIndex,
                                pro: billing.pro,
                                rewardedExtra:
                                    progress.rewardedExtra[level.id] ?? 0,
                              );
                              index++;
                              return ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                onTap: unlocked
                                    ? null
                                    : () => showModalBottomSheet<void>(
                                          context: context,
                                          builder: (sheetContext) => Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                                20, 20, 20, 28),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                Text(
                                                  sheetContext
                                                      .tr('lockedTitle'),
                                                  style: Theme.of(sheetContext)
                                                      .textTheme
                                                      .titleLarge
                                                      ?.copyWith(
                                                          fontWeight:
                                                              FontWeight.w700),
                                                ),
                                                const SizedBox(height: 8),
                                                Text(sheetContext
                                                    .tr('lockedBody')),
                                                const SizedBox(height: 16),
                                                LockedDayActions(
                                                    levelId: level.id),
                                              ],
                                            ),
                                          ),
                                        ),
                                leading: !unlocked
                                    ? Icon(Icons.lock_outline,
                                        size: 18,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary)
                                    : isCurrent
                                        ? Icon(Icons.play_arrow_rounded,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary)
                                        : const Icon(Icons.circle_outlined,
                                            size: 18),
                                title: Text(
                                    Strings.of(context).planRow(day.minutes,
                                        trData(context, day.title(code))),
                                    style: TextStyle(
                                        fontWeight: isCurrent
                                            ? FontWeight.w700
                                            : FontWeight.w400)),
                                trailing: !unlocked
                                    ? Text(context.tr('lockedTag'),
                                        style: TextStyle(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                            fontWeight: FontWeight.w600))
                                    : isCurrent
                                        ? Text(context.tr('planCurrent'),
                                            style: TextStyle(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary,
                                                fontWeight: FontWeight.w600))
                                        : null,
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
