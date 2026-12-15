// Owner rules from Muhammad's 2026-12-15 evening test of 1.0.1+10:
// banner above the bottom bar, all five ad formats actually placed,
// discount paywall on first close, Syrian WhatsApp button only with no
// number shown, Latin digits, lively scene instead of the empty dial.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('banner sits above the NavigationBar, not under the routed subtree', () {
    final app = read('lib/app.dart');
    final banner = app.indexOf('BannerAdBar()');
    final nav = app.indexOf('NavigationBar(');
    expect(banner, greaterThan(-1));
    expect(nav, greaterThan(banner),
        reason: 'banner must be the first row of the bottom bar');
    expect(app.contains('Expanded(child: _FirstRunGate'), isFalse,
        reason: 'the old builder Column put the banner below the nav bar');
  });

  test('all five ad formats are placed', () {
    expect(read('lib/features/plan/plan_page.dart'), contains('NativeAdCard'));
    expect(read('lib/core/ads/native_ad_card.dart'), contains("tr('adLabel')"));
    expect(read('lib/features/home/home_page.dart'),
        contains('RewardedEntryCard'));
    expect(read('lib/features/plan/plan_page.dart'),
        contains('RewardedEntryCard'));
    expect(read('lib/features/home/home_page.dart'),
        contains('maybeShowInterstitial'));
    expect(read('lib/app.dart'), contains('maybeShowAppOpen'));
  });

  test('closing the first paywall shows the discount offer', () {
    final paywall = read('lib/features/paywall/paywall_page.dart');
    expect(paywall, contains('discount: true'));
    expect(read('lib/core/billing/billing.dart'),
        contains("'pro_lifetime_discount'"));
  });

  test('WhatsApp button only: Syrian number, never displayed, no second number',
      () {
    final lib = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .map((f) => f.readAsStringSync())
        .join('\n');
    expect(lib.contains('905510185488'), isFalse);
    expect(lib.contains('contactPhone'), isFalse);
    final config = read('lib/core/config/app_config.dart');
    expect(RegExp(r"whatsappNumber = '963\d+'").hasMatch(config), isTrue);
    // The number is only used to build the wa.me link.
    expect(RegExp(r"'963\d+'").allMatches(lib).length, 1);
  });

  test('discount title fits one line and theme chips cannot wrap', () {
    final strings = read('lib/core/l10n/strings.dart');
    expect(strings, contains("'discountTitle': 'A smaller price'"));
    final settings = read('lib/features/settings/settings_page.dart');
    expect(settings, contains('ChoiceChip'));
    expect(settings, contains('softWrap: false'));
    expect(settings.contains('SegmentedButton'), isFalse);
    // List bottom padding so the banner never clips the last row.
    expect(settings, contains('EdgeInsets.fromLTRB(16, 16, 16, 40)'));
  });

  test('home is a living scene, not the empty dial', () {
    final home = read('lib/features/home/home_page.dart');
    expect(home, contains('WalkScene'));
    expect(home.contains('_Dial'), isFalse);
  });
}
