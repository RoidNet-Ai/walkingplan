// The name under the icon is not the store title, and it is not one name.
//
// The default name is English, because the store's default listing is English;
// a phone in any other language shows that default. Every language the app
// actually ships gets an override, and Android and iOS say the same words in
// the same language. On 2026-12-14 both apps had an Arabic default on both
// platforms, so an English phone showed Arabic under the icon, and on one of
// them the two platforms disagreed with each other as well.
//
// This test reads every name from the files the platforms actually build from:
// android/app/src/main/res/values*/strings.xml and ios/Runner/Info.plist with
// its <locale>.lproj/InfoPlist.strings overrides.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const arabic = r'[\u0600-\u06FF]';
final hasArabic = RegExp(arabic);

/// The app_name a values directory declares, or null when it declares none.
String? androidName(String dir) {
  final f = File('android/app/src/main/res/$dir/strings.xml');
  if (!f.existsSync()) return null;
  final m = RegExp(r'<string name="app_name">(.*?)</string>')
      .firstMatch(f.readAsStringSync());
  return m == null ? null : m.group(1)!.trim();
}

/// A key from Info.plist's own dictionary.
String? plistString(String key) {
  final s = File('ios/Runner/Info.plist').readAsStringSync();
  final m = RegExp('<key>$key</key>\\s*<string>(.*?)</string>').firstMatch(s);
  return m == null ? null : m.group(1)!.trim();
}

/// A key from a <locale>.lproj/InfoPlist.strings override.
String? lprojString(String locale, String key) {
  final f = File('ios/Runner/$locale.lproj/InfoPlist.strings');
  if (!f.existsSync()) return null;
  final m = RegExp('"$key"\\s*=\\s*"(.*?)";').firstMatch(f.readAsStringSync());
  return m == null ? null : m.group(1)!.trim();
}

/// The languages Android actually ships names for, from values-<locale>.
List<String> androidLocales() {
  final dir = Directory('android/app/src/main/res');
  if (!dir.existsSync()) return const [];
  return dir
      .listSync()
      .whereType<Directory>()
      .map((d) => d.path.split(Platform.pathSeparator).last)
      .where((name) => name.startsWith('values-'))
      .map((name) => name.substring('values-'.length))
      // values-night is a theme qualifier, not a language.
      .where((name) => !const {'night', 'v21', 'v31', 'v35'}.contains(name))
      .toList()
    ..sort();
}

/// The languages iOS ships name overrides for, from <locale>.lproj.
List<String> iosLocales() {
  final dir = Directory('ios/Runner');
  if (!dir.existsSync()) return const [];
  return dir
      .listSync()
      .whereType<Directory>()
      .map((d) => d.path.split(Platform.pathSeparator).last)
      .where((name) => name.endsWith('.lproj'))
      .map((name) => name.substring(0, name.length - '.lproj'.length))
      // Base.lproj is the storyboard carrier, not a language.
      .where((name) => name != 'Base')
      .toList()
    ..sort();
}

void main() {
  test('the default name is English on both platforms and they agree', () {
    final android = androidName('values');
    final ios = plistString('CFBundleDisplayName');
    expect(android, isNotNull,
        reason: 'android/app/src/main/res/values/strings.xml has no app_name');
    expect(ios, isNotNull, reason: 'Info.plist has no CFBundleDisplayName');
    expect(android!.trim(), isNotEmpty);
    expect(hasArabic.hasMatch(android), isFalse,
        reason: 'the default name is "$android" and the default has to be the '
            'store\'s default language, which is English: a phone in any other '
            'language shows this string under the icon');
    expect(hasArabic.hasMatch(ios!), isFalse,
        reason: 'the iOS default display name is "$ios" and carries Arabic');
    expect(android, ios,
        reason: 'Android says "$android" and iOS says "$ios" under the same '
            'icon in the same language; they have to be one name');
  });

  test('the icon name key carries no Arabic either', () {
    final bundleName = plistString('CFBundleName');
    expect(bundleName, isNotNull, reason: 'Info.plist has no CFBundleName');
    expect(hasArabic.hasMatch(bundleName!), isFalse,
        reason: 'CFBundleName is "$bundleName". It is a fallback the system may '
            'show, so it follows the default language too.');
  });

  test('every language one platform names, the other names too', () {
    final android = androidLocales();
    final ios = iosLocales();
    expect(android.toSet(), ios.toSet(),
        reason: 'Android ships names for $android and iOS for $ios. A language '
            'named on one platform and not the other is an app whose icon '
            'changes name when the user switches phones.');
  });

  test('each override is a real name and agrees across platforms', () {
    for (final locale in androidLocales()) {
      final android = androidName('values-$locale');
      final ios = lprojString(locale, 'CFBundleDisplayName');
      expect(android, isNotNull,
          reason: 'values-$locale/strings.xml has no app_name');
      expect(ios, isNotNull,
          reason: 'ios/Runner/$locale.lproj/InfoPlist.strings is missing or has '
              'no CFBundleDisplayName, so Android would translate the name and '
              'iOS would not');
      expect(android!.trim(), isNotEmpty);
      expect(android, ios,
          reason: '$locale: Android says "$android", iOS says "$ios"');
    }
  });

  test('the Arabic override is Arabic, on both platforms', () {
    final android = androidName('values-ar');
    final ios = lprojString('ar', 'CFBundleDisplayName');
    expect(android, isNotNull,
        reason: 'there is no values-ar/strings.xml, so an Arabic phone would '
            'show the English default');
    expect(hasArabic.hasMatch(android!), isTrue,
        reason: 'the Arabic override is "$android", which carries no Arabic');
    expect(ios, isNotNull);
    expect(hasArabic.hasMatch(ios!), isTrue,
        reason: 'the iOS Arabic override is "$ios", which carries no Arabic');
  });
}
