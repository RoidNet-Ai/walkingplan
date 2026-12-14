# Releasing walkingplan

Nothing here publishes. This file exists so that the only steps left are the
owner's: paste the secrets, run the workflow, upload the bundle, submit.

## What the release workflow does

`.github/workflows/release.yml`, manual only (`workflow_dispatch`):

1. Stops before building if any signing secret is missing, and names the ones
   that are missing. It never generates a key, never swaps one in, and never
   falls back to debug signing, because Play locks the upload key to the first
   bundle it accepts and a debug-signed upload cannot be undone.
2. Writes `android/key.properties` and the keystore from repository secrets.
3. Builds `flutter build appbundle --release` with the RevenueCat Android key
   passed as a dart-define, so the one-time unlock works in the shipped app.
4. Reads the certificate out of the finished bundle and fails if it belongs to
   the debug key, and against `ANDROID_CERT_SHA256` when that secret is set.
5. Uploads `app-release.aab` as an artifact and stops.

## Secrets to add

Repository -> Settings -> Secrets and variables -> Actions -> New repository secret.

| Secret | What it is | Where it comes from |
| --- | --- | --- |
| `ANDROID_KEYSTORE_BASE64` | the upload keystore, base64-encoded, one line | `base64 -w0 upload-keystore.jks` on your machine |
| `ANDROID_KEYSTORE_PASSWORD` | the keystore password | you set it when you created the keystore |
| `ANDROID_KEY_ALIAS` | the key alias inside the keystore | `keytool -list -keystore upload-keystore.jks` |
| `ANDROID_KEY_PASSWORD` | the password for that key | you set it when you created the key |
| `RC_ANDROID_KEY` | RevenueCat public Android SDK key, starts `goog_` | RevenueCat -> Project -> API keys |
| `ANDROID_CERT_SHA256` (optional) | SHA-256 fingerprint of the upload certificate | `keytool -list -v -keystore upload-keystore.jks` |

The keys are the owner's. No agent generates, replaces or exports them.

## What is already staged

- Store copy: `fastlane/metadata/android/ar` and `en-US`, title, short
  description and full description.
- Screenshots: the emulator job in `.github/workflows/ci.yml` produces the
  frames from a real device, portrait and landscape. Copy the ones you want into
  `fastlane/metadata/android/<locale>/images/phoneScreenshots/` before upload.

## What is still missing before a store submission

- A feature graphic, 1024x500, which Play requires and the repo does not have.
- A privacy policy URL reachable from the listing. The app links to one; the
  page itself is not in this repo.
- The Play Console app record itself: package `com.roidnet.walkingplan`,
  content rating questionnaire, data safety form, and the paid-app or in-app
  purchase decision.
- The upload keystore, which only the owner has.

## Checking it fails correctly

Run the workflow with no secrets and it stops at the first step with a message
naming all five. That is the dry run: no bundle is produced, so no debug-signed
artifact can exist.

## Standard

Release standard: names, store art, counts and the ar-SA case live in one place,
https://github.com/RoidNet-Projects/skills/blob/main/docs/release-standard.md

## The name under the icon

The default name is English, and every language the app ships gets an override:
`android/app/src/main/res/values/strings.xml` and
`ios/Runner/Info.plist` for the default, `values-<locale>/strings.xml` and
`<locale>.lproj/InfoPlist.strings` for the rest. Both platforms say the same
words in the same language, and the icon name is the short form of the store
title, keeping its leading words, because a launcher truncates and
`CFBundleName` caps at fifteen characters.

`test/app_name_test.dart` reads all of it out of the files the platforms build
from and fails if the default carries Arabic script, if an override is missing
on one platform, or if the two disagree.

