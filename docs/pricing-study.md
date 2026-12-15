# Pricing study — Walking Plan (walkingplan), 2026-12-15

## What we sell

Two one-time products for the same unlock, no subscription:

- `pro_lifetime` — **USD 9.99** one-time unlock.
- `pro_lifetime_discount` — **USD 6.99** welcome offer (~30% less),
  shown once when the user closes the first paywall; closing the offer
  returns home (owner rule, 2026-12-15). Same entitlement (`pro`),
  same unlock, RevenueCat offering `welcome` (package `$rc_lifetime`);
  the `default` offering keeps `pro_lifetime`.

The app has 66 walks in 3 plans ("Starting from zero" 8 weeks/24 walks,
"I walk a little" 6 weeks/26, "I walk most days" 4 weeks/16). 25 walks
are free in every plan (9 + 10 + 6, ~35% per plan), 41 are locked; a
rewarded ad opens one more day in that plan. Either purchase unlocks
all 66 forever and removes ads. No GPS tracking, no step counting, no
calorie/weight features, no account, works offline, EN + AR, contains
AdMob ads in the free tier.

Because the product promise is a one-time unlock, no
weekly/monthly/yearly subscriptions were created. Creating
subscriptions would contradict the shipped product; that is a product
decision for the owner, not a store-setup default.

## Competitor prices (US App Store, checked 2026-12-15)

| App | Monthly | Yearly | Notes |
| --- | --- | --- | --- |
| Walking for Weight Loss (Leap Health) | $6.99 | $29.99 | Closest direct competitor: interval walking plan, 3 levels, GPS map. |
| WalkFit (Welltech) | $9.99 (also $4.99/$14.99/$24.99 variants) | $34.99 (also $79.99 variant) | Walking plans + step counter; guides sold separately at $29.99. |
| Map My Walk MVP (Outside) | $9.99 (also $6.99/$7.99) | $39.99 (also $29.99) | GPS routes, live tracking, training plans. |
| Pacer Pedometer Premium | $3.99–$9.99 | $19.99–$49.99 (headline $49.99) | Step counter + challenges; much larger feature set. |

Sources (US listings, read 2026-12-15):
- https://apps.apple.com/us/app/walking-for-weight-loss/id1434647111
- https://apps.apple.com/us/app/walkfit-steps-counter/id1457956232
- https://apps.apple.com/us/app/map-my-walk-walking-tracker/id307861492
- https://apps.apple.com/us/app/pacer-pedometer-step-counter/id600446812

## Decision

- **Before:** `pro_lifetime` was $4.99 on Google Play (DRAFT purchase
  option) and priced on Apple from a USA base schedule; RevenueCat had
  only the iOS product. $4.99 forever is cheaper than a single month of
  every direct competitor — cheapest, not best value, and it
  undervalues a complete 66-walk library with indoor alternatives in
  two languages.
- **After:** **$9.99 one-time** (single US base price; Apple equalizes
  other territories from the USA price point, Play regional prices
  come from `pricing:convertRegionPrices`).
- Rationale: $9.99 equals one month of the direct competitors
  (WalkFit/Map My Walk) and is about a third of the cheapest competitor
  year ($29.99), yet it unlocks everything forever with no renewal.
  That is the best-value position for a deliberately small, honest app
  (no GPS, no tracking, no weight promises): clearly better value than
  subscribing elsewhere, without pricing below one competitor month. A
  higher lifetime (e.g. $14.99–$19.99) would approach a competitor year
  while offering far less content than GPS/tracking apps, which would
  break the store promise.
- **Welcome discount (2026-12-15): $6.99**, i.e. 30% under $9.99. It
  equals one month of the closest competitor (Walking for Weight Loss
  $6.99/month) but is paid once, forever. A deeper cut (e.g. $4.99,
  50%) would return to the old undervalued price and make the $9.99
  anchor look inflated; a shallower cut ($7.99, 20%) is a weak
  second-chance offer. $6.99 keeps both prices honest: either way the
  user pays less than one competitor year and never renews.

Applied via API/CI only (`tools/store/discount_product.py`, workflow
`discount_product.yml`): Play one-time product ACTIVE in 174 regions
(US 6.99, TR 429.99 TRY from Play conversion; `pro_lifetime` stays
US 9.99 / TR 610.99), Apple non-consumable IAP READY_TO_SUBMIT, USA
base 6.99, availability 175 territories, en-US/ar-SA localizations,
review note + review screenshot; RevenueCat proj899eda79 products on
both platforms attached to entitlement `pro`, `welcome` offering
package carries the discount product, `default` keeps `pro_lifetime`.
No store submission was sent; upload waits for the owner's APK test
and order.

## Competitor gaps from negative reviews (read 2026-12-15)

Method: store listings and review aggregators below; complaint themes
are paraphrased, numbers are the aggregators' own counts. No invented
quotes. Where a source is old, its date is stated and it is used only
as pattern evidence alongside newer sources.

| # | Gap / repeated complaint | Evidence (source, date) | How walkingplan beats it (actual features) | Honest listing reflection |
| --- | --- | --- | --- | --- |
| 1 | Auto-renewing subscriptions: surprise charges, hard to cancel, charged after cancelling, refund fights | WalkFit: 405 of 1,953 reviews in the last 12 months mention billing/subscriptions/refunds/cancelling (21%) — AppsLupa, data verified 2026-12-15. Map My Walk: recurring reports of charges after cancelling and near-impossible cancellation — AllApps review themes (200 App Store reviews), read 2026-12-15; AppsHunter lists "frustrating paid subscription model" among top complaints, read 2026-12-15. Walking for Weight Loss: Play review 2019-03-25 describes monthly charges continuing after a trial with no obvious stop; its listing still sells auto-renewing $6.99/mo / $29.99/yr. | Nothing to cancel or renew: one payment ($9.99, or $6.99 welcome) unlocks everything forever. No trial that converts, no renewal charge possible. | "A single one-time purchase … unlocks all 66 walks forever and removes ads; there is no subscription." + welcome-offer sentence with both prices. |
| 2 | Confusing price ladders: many near-identical plans at wildly different prices | WalkFit US listing shows 8–10 purchase items from $4.99 to $79.99, including two year-long items at $34.99 and $79.99 with no stated difference — SaaSSwitcher, checked 2026-11-13; AppsLupa, verified 2026-12-15. Pacer lists 8–11 subscription plans $3.99–$49.99 — AppsLupa, verified 2026-12-15. | Exactly two prices for the same unlock ($9.99 / $6.99 welcome), both stated in the description; no tiers, add-ons or guides sold separately. | Both product ids and USD base prices named in the description; promotional text ends "One payment unlocks all forever - no subscription." |
| 3 | Paywall before value: core plan/workouts behind subscription, free tier feels empty | WalkFit: walking plan, daily workouts, Free Walk and step counter sit behind the subscription — SaaSSwitcher, checked 2026-11-13. Pacer: "premium features behind paywall" is a listed complaint theme — AppsLupa, verified 2026-12-15. | 25 of 66 walks free, spread over all 3 plans (9/10/6) so every level can be tried; free/locked counts shown; a rewarded ad opens one more day without paying. | "25 of the 66 walks are free (9 … 10 … 6 …); the other 41 are locked. Watching a rewarded ad opens one more day in that plan." |
| 4 | GPS/step inaccuracy and battery drain; tracking silently stops | Map My Walk top complaints: inconsistent GPS, unreliable recording, battery drain — AppsHunter, read 2026-12-15; same-route distances differing (3.8 vs 5.5 miles) in reviews. WalkFit complaints: inaccurate step tracking, battery drain — AppsLupa, verified 2026-12-15. Pacer: inconsistent step/distance tracking, GPS inaccuracy — AppsLupa, verified 2026-12-15. Walking for Weight Loss listing itself warns background GPS "can dramatically consume your battery". | No GPS, no step counting, nothing to mis-measure: today's walk, duration, suggested pace and a timer, plus an indoor alternative. Works offline. Honest limit: it also offers no route/distance tracking — stated, not hidden. | "No calorie counting. No weight promises." / "not a calorie counter or a weight-loss program"; pace described as guidance, not measurement. |
| 5 | Paid, yet still ads / unclear what paying changes; progress lost when switching level | Walking for Weight Loss reviews: a yearly payer still had to watch an ad to reach a workout, and free vs paid looked identical except ads (App Store reviews via listing/apptail, read 2026-12-15); switching level resets tracked progress (App Store review, read 2026-12-15). | Paying visibly changes two things: 41 locked walks open and ads are removed. A missed week offers resume-where-you-stopped or step back one week instead of restarting. | "unlocks all 66 walks forever and removes ads"; "Return after a missed week" section in both descriptions. |
| 6 | Account + location/privacy burden | Pacer privacy label: location used to track across other companies' apps; location may be used in background — 360 Reader, checked 2026-11-14. Map My Walk release notes repeatedly fix sign-in/account issues (listing, read 2026-12-15). | No account, no login, no location permission, no backend; progress stays on-device; full EN + AR. | "Works offline. No account." / "without an account or internet connection and are available in English and Arabic." |

Sources for the gap table (all read 2026-12-15):
- https://appslupa.com/app/walkfit-steps-counter/id1457956232
- https://www.saasswitcher.com/blog/walkfit-reviews (checked 2026-11-13)
- https://appshunter.io/ios/app/map-my-walk-walking-tracker/id307861492/reviews
- https://www.allapps.io/app/map-my-walk-walking-tracker
- https://apps.apple.com/us/app/walking-for-weight-loss/id1434647111
- https://play.google.com/store/apps/details?id=walking.weightloss.walk.tracker&hl=en_IN&gl=US
- https://appslupa.com/app/pacer-pedometer-step-counter/id600446812
- https://360-reader.com/software/step-counter-apps/pacer/ (checked 2026-11-14)
