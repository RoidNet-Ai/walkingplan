import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';

class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(builder: (context, box) {
          // A phone turned sideways cannot hold the intro and its button. The
          // bounded case keeps its spacers; the short one scrolls instead of
          // clipping, which is what a release build would do silently.
          final compact = box.maxHeight < 600;
          final content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!compact) const Spacer() else const SizedBox(height: 8),
              Icon(Icons.directions_walk,
                  size: 64, color: theme.colorScheme.primary),
              const SizedBox(height: 24),
              Text(context.tr('welcomeTitle'),
                  style: theme.textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Text(context.tr('welcomeSub'),
                  style: theme.textTheme.bodyLarge),
              const SizedBox(height: 28),
              for (final k in const ['welcomeB1', 'welcomeB2', 'welcomeB3'])
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle_outline,
                          color: theme.colorScheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(context.tr(k),
                              style: theme.textTheme.bodyLarge)),
                    ],
                  ),
                ),
              if (!compact) const Spacer() else const SizedBox(height: 20),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  await ref.read(walkProvider.notifier).setOnboarded();
                  if (context.mounted) context.go('/levels');
                },
                child: Text(context.tr('onboardingDone')),
              ),
            ],
          );
          const pad = EdgeInsets.fromLTRB(24, 24, 24, 32);
          return compact
              ? SingleChildScrollView(padding: pad, child: content)
              : Padding(padding: pad, child: content);
        }),
      ),
    );
  }
}
