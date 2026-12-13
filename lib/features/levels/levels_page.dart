import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/billing/billing.dart';
import '../../core/data/plans.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/plan.dart';
import '../../core/state/app_state.dart';
import '../paywall/paywall_page.dart';

class LevelsPage extends ConsumerWidget {
  const LevelsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = Localizations.localeOf(context).languageCode;
    final plans = ref.watch(plansProvider);
    final billing = ref.watch(billingProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('chooseLevelTitle'))),
      body: plans.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(context.tr('retry'))),
        data: (levels) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(context.tr('chooseLevelSub'),
                style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 20),
            for (final PlanLevel level in levels)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      // Free plan stays free; the other two are the one-time
                      // unlock, and only gated once billing is configured.
                      if (billing.gating && level.id != 'zero') {
                        await context.push('/paywall',
                            extra: const PaywallArgs(source: 'levels'));
                        return;
                      }
                      await ref.read(walkProvider.notifier).chooseLevel(level.id);
                      if (!context.mounted) return;
                      final accepted =
                          ref.read(walkProvider).disclaimerAccepted;
                      context.go(accepted ? '/home' : '/disclaimer');
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  trData(context, level.name(code)),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              if (billing.gating && level.id != 'zero')
                                Icon(Icons.lock_outline,
                                    size: 20,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(trData(context, level.summary(code)),
                              style: Theme.of(context).textTheme.bodyMedium),
                          const SizedBox(height: 10),
                          Text(
                            context.tr('planMeta', {
                              'weeks': '${level.weeks.length}',
                              'days': '${level.totalDays}',
                            }),
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
