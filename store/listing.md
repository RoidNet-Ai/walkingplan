# Walking Plan: Start From Zero: listing copy, and where every field lives

Written 14 Dec 2026. The copy itself lives in `fastlane/metadata/`, one file per field, and that is the only copy in this repo. This sheet maps each field to its file and records the console answers. If a value here disagrees with a file under `fastlane/metadata/`, the file is right and this sheet is stale.

Default language on both stores: English (United States). Arabic is an additional language with a full listing of its own, not a translation stub.

## Google Play

| Field | Value | Characters |
| --- | --- | --- |
| App name, en-US (limit 30) | `Walking Plan: Start From Zero` | 29 / 30 |
| Short description, en-US (limit 80) | `Walking Plan for beginners: follow today's walk with a pace guide and timer.` | 76 / 80 |
| Full description, en-US (limit 4,000) | `fastlane/metadata/android/en-US/full_description.txt` | 2987 / 4,000 |
| App name, ar (limit 30) | `خطة المشي للمبتدئين مع مؤقت` | 27 / 30 |
| Short description, ar (limit 80) | `خطة المشي للمبتدئين: تابع مشية اليوم واعرف مدتها وابدأ المؤقت.` | 62 / 80 |
| Full description, ar (limit 4,000) | `fastlane/metadata/android/ar/full_description.txt` | 2231 / 4,000 |
| Category | Health & Fitness |  |
| Contains ads | yes. Every ad answer on both stores is the ads-on set (see `docs/store/store-forms.md`) |  |
| In-app purchases | **yes**. One lifetime unlock (`pro_lifetime`). A build without the RevenueCat key shows no paywall and sells nothing. |  |
| Privacy policy | https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html |  |
| Terms of use | https://roidnet-ai.github.io/roidnet-dashboard/legal/app-terms.html |  |
| Support email | info@roidnet.com |  |

## App Store

| Field | en-US | ar-SA |
| --- | --- | --- |
| Name | `Walking Plan: Start From Zero` (29 / 30) | `خطة المشي: ابدأ من الصفر` (24 / 30) |
| Subtitle | `3 plans, 66 walks, a timer` (26 / 30) | `ثلاث خطط و٦٦ مشية` (17 / 30) |
| Keywords | `fitness,habit,beginner,outdoors,indoors,pace,routine,no equipment,workout` (73 / 100 bytes) | `مبتدئين,رياضة,مؤقت,صحة,لياقة,يومي,وتيرة,مطر,نشاط,دقائق` (99 / 100 bytes) |
| Description | `description.txt` (1389 / 4,000) | `description.txt` (1136 / 4,000) |

| App Store record | Value |
| --- | --- |
| Category | Health & Fitness |
| Age rating | 4+ |
| Privacy policy URL | https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html |
| Support URL | https://roidnet.com/ |
| Default language | English (United States) |

## Contact in the listing

- Privacy policy: https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html (English and Arabic on one page, written for these ten apps).
- Terms of use: https://roidnet-ai.github.io/roidnet-dashboard/legal/app-terms.html (English and Arabic, same page pair).
- Support email: info@roidnet.com, the address the app itself shows in Settings.
- Support URL for the App Store record: https://roidnet.com/ (the company site, which carries the contact address).
- No phone number goes in any listing field. The app shows +963 933 025 098 in Settings; the listing still does not print it, because the stores take a support email and not a number.

## Claims in this copy, and where each was checked

| Claim | Checked against |
| --- | --- |
| three plans, 66 walks | the plan data: 24 + 26 + 16 walks across 8, 6 and 4 weeks |
| 8, 6 and 4 weeks | the same plan data |

## Language

The UI and the plans are in English and Arabic.

## Ads

The app carries a live Google AdMob banner. The app id and the banner unit are in `lib/core/ads/ad_config.dart`, and the SDK starts on launch behind Google's UMP consent form. The Play "contains ads" answer and every data-safety and App Privacy answer about the advertising identifier are the ads-on set, recorded in `docs/store/store-forms.md`.
