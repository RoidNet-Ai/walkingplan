import 'package:flutter/foundation.dart';

/// The AdMob identifiers this app is wired to, read from its own record on
/// account pub-1953373847953177.
///
/// They are committed here rather than passed in at build time. The fleet's
/// silent failure was a build that fell back to Google's test publisher: it
/// looked wired, served nothing and earned nothing. There is no fallback here.
/// [isConfigured] is the one thing the rest of the app reads, and an id that is
/// missing, malformed or Google's test publisher turns ads off.
class AdConfig {
  AdConfig._();

  /// Google's test publisher. Nothing in this app may point at it.
  static const String testPublisher = 'ca-app-pub-3940256099942544';

  /// The app records: walkingplan, Android ca-app-pub-1953373847953177~1478497841
  /// and iOS ca-app-pub-1953373847953177~4188421663.
  static const String androidAppId = 'ca-app-pub-1953373847953177~1478497841';
  static const String iosAppId = 'ca-app-pub-1953373847953177~4188421663';

  /// Every unit of each record, live-verified 2026-12-15 (AdMob run
  /// 49543321580): banner, rewarded (unlocks one extra plan day),
  /// interstitial (after a finished walk, capped), app open (warm resume
  /// only) and native (inside the plan list, labelled Ad).
  static const String androidBannerUnitId =
      'ca-app-pub-1953373847953177/8624866836';
  static const String iosBannerUnitId =
      'ca-app-pub-1953373847953177/2875339999';
  static const String androidRewardedUnitId =
      'ca-app-pub-1953373847953177/1753830012';
  static const String iosRewardedUnitId =
      'ca-app-pub-1953373847953177/6952692511';
  static const String androidInterstitialUnitId =
      'ca-app-pub-1953373847953177/9165416172';
  static const String iosInterstitialUnitId =
      'ca-app-pub-1953373847953177/7305539597';
  static const String androidAppOpenUnitId =
      'ca-app-pub-1953373847953177/6539252832';
  static const String iosAppOpenUnitId =
      'ca-app-pub-1953373847953177/1562258320';
  static const String androidNativeUnitId =
      'ca-app-pub-1953373847953177/7497111288';
  static const String iosNativeUnitId =
      'ca-app-pub-1953373847953177/3366294581';

  /// Set by the ATT answer on iOS: authorised means personalised ads may
  /// be requested; anything else is non-personalised only.
  static bool nonPersonalized = true;

  static bool get isIos => defaultTargetPlatform == TargetPlatform.iOS;

  static String get appId => isIos ? iosAppId : androidAppId;

  /// Proof builds (ADMOB_PROOF=true) serve Google's public sample units for
  /// every format, so a device run proves the ad path end to end - SDK ready,
  /// request made, creative drawn - without asking a real unit for a creative
  /// from an emulator with no traffic, and without depending on live fill. A
  /// release build cannot take this path: the flag and kReleaseMode are both
  /// compile-time constants, so this is not an unused branch, it is compiled out.
  static const bool proofMode =
      bool.fromEnvironment('ADMOB_PROOF') && !kReleaseMode;

  // Google's public sample units, one per format and platform, from
  // developers.google.com/admob/{android,ios}/test-ads. Every format takes its
  // sample in a proof build, not just the banner: a device run must never ask a
  // real unit for a creative from an emulator with no traffic, and a sample unit
  // always fills, so the lane proves request and render instead of live fill.
  static const String _proofBannerAndroid =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _proofBannerIos =
      'ca-app-pub-3940256099942544/2934735716';
  static const String _proofRewardedAndroid =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _proofRewardedIos =
      'ca-app-pub-3940256099942544/1712485313';
  static const String _proofInterstitialAndroid =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _proofInterstitialIos =
      'ca-app-pub-3940256099942544/4411468910';
  static const String _proofAppOpenAndroid =
      'ca-app-pub-3940256099942544/9257395921';
  static const String _proofAppOpenIos =
      'ca-app-pub-3940256099942544/5575463023';
  static const String _proofNativeAndroid =
      'ca-app-pub-3940256099942544/2247696110';
  static const String _proofNativeIos =
      'ca-app-pub-3940256099942544/3986624511';

  static String get bannerUnitId => proofMode
      ? (isIos ? _proofBannerIos : _proofBannerAndroid)
      : (isIos ? iosBannerUnitId : androidBannerUnitId);
  static String get rewardedUnitId => proofMode
      ? (isIos ? _proofRewardedIos : _proofRewardedAndroid)
      : (isIos ? iosRewardedUnitId : androidRewardedUnitId);
  static String get interstitialUnitId => proofMode
      ? (isIos ? _proofInterstitialIos : _proofInterstitialAndroid)
      : (isIos ? iosInterstitialUnitId : androidInterstitialUnitId);
  static String get appOpenUnitId => proofMode
      ? (isIos ? _proofAppOpenIos : _proofAppOpenAndroid)
      : (isIos ? iosAppOpenUnitId : androidAppOpenUnitId);
  static String get nativeUnitId => proofMode
      ? (isIos ? _proofNativeIos : _proofNativeAndroid)
      : (isIos ? iosNativeUnitId : androidNativeUnitId);

  /// True only when every identifier this app uses is a real one.
  /// Capture builds run with ads off: a store screenshot may not carry an ad.
  /// Defaults to false, so only the screenshot job turns it on.
  static const bool captureMode =
      bool.fromEnvironment('CAPTURE_MODE') && !kReleaseMode;

  static bool get isConfigured =>
      !captureMode &&
      isReal(androidAppId) &&
      isReal(iosAppId) &&
      isReal(androidBannerUnitId) &&
      isReal(iosBannerUnitId) &&
      isReal(androidRewardedUnitId) &&
      isReal(iosRewardedUnitId) &&
      isReal(androidInterstitialUnitId) &&
      isReal(iosInterstitialUnitId) &&
      isReal(androidAppOpenUnitId) &&
      isReal(iosAppOpenUnitId) &&
      isReal(androidNativeUnitId) &&
      isReal(iosNativeUnitId);

  static final RegExp _shape = RegExp(r'^ca-app-pub-\d{16}[~/]\d+$');

  /// A real AdMob id: the publisher and unit shape, and not the test publisher.
  static bool isReal(String id) =>
      _shape.hasMatch(id) && (proofMode || !id.startsWith(testPublisher));
}
