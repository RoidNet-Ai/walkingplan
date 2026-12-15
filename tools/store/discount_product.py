#!/usr/bin/env python3
"""pro_lifetime_discount ($6.99 welcome offer) for walkingplan.

Modes: inspect | play | apple | revenuecat | listings | verify
Prepare-only: never uploads a build, never submits for review, never
touches a Play track. Play listing text is committed only with
changesNotSentForReview=true; if Play forces auto-send, the edit is
deleted and the text stays in the repo. Secrets come from CI env only
and are never printed. Idempotent; prints before/after and re-reads.
Pricing rationale: docs/pricing-study.md ($9.99 lifetime, ~30% welcome
discount shown when the first paywall is closed).
"""
import hashlib
import json
import os
import sys
import time
import urllib.error
import urllib.request

import jwt
import requests
from google.auth.transport.requests import AuthorizedSession
from google.oauth2 import service_account

PKG = os.environ.get("PACKAGE_NAME", "com.roidnet.walkingplan")
BUNDLE = os.environ.get("BUNDLE_ID", "com.roidnet.walkingplan")
RC_PROJECT = os.environ.get("RC_PROJECT_ID", "proj899eda79")
BASE_ID = "pro_lifetime"
DISC_ID = "pro_lifetime_discount"
USD = "6.99"
FAIL = []
RESULT = {}


def note(key, value):
    RESULT[key] = value
    print("RESULT", key, value)


# ---------------------------------------------------------------- Play
def play_session():
    creds = service_account.Credentials.from_service_account_info(
        json.loads(os.environ["PLAY_SA_JSON"]),
        scopes=["https://www.googleapis.com/auth/androidpublisher"])
    return AuthorizedSession(creds)


PLAY_B = ("https://androidpublisher.googleapis.com/androidpublisher/v3"
          f"/applications/{PKG}")


def money_val(p):
    if not p:
        return None
    return int(p.get("units", "0")) + p.get("nanos", 0) / 1e9


def money_str(p):
    return f"{money_val(p):.2f} {p.get('currencyCode')}" if p else "none"


def usd_money(usd):
    units, _, frac = usd.partition(".")
    return {"currencyCode": "USD", "units": units,
            "nanos": int((frac + "000000000")[:9])}


def play_show(s, suffix):
    pid = f"{PKG}.{suffix}"
    r = s.get(f"{PLAY_B}/oneTimeProducts/{pid}")
    print("PLAY otp", suffix, "GET", r.status_code)
    if not r.ok:
        print(" ", r.text[:300])
        return None
    x = r.json()
    print(" PLAY listings", [(l.get("languageCode"), l.get("title"))
                             for l in x.get("listings", [])])
    for po in x.get("purchaseOptions", []):
        rc = {c["regionCode"]: c for c in
              po.get("regionalPricingAndAvailabilityConfigs", [])}
        avail = sum(1 for c in rc.values()
                    if c.get("availability") == "AVAILABLE")
        new = po.get("newRegionsConfig") or {}
        print(" PLAY option", po.get("purchaseOptionId"), po.get("state"),
              "regions", len(rc), "available", avail,
              "US", money_str((rc.get("US") or {}).get("price")),
              "TR", money_str((rc.get("TR") or {}).get("price")),
              "newUSD", money_str(new.get("usdPrice")),
              "newEUR", money_str(new.get("eurPrice")))
        note(f"play_{suffix}", f"{po.get('state')} regions={len(rc)} "
             f"available={avail} US={money_str((rc.get('US') or {}).get('price'))} "
             f"TR={money_str((rc.get('TR') or {}).get('price'))}")
    return x


def play_apply():
    s = play_session()
    print("== PLAY BEFORE ==")
    play_show(s, BASE_ID)
    existing = play_show(s, DISC_ID)
    r = s.post(f"{PLAY_B}/pricing:convertRegionPrices",
               json={"price": usd_money(USD)})
    print("PLAY convert", USD, r.status_code)
    if not r.ok:
        print(r.text[:400])
        FAIL.append("play convert")
        return
    conv = r.json()
    regional = conv.get("convertedRegionPrices", {})
    eur = (conv.get("convertedOtherRegionsPrice", {}).get("eurPrice")
           or usd_money(USD))
    print("PLAY converted regions", len(regional),
          "TR", money_str((regional.get("TR") or {}).get("price")),
          "EUR", money_str(eur))
    pid = f"{PKG}.{DISC_ID}"
    body = {
        "packageName": PKG, "productId": pid,
        "listings": [
            {"languageCode": "en-US", "title": "Walking Plan Pro Offer",
             "description": "All 66 walks unlocked, no ads, one payment."},
            {"languageCode": "ar", "title": "عرض خطة المشي الكاملة",
             "description": "المشيات الست والستون كلها، بلا إعلانات، دفعة واحدة."},
        ],
        "purchaseOptions": [{
            "purchaseOptionId": "buy", "state": "ACTIVE",
            "buyOption": {"legacyCompatible": True},
            "regionalPricingAndAvailabilityConfigs": [
                {"regionCode": rc, "price": v["price"],
                 "availability": "AVAILABLE"}
                for rc, v in regional.items()],
            "newRegionsConfig": {"usdPrice": usd_money(USD),
                                 "eurPrice": eur,
                                 "availability": "AVAILABLE"},
        }],
    }
    r = s.post(f"{PLAY_B}/oneTimeProducts:batchUpdate", json={"requests": [{
        "oneTimeProduct": body, "updateMask": "listings,purchaseOptions",
        "regionsVersion": {"version": "2026/01"}, "allowMissing": True,
        "latencyTolerance":
            "PRODUCT_UPDATE_LATENCY_TOLERANCE_LATENCY_TOLERANT"}]})
    print("PLAY otp upsert", DISC_ID, r.status_code,
          r.text[:500] if not r.ok else "")
    if not r.ok:
        FAIL.append("play upsert")
        return
    r = s.post(f"{PLAY_B}/oneTimeProducts/{pid}"
               "/purchaseOptions:batchUpdateStates",
               json={"requests": [{"activatePurchaseOptionRequest": {
                   "packageName": PKG, "productId": pid,
                   "purchaseOptionId": "buy"}}]})
    print("PLAY otp activate", r.status_code,
          r.text[:400] if not r.ok else "")
    if not r.ok:
        FAIL.append("play activate")
    print("== PLAY AFTER ==")
    play_show(s, BASE_ID)
    x = play_show(s, DISC_ID)
    if not x:
        FAIL.append("play reread")


def play_listings():
    """Listing text only. Commit not-sent-for-review or not at all."""
    s = play_session()
    e = s.post(PLAY_B + "/edits", json={})
    print("PLAY listing edit", e.status_code)
    if not e.ok:
        print(e.text[:300])
        FAIL.append("play listing edit")
        return
    eid = e.json()["id"]
    try:
        for code, folder in (("en-US", "en-US"), ("ar", "ar")):
            m = f"fastlane/metadata/android/{folder}"
            rd = lambda fn: open(f"{m}/{fn}").read().strip()
            body = {"language": code, "title": rd("title.txt"),
                    "shortDescription": rd("short_description.txt"),
                    "fullDescription": rd("full_description.txt")}
            print("PLAY listing src", code, "full", len(body["fullDescription"]),
                  "eula", "Terms of Use (EULA)" in body["fullDescription"],
                  "privacy", "app-privacy" in body["fullDescription"],
                  "discount", "6.99" in body["fullDescription"])
            r = s.put(f"{PLAY_B}/edits/{eid}/listings/{code}", json=body)
            print("PLAY listing put", code, r.status_code,
                  r.text[:300] if not r.ok else "")
            if not r.ok:
                FAIL.append(f"play listing {code}")
                return
        r = s.post(f"{PLAY_B}/edits/{eid}:commit",
                   params={"changesNotSentForReview": "true"})
        print("PLAY listing COMMIT_NOT_SENT", r.status_code, r.text[:600])
        if r.ok:
            note("play_listings", "committed changesNotSentForReview=true")
        else:
            # Play would force metadata into review: do not send. The
            # repo text stays the source of truth until the owner orders
            # an upload/review.
            note("play_listings",
                 "NOT committed (Play forces auto-send); repo only")
    finally:
        r = s.delete(f"{PLAY_B}/edits/{eid}")
        print("PLAY listing edit delete (cleanup)", r.status_code)


# ---------------------------------------------------------------- Apple
ASC = "https://api.appstoreconnect.apple.com"


def asc_token():
    now = int(time.time())
    return jwt.encode(
        {"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 900,
         "aud": "appstoreconnect-v1"},
        os.environ["ASC_KEY_P8"], algorithm="ES256",
        headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})


def asc(method, path, body=None, **params):
    r = requests.request(method, ASC + path, params=params or None,
                         json=body, timeout=90,
                         headers={"Authorization": "Bearer " + asc_token()})
    try:
        d = r.json() if r.text else {}
    except Exception:
        d = {"raw": r.text[:500]}
    return r.status_code, d


def asc_all(path, **params):
    out, url, p = [], path, dict(params, limit=200)
    while url:
        s, d = asc("GET", url, **p)
        if s >= 300:
            print("ASC GET", url, s, json.dumps(d)[:300])
            break
        out += d.get("data", [])
        nxt = (d.get("links") or {}).get("next")
        url = nxt.replace(ASC, "") if nxt else None
        p = {}
    return out


def asc_write(label, method, path, body):
    s, d = asc(method, path, body)
    print(label, "->", s, json.dumps(d)[:400] if s >= 300 else "")
    if s >= 300:
        FAIL.append(label)
    return s, d


def apple_app():
    apps = asc_all("/v1/apps", **{"filter[bundleId]": BUNDLE})
    return apps[0] if apps else None


def iap_prices(iap_id):
    s, d = asc("GET", f"/v2/inAppPurchases/{iap_id}/iapPriceSchedule")
    if s >= 300 or not d.get("data"):
        return s, {}
    sid = d["data"]["id"]
    s, d = asc("GET", f"/v1/inAppPurchasePriceSchedules/{sid}/manualPrices",
               include="inAppPurchasePricePoint,territory", limit=200)
    inc = {i["id"]: i for i in d.get("included", [])}
    out = {}
    for mp in d.get("data", []):
        rel = mp.get("relationships", {})
        pp = inc.get(rel.get("inAppPurchasePricePoint", {})
                     .get("data", {}).get("id"), {})
        ter = (pp.get("attributes", {}).get("territory")
               or rel.get("territory", {}).get("data", {}).get("id"))
        if ter:
            out[ter] = pp.get("attributes", {}).get("customerPrice")
    return s, out


def apple_show(aid, suffix):
    iaps = {i["attributes"]["productId"]: i
            for i in asc_all(f"/v1/apps/{aid}/inAppPurchasesV2")}
    print("APPLE all iaps", sorted(iaps))
    pid = f"{BUNDLE}.{suffix}"
    iap = iaps.get(pid)
    if not iap:
        print("APPLE iap missing", pid)
        note(f"apple_{suffix}", "MISSING")
        return None
    a = iap["attributes"]
    locs = asc_all(f"/v2/inAppPurchases/{iap['id']}"
                   "/inAppPurchaseLocalizations")
    s, prices = iap_prices(iap["id"])
    s2, d2 = asc("GET", f"/v2/inAppPurchases/{iap['id']}"
                 "/inAppPurchaseAvailability")
    terr = 0
    if s2 < 300 and d2.get("data"):
        terr = len(asc_all(f"/v1/inAppPurchaseAvailabilities/"
                           f"{d2['data']['id']}/availableTerritories"))
    s3, d3 = asc("GET", f"/v2/inAppPurchases/{iap['id']}"
                 "/appStoreReviewScreenshot")
    print("APPLE iap", suffix, "state", a.get("state"), "type",
          a.get("inAppPurchaseType"), "reviewNote_len",
          len(a.get("reviewNote") or ""), "locs",
          [(l["attributes"]["locale"], l["attributes"].get("name"))
           for l in locs], "prices", prices, "availTerritories", terr,
          "reviewScreenshot", s3, bool((d3.get("data") or {}).get("id")))
    note(f"apple_{suffix}",
         f"{a.get('state')} locs={len(locs)} USA={prices.get('USA')} "
         f"TUR={prices.get('TUR')} territories={terr} "
         f"screenshot={bool((d3.get('data') or {}).get('id'))}")
    return iap


def apple_apply():
    app = apple_app()
    if not app:
        FAIL.append("apple app missing")
        return
    aid = app["id"]
    print("APPLE app", aid, app["attributes"].get("name"))
    territories = [t["id"] for t in asc_all("/v1/territories")]
    print("APPLE territories total", len(territories))
    print("== APPLE BEFORE ==")
    apple_show(aid, BASE_ID)
    iap = apple_show(aid, DISC_ID)
    pid = f"{BUNDLE}.{DISC_ID}"
    if not iap:
        s, d = asc_write("create iap", "POST", "/v2/inAppPurchases",
                         {"data": {"type": "inAppPurchases",
                                   "attributes": {
                                       "name": "Walking Plan Pro Offer",
                                       "productId": pid,
                                       "inAppPurchaseType": "NON_CONSUMABLE",
                                       "familySharable": False},
                                   "relationships": {"app": {"data": {
                                       "type": "apps", "id": aid}}}}})
        if s >= 300:
            return
        iap = d["data"]
        print("APPLE created iap", iap["id"])
    iid = iap["id"]
    # Review note (what it is / how the reviewer reaches it).
    note_text = ("Welcome discount offer for the same one-time unlock as "
                 "pro_lifetime: shown once after the user closes the first "
                 "paywall; closing it returns home. Unlocks all 66 walks "
                 "forever and removes ads. No subscription.")
    if (iap["attributes"].get("reviewNote") or "") != note_text:
        asc_write("iap reviewNote", "PATCH", f"/v2/inAppPurchases/{iid}",
                  {"data": {"type": "inAppPurchases", "id": iid,
                            "attributes": {"reviewNote": note_text}}})
    locs = {"en-US": ("Walking Plan Pro Offer",
                      "All 66 walks unlocked, no ads, one payment."),
            "ar-SA": ("عرض خطة المشي الكاملة",
                      "المشيات الست والستون كلها، بلا إعلانات، دفعة واحدة.")}
    have = {l["attributes"]["locale"]: l for l in
            asc_all(f"/v2/inAppPurchases/{iid}/inAppPurchaseLocalizations")}
    for locale, (name, desc) in locs.items():
        if locale in have:
            cur = have[locale]["attributes"]
            if cur.get("name") != name or cur.get("description") != desc:
                asc_write(f"iap loc {locale}", "PATCH",
                          f"/v1/inAppPurchaseLocalizations/{have[locale]['id']}",
                          {"data": {"type": "inAppPurchaseLocalizations",
                                    "id": have[locale]["id"],
                                    "attributes": {"name": name,
                                                   "description": desc}}})
        else:
            asc_write(f"iap loc {locale}", "POST",
                      "/v1/inAppPurchaseLocalizations",
                      {"data": {"type": "inAppPurchaseLocalizations",
                                "attributes": {"name": name,
                                               "description": desc,
                                               "locale": locale},
                                "relationships": {"inAppPurchaseV2": {
                                    "data": {"type": "inAppPurchases",
                                             "id": iid}}}}})
    s, prices = iap_prices(iid)
    print("APPLE discount prices before", s, prices)
    usa = prices.get("USA")
    if usa is None or abs(float(usa) - float(USD)) > 0.005:
        pts = asc_all(f"/v2/inAppPurchases/{iid}/pricePoints",
                      **{"filter[territory]": "USA"})
        best = min(pts, key=lambda p: abs(
            float(p["attributes"]["customerPrice"]) - float(USD)),
            default=None)
        print("APPLE USA pricePoints", len(pts), "best",
              best["attributes"]["customerPrice"] if best else None)
        if not best:
            FAIL.append("apple price point")
        else:
            asc_write("iap price schedule", "POST",
                      "/v1/inAppPurchasePriceSchedules",
                      {"data": {"type": "inAppPurchasePriceSchedules",
                                "relationships": {
                                    "inAppPurchase": {"data": {
                                        "type": "inAppPurchases", "id": iid}},
                                    "baseTerritory": {"data": {
                                        "type": "territories", "id": "USA"}},
                                    "manualPrices": {"data": [{
                                        "type": "inAppPurchasePrices",
                                        "id": "${price1}"}]}}},
                       "included": [{
                           "type": "inAppPurchasePrices", "id": "${price1}",
                           "attributes": {"startDate": None},
                           "relationships": {"inAppPurchasePricePoint": {
                               "data": {"type": "inAppPurchasePricePoints",
                                        "id": best["id"]}}}}]})
    s, d = asc("GET", f"/v2/inAppPurchases/{iid}/inAppPurchaseAvailability")
    if s >= 300 or not d.get("data"):
        asc_write("iap availability", "POST",
                  "/v1/inAppPurchaseAvailabilities",
                  {"data": {"type": "inAppPurchaseAvailabilities",
                            "attributes": {"availableInNewTerritories": True},
                            "relationships": {
                                "inAppPurchase": {"data": {
                                    "type": "inAppPurchases", "id": iid}},
                                "availableTerritories": {"data": [
                                    {"type": "territories", "id": t}
                                    for t in territories]}}}})
    else:
        av = asc_all(f"/v1/inAppPurchaseAvailabilities/{d['data']['id']}"
                     "/availableTerritories")
        print("APPLE discount avail territories", len(av))
        if len(av) < len(territories):
            asc_write("iap availability patch", "PATCH",
                      f"/v1/inAppPurchaseAvailabilities/{d['data']['id']}",
                      {"data": {"type": "inAppPurchaseAvailabilities",
                                "id": d["data"]["id"],
                                "attributes": {
                                    "availableInNewTerritories": True},
                                "relationships": {"availableTerritories": {
                                    "data": [{"type": "territories", "id": t}
                                             for t in territories]}}}})
    s, d = asc("GET", f"/v2/inAppPurchases/{iid}/appStoreReviewScreenshot")
    print("APPLE discount reviewScreenshot", s,
          (d.get("data") or {}).get("id"))
    if s >= 300 or not d.get("data"):
        path = "fastlane/screenshots/en-US/designed/01.png"
        data = open(path, "rb").read()
        s, d = asc_write("iap review screenshot reserve", "POST",
                         "/v1/inAppPurchaseAppStoreReviewScreenshots",
                         {"data": {
                             "type": "inAppPurchaseAppStoreReviewScreenshots",
                             "attributes": {"fileName": "01.png",
                                            "fileSize": len(data)},
                             "relationships": {"inAppPurchaseV2": {
                                 "data": {"type": "inAppPurchases",
                                          "id": iid}}}}})
        if s < 300:
            shot = d["data"]
            for op in shot["attributes"].get("uploadOperations", []):
                off, ln = op["offset"], op["length"]
                headers = {h["name"]: h["value"]
                           for h in op.get("requestHeaders", [])}
                r = requests.request(op["method"], op["url"],
                                     headers=headers,
                                     data=data[off:off + ln], timeout=120)
                print(" screenshot chunk", off, ln, "->", r.status_code)
            asc_write("iap review screenshot commit", "PATCH",
                      f"/v1/inAppPurchaseAppStoreReviewScreenshots/{shot['id']}",
                      {"data": {
                          "type": "inAppPurchaseAppStoreReviewScreenshots",
                          "id": shot["id"],
                          "attributes": {
                              "uploaded": True,
                              "sourceFileChecksum":
                                  hashlib.md5(data).hexdigest()}}})
    print("== APPLE AFTER ==")
    apple_show(aid, BASE_ID)
    apple_show(aid, DISC_ID)


def apple_listings():
    app = apple_app()
    if not app:
        FAIL.append("apple app missing")
        return
    aid = app["id"]
    notes = open("docs/store/app-review-notes.txt").read().strip()
    for ver in asc_all(f"/v1/apps/{aid}/appStoreVersions"):
        va = ver["attributes"]
        print("APPLE version", va.get("versionString"),
              va.get("appStoreState"), "releaseType", va.get("releaseType"))
        for loc in asc_all(f"/v1/appStoreVersions/{ver['id']}"
                           "/appStoreVersionLocalizations"):
            a = loc["attributes"]
            locale = a["locale"]
            rd = lambda fn: open(
                f"fastlane/metadata/ios/{locale}/{fn}").read().strip()
            want = {"description": rd("description.txt"),
                    "promotionalText": rd("promotional_text.txt")}
            print("APPLE versionLoc", locale, "desc_len",
                  len(a.get("description") or ""), "->", len(want["description"]),
                  "promo_len", len(a.get("promotionalText") or ""),
                  "->", len(want["promotionalText"]),
                  "eula", "Terms of Use (EULA)" in want["description"],
                  "discount", "6.99" in want["description"])
            if any((a.get(k) or "") != v for k, v in want.items()):
                asc_write(f"versionLoc {locale}", "PATCH",
                          f"/v1/appStoreVersionLocalizations/{loc['id']}",
                          {"data": {"type": "appStoreVersionLocalizations",
                                    "id": loc["id"], "attributes": want}})
            else:
                print("APPLE versionLoc", locale, "already matches repo")
        s, d = asc("GET", f"/v1/appStoreVersions/{ver['id']}"
                   "/appStoreReviewDetail")
        if s < 300 and d.get("data"):
            cur = d["data"]["attributes"].get("notes") or ""
            print("APPLE reviewDetail notes_len", len(cur), "->", len(notes))
            if cur != notes:
                asc_write("review notes", "PATCH",
                          f"/v1/appStoreReviewDetails/{d['data']['id']}",
                          {"data": {"type": "appStoreReviewDetails",
                                    "id": d["data"]["id"],
                                    "attributes": {"notes": notes}}})
        else:
            print("APPLE reviewDetail missing", s)
            FAIL.append("reviewDetail missing")
    note("apple_listings", "version localizations + review notes synced "
         "from repo (no submission)")


# ---------------------------------------------------------------- RevenueCat
RC_API = "https://api.revenuecat.com/v2"


def rc_call(method, path, body=None):
    url = path if path.startswith("http") else RC_API + path
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method, headers={
        "Authorization": "Bearer " + os.environ["REVENUECAT_DEV_KEY"],
        "Content-Type": "application/json", "Accept": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            raw = resp.read().decode("utf-8", "replace")
            return resp.status, (json.loads(raw) if raw else {})
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8", "replace")
        try:
            return e.code, json.loads(raw)
        except Exception:
            return e.code, {"raw": raw[:500]}


def rc_all(path):
    items, url = [], path + ("&" if "?" in path else "?") + "limit=100"
    while url:
        status, data = rc_call("GET", url)
        if status >= 300:
            print("RC GET", url, status, json.dumps(data)[:400])
            FAIL.append(f"rc get {path}")
            break
        items += data.get("items", [])
        nxt = data.get("next_page")
        url = ("https://api.revenuecat.com" + nxt) if nxt else None
    return items


def rc_write(label, method, path, body):
    status, data = rc_call(method, path, body)
    print(label, "->", status)
    if status >= 300:
        print("  ERROR", json.dumps(data)[:600])
        FAIL.append(label)
    return status, data


def rc_state():
    apps = rc_all(f"/projects/{RC_PROJECT}/apps")
    products = rc_all(f"/projects/{RC_PROJECT}/products")
    entitlements = rc_all(f"/projects/{RC_PROJECT}/entitlements")
    offerings = rc_all(f"/projects/{RC_PROJECT}/offerings")
    app_type = {a["id"]: a.get("type") for a in apps}
    prod_by_id = {p["id"]: p for p in products}
    for a in apps:
        flags = {}
        for section in ("app_store", "play_store"):
            for k, v in (a.get(section) or {}).items():
                if k.endswith("_configured"):
                    flags[f"{section}.{k}"] = v
        print("RC app", a["id"], a.get("type"), json.dumps(flags))
    print("RC products", len(products))
    for p in sorted(products, key=lambda x: (str(app_type.get(x.get("app_id"))),
                                             x.get("store_identifier", ""))):
        print(" RC product", app_type.get(p.get("app_id")),
              p.get("store_identifier"), p.get("type"), p.get("state"), p["id"])
    for e in entitlements:
        attached = rc_all(f"/projects/{RC_PROJECT}/entitlements/{e['id']}"
                          "/products")
        ids = [x.get("id") or x.get("product_id") for x in attached]
        print("RC entitlement", e.get("lookup_key"), e["id"], "products",
              sorted(f"{app_type.get(prod_by_id[i].get('app_id'))}:"
                     f"{prod_by_id[i].get('store_identifier')}"
                     for i in ids if i in prod_by_id))
    offering_packages = {}
    for o in offerings:
        pkgs = rc_all(f"/projects/{RC_PROJECT}/offerings/{o['id']}/packages")
        offering_packages[o.get("lookup_key")] = (o, pkgs)
        print("RC offering", o.get("lookup_key"), o["id"],
              "current=", o.get("is_current"))
        for pkg in pkgs:
            attached = rc_all(f"/projects/{RC_PROJECT}/packages/{pkg['id']}"
                              "/products")
            desc = []
            for x in attached:
                pid = (x.get("product_id") or x.get("id")
                       or (x.get("product") or {}).get("id"))
                p = prod_by_id.get(pid, {})
                desc.append(f"{app_type.get(p.get('app_id'))}:"
                            f"{p.get('store_identifier')}")
            print(" RC pkg", pkg.get("lookup_key"), pkg["id"], sorted(desc))
    note("rc_products", str(len(products)))
    return apps, products, entitlements, offering_packages


def rc_sdk_offerings():
    """Real SDK path: public key + v1 offerings endpoint (what the app's
    Purchases.getOfferings() calls). Prices are resolved by the store
    SDK on device; this proves offering/package/product identifiers."""
    for env, platform in (("RC_ANDROID_KEY", "android"),
                          ("RC_IOS_KEY", "ios")):
        key = os.environ.get(env, "")
        print("RC SDK", platform, "key present", bool(key))
        if not key:
            continue
        req = urllib.request.Request(
            "https://api.revenuecat.com/v1/subscribers/"
            "%24RCAnonymousID%3Adiscountverify/offerings",
            headers={"Authorization": "Bearer " + key,
                     "X-Platform": platform, "Accept": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=60) as resp:
                data = json.loads(resp.read().decode("utf-8", "replace"))
                status = resp.status
        except urllib.error.HTTPError as e:
            status = e.code
            data = {"raw": e.read().decode("utf-8", "replace")[:400]}
        print("RC SDK offerings", platform, status)
        if status >= 300:
            print(" ", json.dumps(data)[:400])
            FAIL.append(f"rc sdk {platform}")
            continue
        for off in data.get("offerings", []):
            pkgs = [(p.get("identifier"),
                     p.get("platform_product_identifier")
                     or p.get("product_identifier"))
                    for p in off.get("packages", [])]
            print(" RC SDK offering", off.get("identifier"), pkgs)
        note(f"rc_sdk_{platform}",
             "offerings=" + ",".join(
                 f"{o.get('identifier')}:"
                 + "+".join(str(p.get("platform_product_identifier")
                                or p.get("product_identifier"))
                            for p in o.get("packages", []))
                 for o in data.get("offerings", [])))


def rc_apply():
    print("== RC BEFORE ==")
    apps, products, entitlements, offering_packages = rc_state()
    ios = next((a for a in apps if a.get("type") == "app_store"), None)
    play = next((a for a in apps if a.get("type") == "play_store"), None)
    if not ios or not play:
        FAIL.append("rc apps missing")
        return
    wanted = {}  # suffix -> [rc product ids]
    for suffix in (BASE_ID, DISC_ID):
        wanted[suffix] = []
        for app, store_id in ((ios, f"{BUNDLE}.{suffix}"), (play, suffix)):
            existing = next((p for p in products
                             if p.get("app_id") == app["id"]
                             and p.get("store_identifier") == store_id), None)
            if existing:
                print("RC product exists", app.get("type"), store_id,
                      existing["id"])
                wanted[suffix].append(existing["id"])
            else:
                status, data = rc_write(
                    f"create product {app.get('type')} {store_id}", "POST",
                    f"/projects/{RC_PROJECT}/products",
                    {"store_identifier": store_id, "app_id": app["id"],
                     "type": "non_consumable", "display_name": suffix})
                if status < 300 and data.get("id"):
                    wanted[suffix].append(data["id"])
    pro = next((e for e in entitlements if e.get("lookup_key") == "pro"),
               None)
    if not pro:
        FAIL.append("rc entitlement pro missing")
        return
    all_ids = sorted(set(wanted[BASE_ID] + wanted[DISC_ID]))
    rc_write("attach products to entitlement pro", "POST",
             f"/projects/{RC_PROJECT}/entitlements/{pro['id']}"
             "/actions/attach_products", {"product_ids": all_ids})
    # default offering keeps pro_lifetime; welcome offering carries the
    # discount product (code reads offerings.all['welcome']).
    plan = {"default": BASE_ID, "welcome": DISC_ID}
    for off_key, suffix in plan.items():
        entry = offering_packages.get(off_key)
        if not entry:
            status, data = rc_write(f"create offering {off_key}", "POST",
                                    f"/projects/{RC_PROJECT}/offerings",
                                    {"lookup_key": off_key,
                                     "display_name": off_key.title(),
                                     "is_current": off_key == "default"})
            if status >= 300:
                continue
            entry = (data, [])
        offering, pkgs = entry
        pkg = next((p for p in pkgs
                    if p.get("lookup_key") == "$rc_lifetime"), None)
        if not pkg:
            status, data = rc_write(f"create package {off_key} $rc_lifetime",
                                    "POST",
                                    f"/projects/{RC_PROJECT}/offerings/"
                                    f"{offering['id']}/packages",
                                    {"lookup_key": "$rc_lifetime",
                                     "display_name": suffix})
            if status >= 300:
                continue
            pkg = data
        attached = rc_all(f"/projects/{RC_PROJECT}/packages/{pkg['id']}"
                          "/products")
        attached_ids = [(x.get("product") or {}).get("id")
                        or x.get("product_id") or x.get("id")
                        for x in attached]
        keep = set(wanted[suffix])
        stale = [i for i in attached_ids if i and i not in keep]
        if stale:
            rc_write(f"detach stale from {off_key} pkg", "POST",
                     f"/projects/{RC_PROJECT}/packages/{pkg['id']}"
                     "/actions/detach_products", {"product_ids": stale})
        rc_write(f"attach {suffix} to {off_key} pkg", "POST",
                 f"/projects/{RC_PROJECT}/packages/{pkg['id']}"
                 "/actions/attach_products",
                 {"products": [{"product_id": i,
                                "eligibility_criteria": "all"}
                               for i in wanted[suffix]]})
    print("== RC AFTER ==")
    rc_state()
    rc_sdk_offerings()


def inspect():
    s = play_session()
    print("== PLAY ==")
    play_show(s, BASE_ID)
    play_show(s, DISC_ID)
    app = apple_app()
    print("== APPLE ==")
    if app:
        apple_show(app["id"], BASE_ID)
        apple_show(app["id"], DISC_ID)
    print("== RC ==")
    rc_state()
    rc_sdk_offerings()


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "inspect"
    print("mode", mode, "discount", DISC_ID, "USD", USD)
    if mode == "inspect" or mode == "verify":
        inspect()
    elif mode == "play":
        play_apply()
    elif mode == "apple":
        apple_apply()
    elif mode == "revenuecat":
        rc_apply()
    elif mode == "listings":
        apple_listings()
        play_listings()
    else:
        print("unknown mode", mode)
        return 2
    print("SUMMARY", json.dumps(RESULT, ensure_ascii=False))
    print("FAILURES", FAIL)
    return 1 if FAIL else 0


if __name__ == "__main__":
    sys.exit(main())
