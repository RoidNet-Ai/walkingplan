import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/billing/billing.dart';
import 'core/l10n/strings.dart';
import 'core/ads/ads_init.dart';
import 'core/ads/banner_ad_bar.dart';
import 'core/ads/fullscreen_ads.dart';
import 'core/state/app_state.dart';
import 'core/theme/app_theme.dart';
import 'features/about/disclaimer_page.dart';
import 'features/home/home_page.dart';
import 'features/levels/levels_page.dart';
import 'features/onboarding/onboarding_page.dart';
import 'features/paywall/paywall_page.dart';
import 'features/plan/plan_page.dart';
import 'features/settings/settings_page.dart';
import 'features/walk/walk_page.dart';

final _router = GoRouter(
  initialLocation: '/home',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _Shell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/home', builder: (_, _) => const HomePage())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/plan', builder: (_, _) => const PlanPage())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
          ],
        ),
      ],
    ),
    GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
    GoRoute(path: '/levels', builder: (_, _) => const LevelsPage()),
    GoRoute(path: '/disclaimer', builder: (_, _) => const DisclaimerPage()),
    GoRoute(
      path: '/paywall',
      builder: (_, state) =>
          PaywallPage(args: state.extra as PaywallArgs? ?? const PaywallArgs()),
    ),
    GoRoute(
      path: '/walk',
      builder: (_, state) => WalkPage(args: state.extra as WalkArgs),
    ),
  ],
);

class WalkingPlanApp extends ConsumerWidget {
  const WalkingPlanApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(walkProvider);
    final billing = ref.watch(billingProvider); // starts billing
    AdsInit.pro = billing.pro; // pro removes every ad
    final systemLang =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final lang = progress.localeCode == 'system'
        ? systemLang
        : progress.localeCode;
    final arabic = lang == 'ar';
    final mode = switch (progress.themeCode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    return MaterialApp.router(
      routerConfig: _router,
      onGenerateTitle: (ctx) => ctx.tr('appName'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.light, arabic: arabic),
      darkTheme: AppTheme.build(Brightness.dark, arabic: arabic),
      themeMode: mode,
      locale: progress.localeCode == 'system'
          ? null
          : Locale(progress.localeCode),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) {
        // The system bars take the app's own surface, so the page does not
        // start inside a grey band that belongs to the system.
        final dark = Theme.of(context).brightness == Brightness.dark;
        final surface = Theme.of(context).scaffoldBackgroundColor;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: surface,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
            statusBarBrightness: dark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: surface,
            systemNavigationBarIconBrightness: dark
                ? Brightness.light
                : Brightness.dark,
          ),
          child: _FirstRunGate(child: child!),
        );
      },
    );
  }
}

/// Routes a first-time user through onboarding, the level picker and the
/// health note once, in that order.
class _FirstRunGate extends ConsumerStatefulWidget {
  const _FirstRunGate({required this.child});
  final Widget child;

  @override
  ConsumerState<_FirstRunGate> createState() => _FirstRunGateState();
}

class _FirstRunGateState extends ConsumerState<_FirstRunGate>
    with WidgetsBindingObserver {
  DateTime? _backgroundAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AdsInit.whenReady().then((_) => FullscreenAds.preload());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _backgroundAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final since = _backgroundAt;
      _backgroundAt = null;
      final progress = ref.read(walkProvider);
      final pastFirstRun = progress.onboarded &&
          progress.hasPlan &&
          progress.disclaimerAccepted;
      // Warm resume only, past first run, capped inside. Never cold start,
      // never over onboarding or the paywall.
      final loc = _router.routeInformationProvider.value.uri.path;
      final blocked = const {'/onboarding', '/levels', '/disclaimer', '/paywall', '/walk'}
          .contains(loc);
      if (since != null && pastFirstRun && !blocked) {
        FullscreenAds.maybeShowAppOpen(DateTime.now().difference(since));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(walkProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final loc = _router.routeInformationProvider.value.uri.path;
      if (!progress.onboarded) {
        if (loc != '/onboarding') _router.go('/onboarding');
      } else if (!progress.hasPlan) {
        if (loc != '/levels') _router.go('/levels');
      } else if (!progress.disclaimerAccepted) {
        if (loc != '/disclaimer') _router.go('/disclaimer');
      }
    });
    return widget.child;
  }
}

class _Shell extends ConsumerStatefulWidget {
  const _Shell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<_Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<_Shell> {
  DateTime? _lastBack;
  StatefulNavigationShell get shell => widget.shell;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (shell.currentIndex != 0) {
          shell.goBranch(0);
          return;
        }
        final now = DateTime.now();
        if (_lastBack != null &&
            now.difference(_lastBack!) < const Duration(seconds: 2)) {
          SystemNavigator.pop();
          return;
        }
        _lastBack = now;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            content: Text(context.tr('pressBackAgain')),
          ),
        );
      },
      child: Scaffold(
        body: shell,
        // Banner ABOVE the bottom navigation bar (owner rule 2026-12-15).
        // It used to sit in the MaterialApp builder under the whole routed
        // subtree, which put it below the NavigationBar at the very bottom
        // of the screen. Here it is the first row of the bottom bar itself.
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!ref.watch(billingProvider).pro) const BannerAdBar(),
            NavigationBar(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: (i) =>
              shell.goBranch(i, initialLocation: i == shell.currentIndex),
              destinations: [
            NavigationDestination(
              icon: const Icon(Icons.directions_walk_outlined),
              selectedIcon: const Icon(Icons.directions_walk),
              label: context.tr('tabToday'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.calendar_view_week_outlined),
              selectedIcon: const Icon(Icons.calendar_view_week),
              label: context.tr('tabPlan'),
            ),
              NavigationDestination(
                icon: const Icon(Icons.settings_outlined),
                selectedIcon: const Icon(Icons.settings),
                label: context.tr('tabSettings'),
              ),
            ],
            ),
          ],
        ),
      ),
    );
  }
}
