import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/roidnet_settings_section.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // No handler available; ignore.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(walkProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settingsTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.brightness_6_outlined),
                  title: Text(context.tr('settingsTheme')),
                ),
                // Three labels need the card's width. Inside the tile's
                // subtitle the English "System" broke in the middle into
                // "Syste m" and the checkmark took the room it needed; the
                // Arabic labels are shorter, so nothing showed it until the
                // English frames were captured.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Row(
                    children: [
                      for (final (value, key) in const [
                        ('system', 'themeSystem'),
                        ('light', 'themeLight'),
                        ('dark', 'themeDark'),
                      ]) ...[
                        Expanded(
                          child: ChoiceChip(
                            label: SizedBox(
                              width: double.infinity,
                              child: Text(
                                context.tr(key),
                                maxLines: 1,
                                softWrap: false,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w700),
                              ),
                            ),
                            selected: progress.themeCode == value,
                            showCheckmark: false,
                            onSelected: (_) => ref
                                .read(walkProvider.notifier)
                                .setTheme(value),
                          ),
                        ),
                        if (value != 'dark') const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.language),
                  title: Text(context.tr('settingsLanguage')),
                  subtitle: DropdownButton<String>(
                    value: progress.localeCode,
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    items: [
                      DropdownMenuItem(
                          value: 'system',
                          child: Text(context.tr('langSystem'))),
                      const DropdownMenuItem(
                          value: 'en', child: Text('English')),
                      const DropdownMenuItem(
                          value: 'ar', child: Text('العربية')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        ref.read(walkProvider.notifier).setLocale(v);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.swap_horiz),
                  title: Text(context.tr('changeLevel')),
                  onTap: () => context.go('/levels'),
                ),
                ListTile(
                  leading: const Icon(Icons.directions_walk_outlined),
                  title: Text(context
                      .plural('totalWalks', progress.doneDates.length)),
                ),
                Builder(
                  builder: (tileContext) => ListTile(
                    leading: const Icon(Icons.share_outlined),
                    title: Text(context.tr('share')),
                    onTap: () {
                      // sharePositionOrigin: iPad share-sheet anchor.
                      final box =
                          tileContext.findRenderObject() as RenderBox?;
                      SharePlus.instance.share(ShareParams(
                        text: AppConfig.playStoreUrl,
                        sharePositionOrigin: box != null
                            ? box.localToGlobal(Offset.zero) & box.size
                            : null,
                      ));
                    },
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.star_outline),
                  title: Text(context.tr('rate')),
                  onTap: () async {
                    try {
                      final r = InAppReview.instance;
                      if (await r.isAvailable()) {
                        await r.requestReview();
                      } else {
                        await r.openStoreListing(
                            appStoreId: '', microsoftStoreId: '');
                      }
                    } catch (_) {
                      // Store not available yet.
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: Text(context.tr('settingsAbout')),
                  onTap: () => context.push('/disclaimer'),
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(context.tr('privacyPolicy')),
                  onTap: () => _openUrl(AppConfig.privacyPolicyUrl),
                ),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(context.tr('termsOfUse')),
                  onTap: () => _openUrl(AppConfig.termsOfUseUrl),
                ),
                ListTile(
                  leading: const Icon(Icons.delete_forever_outlined),
                  title: Text(context.tr('settingsReset')),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      content: Text(ctx.tr('settingsResetConfirm')),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(ctx.tr('cancel'))),
                        FilledButton(
                          onPressed: () async {
                            Navigator.pop(ctx);
                            await ref.read(walkProvider.notifier).resetAll();
                            if (context.mounted) context.go('/onboarding');
                          },
                          child: Text(ctx.tr('settingsResetYes')),
                        ),
                      ],
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: Text(context.tr('settingsPrivacy')),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(ctx.tr('settingsPrivacy')),
                      content: Text(ctx.tr('settingsPrivacyBody')),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(ctx.tr('ok'))),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const RoidnetSettingsSection(skip: {'rate', 'share', 'privacy', 'terms'}),
        ],
      ),
    );
  }
}
