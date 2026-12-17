# Store record: Walking Plan: Start From Zero

Written 14 Dec 2026. This is the answer sheet for Play Console and App Store Connect. Nothing here is uploaded automatically, and the listing copy is in `fastlane/metadata/`.

## Category

- Google Play: **Health & Fitness**
- App Store: **Health & Fitness** (primary). No secondary category.

## Links the listing carries

- Privacy policy URL: https://roidnet.com/links/app-privacy.html
- Terms of use URL: https://roidnet.com/links/app-terms.html
- The RoidNet policy pages linked from every listing description footer (labeled Privacy Policy and Terms of Use (EULA), both locales).

## Ads and purchases

- Contains ads: **yes**. The app id and banner unit are in `lib/core/ads/ad_config.dart`, and the SDK starts on launch behind Google's UMP consent form.
- In-app purchases: **yes**. One lifetime unlock (`pro_lifetime`), USD 9.99 base price (see `docs/pricing-study.md`). A build without the RevenueCat key shows no paywall and sells nothing.
- There is no ads on/off flag in this app. `AppConfig.adsEnabled` was deleted on 14 Dec 2026 because nothing read it; a flag that looks like a switch and decides nothing is worse than no flag. The AdMob banner is live in every build of this app, and this file records the ads-on answers that follow from that.
- Every answer below about the advertising identifier is the ads-on set. This app has no ads-off state.

## Google Play content rating (IARC questionnaire)

Every content question is "No". The app ships no user-generated content, no user-to-user interaction, no third-party web browsing, no violence, no sexual content, no profanity, no drugs and no gambling.

| Question | Answer |
| --- | --- |
| Violence (cartoon, realistic, blood) | No |
| Sexuality, nudity, suggestive content | No |
| Profanity or crude humour | No |
| Controlled substances (drugs, alcohol, tobacco) | No |
| Gambling (real or simulated) | No |
| User-generated content, or users interacting | No |
| Shares the user's location | No |
| Shares personal information | No |
| Digital purchases | Yes |
| Contains ads | Yes |

## App Store age rating

The app rates **4+**.

| Question | Answer |
| --- | --- |
| Cartoon or fantasy violence | None |
| Realistic violence | None |
| Prolonged graphic or sadistic realistic violence | None |
| Profanity or crude humour | None |
| Mature or suggestive themes | None |
| Horror or fear themes | None |
| Medical or treatment information | Infrequent/Mild: the plans carry a health note and tell the reader to see a doctor first |
| Alcohol, tobacco or drug use | None |
| Simulated gambling | None |
| Sexual content or nudity | None |
| Graphic sexual content and nudity | None |
| Gambling and contests | None |
| Unrestricted web access | None |
| User-generated content | None |

## Data safety (Play) and App Privacy (Apple)

In short:

- Advertising ID: collected **yes**, shared **yes** with Google (AdMob), purpose advertising or marketing, optional yes where consent is required (the app runs Google's UMP consent form before the SDK starts).
- Purchase history: collected **yes**, shared no, purpose app functionality.
- Device or other IDs: collected **yes**, shared no, purpose app functionality (the anonymous RevenueCat app user id, so a purchase can be restored on another device).
- Everything else: not collected. No location, personal info, messages, photos or videos, audio, files, calendar, contacts, health, web browsing, app activity, crash logs or in-app search history.
- Data is encrypted in transit: **yes**.
- Users can request deletion: **yes**, by writing to info@roidnet.com; the app's own data can be cleared on the device.

Apple's App Privacy, same state:

- Identifiers > Device ID: collected, used for **third-party advertising**.
- Identifiers > User ID: collected, app functionality.
- Purchases > Purchase history: collected, app functionality.
- **Tracking: yes, only with ATT consent.** On iOS the app asks App Tracking Transparency permission before the ads SDK starts; personalised ads are requested only if the user authorises tracking, otherwise ads are non-personalised. Device ID, advertising data and product interaction are used for tracking (third-party advertising) and are not linked to identity, matching `ios/Runner/PrivacyInfo.xcprivacy` (NSPrivacyTracking true).

## What this document does not prove

It is a reading of the source, the manifests and the app's own data on 14 Dec 2026. No network capture has been made on a device, and the Data safety form itself is filled by hand.

## Copy-ready declarations (prepared 2026-12-15, API/CI verified where an API exists)

- Contact: info@roidnet.com, +905510185488, https://roidnet.com/
- Privacy Policy: https://roidnet.com/links/app-privacy.html
- Terms of Use (EULA): https://roidnet.com/links/app-terms.html
- Category: Health & Fitness (both stores). Apple age rating 4+; Play IARC: all content answers No, digital purchases Yes, contains ads Yes.
- Play target audience: 18+ (general walking plan, not directed at children). Play health apps declaration: the app provides general wellness walking schedules only; it is not a medical device, does not diagnose/treat/monitor any condition, collects no health data, and requests no health permissions (no Health Connect, no body sensors, no location).
- Play ads declaration: contains ads (AdMob banner, UMP consent). Advertising ID: collected and shared with Google for advertising (see Data safety above).
- Apple App Privacy (no API; copy-ready): Identifiers > Device ID — third-party advertising, not linked to identity, used for tracking; Usage Data > Advertising Data and Product Interaction — third-party advertising, not linked, used for tracking; Identifiers > User ID — app functionality; Purchases > Purchase history — app functionality, not linked, no tracking. Tracking: Yes (ATT prompt before AdMob; personalised ads only on authorisation, non-personalised otherwise). Regulated medical device: No. Play health declaration answer: Activity and fitness.
- Apple release: MANUAL release type; territory availability all territories; App Review notes in `docs/store/app-review-notes.txt`.
- Nothing is submitted for review until the owner tests the APK and orders upload.
