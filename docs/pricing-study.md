# Pricing study — Walking Plan (walkingplan), 2026-12-15

## What we sell

One product only, matching the code (`lib/core/billing/billing.dart`:
"This app sells one thing: a one-time unlock of the two longer plans"):

- `pro_lifetime` — non-consumable one-time unlock. The free tier is the
  "Starting from zero" plan (8 weeks, 24 walks). The unlock opens the two
  longer plans ("I walk a little", 6 weeks/26 walks; "I walk most days",
  4 weeks/16 walks) — 42 more walks, 66 in total, forever. No subscription,
  no GPS tracking, no calorie/weight features, works offline, EN + AR,
  contains AdMob banner ads.

Because the code and paywall copy promise a one-time unlock, no
weekly/monthly/yearly subscriptions were created. Creating subscriptions
would contradict the shipped product; that is a product decision for the
owner, not a store-setup default.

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
  option) and priced on Apple from a USA base schedule; RevenueCat had only
  the iOS product. $4.99 forever is cheaper than a single month of every
  direct competitor — cheapest, not best value, and it undervalues a
  complete 42-walk paid library with indoor alternatives in two languages.
- **After:** **$9.99 one-time** (single US base price; Apple equalizes other
  territories from the USA price point, Play regional prices come from
  `pricing:convertRegionPrices`).
- Rationale: $9.99 equals one month of the direct competitors
  (WalkFit/Map My Walk) and is about a third of the cheapest competitor
  year ($29.99), yet it unlocks everything forever with no renewal. That is
  the best-value position for a deliberately small, honest app (no GPS, no
  tracking, no weight promises): clearly better value than subscribing
  elsewhere, without pricing below one competitor month. A higher lifetime
  (e.g. $14.99–$19.99) would approach a competitor year while offering far
  less content than GPS/tracking apps, which would break the store promise.

Applied via API/CI only (Play one-time product update + activate, Apple IAP
price schedule with USA base, RevenueCat products/entitlement/offerings
matched). No store submission was sent; upload waits for the owner's APK
test and order.
