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

## Technical
- Flutter, Riverpod, GoRouter, shared_preferences. Offline, no account, no ads.
- Strings in English and Arabic, RTL-safe layouts.
- iOS privacy manifest (`ios/Runner/PrivacyInfo.xcprivacy`): no tracking, no
  collected data beyond the purchase history RevenueCat would report if billing
  keys are supplied at build time, UserDefaults access (CA92.1).
- No AdMob of any kind, so no test ad ID can reach a release build.
- Billing (RevenueCat) is wired but off unless `RC_ANDROID_KEY` / `RC_IOS_KEY`
  are passed at build time; without keys nothing is gated.

Not released. Not published to any store.
