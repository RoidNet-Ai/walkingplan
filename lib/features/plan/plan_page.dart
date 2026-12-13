import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/plans.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/plan.dart';
import '../../core/state/app_state.dart';

class PlanPage extends ConsumerWidget {
  const PlanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = Localizations.localeOf(context).languageCode;
    final plans = ref.watch(plansProvider);
    final progress = ref.watch(walkProvider);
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
                              final isCurrent = index == current;
                              index++;
                              return ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: isCurrent
                                    ? Icon(Icons.play_arrow_rounded,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary)
                                    : const Icon(Icons.circle_outlined, size: 18),
                                title: Text(
                                    Strings.of(context).planRow(day.minutes,
                                        trData(context, day.title(code))),
                                    style: TextStyle(
                                        fontWeight: isCurrent
                                            ? FontWeight.w700
                                            : FontWeight.w400)),
                                trailing: isCurrent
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
