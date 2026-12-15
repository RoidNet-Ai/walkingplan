# Walking Plan (walkingplan)

`com.roidnet.walkingplan` — a walking plan for people starting from zero.

## The one job
Today's walk, in plain steps: pick a level, the app says today's walk and for how
long, you start the timer, it tells you when to stop. One screen per step.

## Content
- Three original plans, 66 walks in total, written for this app:
  - **Starting from zero** — 8 weeks, 3 walks a week, 5 to 25 minutes.
  - **I walk a little** — 6 weeks, 4 walks a week, 10 to 35 minutes.
  - **I walk most days** — 4 weeks, 4 walks a week, 20 to 45 minutes.
- Every walk has an outdoor route note and an indoor alternative, a pace, and
  one line explaining why the plan is shaped that way.
- A missed week never restarts the plan: the app offers to pick up where you
  stopped, or to step back one week.

## Health
No calorie counting, no weight promises, no numbers about the body. The app is a
plan, not medical advice. The first-run health note asks anyone with a condition
to check with a doctor before starting. Nothing here diagnoses or treats anything.

## Typography
Arabic is always drawn in **Almarai**, bundled in `assets/fonts/almarai`
(Regular/Bold/ExtraBold plus the SIL OFL 1.1 licence). In Arabic the whole theme
switches to Almarai so digits inside Arabic sentences match; in any other locale
it stays as the fallback that picks up Arabic glyphs. Latin keeps the platform
font. `test/screenshot_test.dart` renders the Arabic screen with the real font
and asserts the resolved style is Almarai.

## Monetisation
- Free tier: 35% of the days of EACH plan (ceil, capped at 100/plan):
  zero 9/24 free, little 10/26, most 6/16. Free/locked counts are shown
  on the level picker, home and the plan list.
- A rewarded ad opens 1 extra day in that plan. One unlock:
  `pro_lifetime` (one-time, Play, App Store and RevenueCat must match),
  entitlement `pro`, opens every day and removes all ads.
- The paywall shows exactly once after onboarding (never during it, never
  to subscribers), or when a locked day is tapped.
- Fail-closed: without `RC_ANDROID_KEY` / `RC_IOS_KEY`, or when
  RevenueCat fails, free days stay open and paid days stay locked; a
  cached entitlement still unlocks.
- AdMob (live-verified 2026-12-15): banner, rewarded, interstitial
  (after a finished walk, capped) and app-open (warm resume only) are
  wired with the app's real unit ids in `lib/core/ads/ad_config.dart`;
  native units exist but have no placement in this design. iOS asks ATT
  before the ads SDK initialises; declined means non-personalised ads.

## Technical
- Flutter, Riverpod, GoRouter, shared_preferences. No account; plan
  content is bundled and works offline.
- Strings in English and Arabic, RTL-safe layouts.
- iOS privacy manifest (`ios/Runner/PrivacyInfo.xcprivacy`): tracking
  declared with the actual AdMob domains, device/advertising data for
  third-party advertising, purchase history for app functionality.
- No AdMob *test* id anywhere: the app carries its own real app/unit ids,
  and `AdConfig.isReal` refuses Google's test publisher.
- Billing (RevenueCat) keys are passed at build time; without keys the
  gate stays closed for paid days (fail-closed).

Not released. Not published to any store.
