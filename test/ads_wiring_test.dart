import 'dart:io';

import 'package:walkingplan/core/ads/ad_config.dart';
import 'package:walkingplan/core/ads/ads_init.dart';
import 'package:walkingplan/core/ads/banner_ad_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The ads path is only real if the identifiers are, and the fleet has 49 apps
/// where the SDK never initialised and nothing failed. These tests fail when an
/// id is absent, is Google's test publisher, or is wired into one place and not
/// the others, and they drive the bootstrap through a refusal and a success.
void main() {
  group('the committed identifiers are real', () {
    test('every id is a real AdMob id, not the test publisher', () {
      expect(
        AdConfig.isReal(AdConfig.androidAppId),
        isTrue,
        reason: 'android app id: ${AdConfig.androidAppId}',
      );
      expect(
        AdConfig.isReal(AdConfig.iosAppId),
        isTrue,
        reason: 'ios app id: ${AdConfig.iosAppId}',
      );
      expect(
        AdConfig.isReal(AdConfig.androidBannerUnitId),
        isTrue,
        reason: 'android banner unit: ${AdConfig.androidBannerUnitId}',
      );
      expect(
        AdConfig.isReal(AdConfig.iosBannerUnitId),
        isTrue,
        reason: 'ios banner unit: ${AdConfig.iosBannerUnitId}',
      );
      for (final id in [
        AdConfig.androidRewardedUnitId,
        AdConfig.iosRewardedUnitId,
        AdConfig.androidInterstitialUnitId,
        AdConfig.iosInterstitialUnitId,
        AdConfig.androidAppOpenUnitId,
        AdConfig.iosAppOpenUnitId,
        AdConfig.androidNativeUnitId,
        AdConfig.iosNativeUnitId,
      ]) {
        expect(AdConfig.isReal(id), isTrue, reason: 'unit id: $id');
        expect(id, startsWith('ca-app-pub-1953373847953177/'));
      }
      expect(AdConfig.isConfigured, isTrue);
    });

    test(
      'a proof build asks for sample units only, a store build for none',
      () {
        final effective = <String, String>{
          'banner': AdConfig.bannerUnitId,
          'rewarded': AdConfig.rewardedUnitId,
          'interstitial': AdConfig.interstitialUnitId,
          'appOpen': AdConfig.appOpenUnitId,
          'native': AdConfig.nativeUnitId,
        };
        for (final entry in effective.entries) {
          if (AdConfig.proofMode) {
            expect(
              entry.value,
              startsWith(AdConfig.testPublisher),
              reason:
                  '${entry.key}: a proof build asks Google\'s sample unit, '
                  'never a real one from an emulator with no traffic',
            );
          } else {
            expect(
              entry.value,
              startsWith('ca-app-pub-1953373847953177/'),
              reason: '${entry.key}: a store build asks the real unit',
            );
          }
        }
      },
    );

    test('an absent, malformed or test id is refused', () {
      expect(AdConfig.isReal(''), isFalse);
      // A proof build is the one build where a sample unit is the point, and the
      // flag is compiled out of a release, so this refusal is every build that
      // can ship.
      if (!AdConfig.proofMode) {
        expect(
          AdConfig.isReal('ca-app-pub-3940256099942544/6300978111'),
          isFalse,
        );
      }
      expect(AdConfig.isReal('ca-app-pub-1953373847953177~'), isFalse);
      expect(AdConfig.isReal('not-an-id'), isFalse);
    });

    test('Android gets the id through the placeholder, from the property', () {
      final props = File('android/gradle.properties').readAsStringSync();
      expect(
        props,
        contains('ADMOB_APP_ID_ANDROID=${AdConfig.androidAppId}'),
        reason: 'the app id is not in android/gradle.properties',
      );

      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      expect(gradle, contains('ADMOB_APP_ID_ANDROID'));
      expect(
        gradle,
        contains('manifestPlaceholders["admobAppId"] = admobAppId'),
        reason: 'the placeholder is not set for every build type',
      );
      expect(
        gradle,
        contains('ca-app-pub-3940256099942544'),
        reason: 'the build does not refuse the test publisher',
      );

      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest, contains('com.google.android.gms.ads.APPLICATION_ID'));
      expect(
        manifest,
        contains(r'android:value="${admobAppId}"'),
        reason: 'the manifest does not read the placeholder',
      );
    });

    test('iOS gets the id from the xcconfig through Info.plist', () {
      final cfg = File('ios/Flutter/AdMob.xcconfig').readAsStringSync();
      expect(cfg, contains('ADMOB_APP_ID = ${AdConfig.iosAppId}'));

      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist, contains('<key>GADApplicationIdentifier</key>'));
      expect(plist, contains(r'<string>$(ADMOB_APP_ID)</string>'));

      for (final f in [
        'ios/Flutter/Debug.xcconfig',
        'ios/Flutter/Release.xcconfig',
      ]) {
        expect(
          File(f).readAsStringSync(),
          contains('#include "AdMob.xcconfig"'),
          reason: '$f does not include the AdMob id',
        );
      }
    });
  });

  group('the bootstrap refuses instead of erroring', () {
    setUp(() {
      AdsInit.adsReady.value = false;
      AdsInit.error = null;
    });

    test(
      'an unconfigured build turns ads off and never touches the SDK',
      () async {
        var asked = false;
        var initialised = false;
        final state = await AdsInit.start(
          configured: false,
          askConsent: () async {
            asked = true;
            return true;
          },
          initialize: () async {
            initialised = true;
          },
        );
        expect(state, AdsState.unconfigured);
        expect(asked, isFalse);
        expect(initialised, isFalse);
        expect(AdsInit.adsReady.value, isFalse);
      },
    );

    test('an initialize that fails leaves ads off and records why', () async {
      final state = await AdsInit.start(
        configured: true,
        askConsent: () async => true,
        initialize: () async => throw StateError('Missing application ID'),
      );
      expect(state, AdsState.initFailed);
      expect(AdsInit.adsReady.value, isFalse);
      expect(AdsInit.error, contains('Missing application ID'));
      expect(AdsInit.logLine, contains('initFailed'));
    });

    test('consent refused keeps ads off', () async {
      final state = await AdsInit.start(
        configured: true,
        askConsent: () async => false,
        initialize: () async {},
      );
      expect(state, AdsState.consentDenied);
      expect(AdsInit.adsReady.value, isFalse);
    });

    test(
      'a consent call that throws and holds no stored consent keeps ads off',
      () async {
        final state = await AdsInit.start(
          configured: true,
          askConsent: () async => throw StateError('no network'),
          canRequestAds: () async => false,
          initialize: () async {},
        );
        expect(state, AdsState.consentDenied);
        expect(AdsInit.error, contains('no network'));
        expect(AdsInit.adsReady.value, isFalse);
      },
    );

    test(
      'a consent update that errors still serves when the SDK holds consent',
      () async {
        var initialised = false;
        final state = await AdsInit.start(
          configured: true,
          askConsent: () async => throw StateError('consent 3: timeout'),
          canRequestAds: () async => true,
          initialize: () async {
            initialised = true;
          },
        );
        expect(
          state,
          AdsState.ready,
          reason:
              'Google says to check canRequestAds() when consent gathering '
              'errors, not to assume no consent',
        );
        expect(initialised, isTrue);
        expect(AdsInit.adsReady.value, isTrue);
        expect(AdsInit.error, contains('consent 3'));
      },
    );

    test('consent then a successful initialize turns ads on', () async {
      final state = await AdsInit.start(
        configured: true,
        askConsent: () async => true,
        initialize: () async {},
      );
      expect(state, AdsState.ready);
      expect(AdsInit.adsReady.value, isTrue);
      expect(AdsInit.logLine, 'AdsInit: ready');
    });
  });

  // ATT was removed fleet-wide: no AppTrackingTransparency, no prompt, and no
  // NSUserTrackingUsageDescription. The old test asserted all three existed, so it
  // went red the moment they were removed - and a test that quietly stopped
  // checking would have gone green on a build that put them back. This asserts the
  // absence instead, in the source and in the manifest, so either mistake fails.
  test('the ads SDK initialises without asking for tracking permission', () {
    final src = File('lib/core/ads/ads_init.dart').readAsStringSync();
    expect(src, isNot(contains('AppTrackingTransparency')));
    expect(
      src,
      isNot(contains('requestTrackingAuthorization')),
      reason: 'no ATT prompt: ads are non-personalised and no tracking is asked for',
    );
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(
      plist,
      isNot(contains('NSUserTrackingUsageDescription')),
      reason:
          'a usage description with no prompt behind it is a review liability',
    );
    expect(plist, contains('SKAdNetworkItems'));
    final privacy = File('ios/Runner/PrivacyInfo.xcprivacy').readAsStringSync();
    expect(privacy, contains('googleads.g.doubleclick.net'));
    expect(privacy, contains('googlesyndication.com'));
    expect(
      privacy,
      isNot(contains('<key>NSPrivacyTracking</key>\n\t<true/>')),
      reason: 'the manifest must not declare tracking',
    );
  });

  testWidgets('the banner takes no space until an ad has loaded', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: BannerAdBar())),
    );
    await tester.pump();
    expect(
      tester.getSize(find.byType(BannerAdBar)),
      Size.zero,
      reason: 'an unfilled banner must not leave an empty box',
    );
  });
}
