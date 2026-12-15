import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import 'package:url_launcher/url_launcher.dart';

import '../../core/billing/billing.dart';
import '../../core/config/app_config.dart';
import '../../core/data/plans.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/plan.dart';

class PaywallArgs {
  const PaywallArgs({this.source = 'home'});
  final String source;
}

/// The one-time unlock. Shown once after onboarding, or when the walker
/// taps a locked day. Never during onboarding, never to subscribers.
///
/// Fail-closed when the store side is missing: with no RevenueCat key or a
/// failed init, paid days stay locked, the free tier stays open, and this
/// page says the unlock is unavailable instead of showing a dead button.
class PaywallPage extends ConsumerStatefulWidget {
  const PaywallPage({super.key, this.args = const PaywallArgs()});
  final PaywallArgs args;

  @override
  ConsumerState<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends ConsumerState<PaywallPage> {
  @override
  void initState() {
    super.initState();
    // Offerings fetched at launch can fail before the store is ready;
    // opening the paywall is the moment to ask again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(billingProvider.notifier).refreshOfferings();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final billing = ref.watch(billingProvider);
    final packages = billing.current?.availablePackages ?? const <Package>[];
    final package = packages.isEmpty ? null : packages.first;
    final paidWeeks = paidPlanWeeks(
        ref.watch(plansProvider).asData?.value ?? const <PlanLevel>[]);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('paywallTitle')),
        leading: IconButton(
          tooltip: context.tr('close'),
          icon: const Icon(Icons.close),
          onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          if (paidWeeks.length >= 2)
            Text(
                context.tr('paywallSub', {
                  'a': '${paidWeeks.first}',
                  'b': '${paidWeeks.last}',
                }),
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.6)),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final k in const ['paywallB1', 'paywallB2', 'paywallB3'])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.check_circle_outline,
                              size: 20, color: theme.colorScheme.primary),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(context.tr(k),
                                  style: theme.textTheme.bodyLarge)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (billing.pro)
            Text(context.tr('paywallThanks'),
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center)
          else if (billing.loading)
            const Center(child: CircularProgressIndicator())
          else if (package == null)
            Column(
              children: [
                Text(context.tr('paywallUnavailable'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () =>
                      ref.read(billingProvider.notifier).refreshOfferings(),
                  child: Text(context.tr('retry')),
                ),
              ],
            )
          else
            FilledButton(
              onPressed: () async {
                final ok =
                    await ref.read(billingProvider.notifier).buy(package);
                if (!context.mounted) return;
                if (ok) {
                  context.pop();
                  return;
                }
                final err = ref.read(billingProvider).error;
                if (err != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.tr('purchaseFailed'))));
                }
              },
              child: Text(
                  '${context.tr('paywallCta')} · ${package.storeProduct.priceString}'),
            ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () async {
              await ref.read(billingProvider.notifier).restore();
              if (!context.mounted) return;
              if (ref.read(billingProvider).pro) context.pop();
            },
            child: Text(context.tr('paywallRestore')),
          ),
          TextButton(
            onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
            child: Text(context.tr('paywallNotNow')),
          ),
          const SizedBox(height: 8),
          Text(context.tr('paywallLegal'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(
                onPressed: () => launchUrl(
                    Uri.parse(AppConfig.privacyPolicyUrl),
                    mode: LaunchMode.externalApplication),
                child: Text(context.tr('privacyPolicy')),
              ),
              TextButton(
                onPressed: () => launchUrl(Uri.parse(AppConfig.termsOfUseUrl),
                    mode: LaunchMode.externalApplication),
                child: Text(context.tr('termsOfUse')),
              ),
            ],
          ),
          Text(
            context.tr('contactPhone', {'phone': AppConfig.contactPhone}),
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
