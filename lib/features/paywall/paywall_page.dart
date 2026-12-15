import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/billing/billing.dart';
import '../../core/config/app_config.dart';
import '../../core/data/plans.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/plan.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/walk_scene.dart';

class PaywallArgs {
  const PaywallArgs({this.source = 'home', this.discount = false});
  final String source;

  /// True for the discount offer shown when the first paywall is closed.
  final bool discount;
}

/// The one-time unlock. Shown once after onboarding, or when the walker
/// taps a locked day. Never during onboarding, never to subscribers.
///
/// Closing the FIRST paywall immediately shows the discount offer with the
/// real pro_lifetime_discount price from the offerings; closing that goes
/// home (owner rule 2026-12-15).
///
/// Fail-closed when the store side is missing: paid days stay locked, the
/// free tier stays open, and this page says the unlock is unavailable with
/// a retry instead of showing a dead button.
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(billingProvider.notifier).refreshOfferings();
    });
  }

  void _close() {
    final firstPaywall = widget.args.source == 'onboarding' && !widget.args.discount;
    if (firstPaywall && !ref.read(billingProvider).pro) {
      context.pushReplacement('/paywall',
          extra: const PaywallArgs(source: 'onboarding', discount: true));
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final billing = ref.watch(billingProvider);
    final discount = widget.args.discount;
    final package = billing.packageFor(
        discount ? BillingConfig.lifetimeDiscount : BillingConfig.lifetime);
    final regular = billing.packageFor(BillingConfig.lifetime);
    final paidWeeks = paidPlanWeeks(
        ref.watch(plansProvider).asData?.value ?? const <PlanLevel>[]);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr(discount ? 'discountTitle' : 'paywallTitle'),
          maxLines: 1,
          softWrap: false,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
        ),
        leading: IconButton(
          tooltip: context.tr('close'),
          icon: const Icon(Icons.close),
          onPressed: _close,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const WalkScene(height: 170),
          const SizedBox(height: 18),
          if (discount)
            Text(context.tr('discountSub'), style: theme.textTheme.bodyLarge)
          else if (paidWeeks.length >= 2)
            Text(
                context.tr('paywallSub', {
                  'a': '${paidWeeks.first}',
                  'b': '${paidWeeks.last}',
                }),
                style: theme.textTheme.bodyLarge),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final k in const ['paywallB1', 'paywallB2', 'paywallB3'])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle,
                              size: 26, color: AppColors.greenSoft),
                          const SizedBox(width: 12),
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
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center)
          else if (billing.loading)
            const Center(child: CircularProgressIndicator())
          else if (package == null)
            Column(
              children: [
                Text(context.tr('paywallUnavailable'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.read(billingProvider.notifier).refreshOfferings(),
                  icon: const Icon(Icons.refresh),
                  label: Text(context.tr('retry')),
                ),
              ],
            )
          else ...[
            if (discount && regular != null)
              Center(
                child: Text(
                  regular.storeProduct.priceString,
                  style: theme.textTheme.titleLarge?.copyWith(
                    decoration: TextDecoration.lineThrough,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () async {
                final ok =
                    await ref.read(billingProvider.notifier).buy(package);
                if (!context.mounted) return;
                if (ok) {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/home');
                  }
                  return;
                }
                final err = ref.read(billingProvider).error;
                if (err != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.tr('purchaseFailed'))));
                }
              },
              child: Text(
                  '${context.tr(discount ? 'discountCta' : 'paywallCta')} · ${package.storeProduct.priceString}'),
            ),
          ],
          const SizedBox(height: 10),
          TextButton(
            onPressed: () async {
              await ref.read(billingProvider.notifier).restore();
              if (!context.mounted) return;
              if (ref.read(billingProvider).pro) _close();
            },
            child: Text(context.tr('paywallRestore')),
          ),
          TextButton(
            onPressed: _close,
            child: Text(
                context.tr(discount ? 'discountNotNow' : 'paywallNotNow')),
          ),
          const SizedBox(height: 8),
          Text(context.tr('paywallLegal'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium),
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
        ],
      ),
    );
  }
}
