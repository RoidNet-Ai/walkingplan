#!/usr/bin/env python3
"""Read-only live inspection: Play + Apple + RevenueCat for walkingplan.

No writes anywhere (the Play edit is created and deleted, never committed).
Credentials come from CI secrets via env only; values are never printed.
"""
import json
import os
import time

import jwt
import requests
from google.auth.transport.requests import AuthorizedSession
from google.oauth2 import service_account

PKG = os.environ.get("PACKAGE_NAME", "com.roidnet.walkingplan")
BUNDLE = os.environ.get("BUNDLE_ID", "com.roidnet.walkingplan")
NAMES = ["pro_weekly", "pro_monthly", "pro_yearly", "pro_lifetime"]


def money(p):
    if not p:
        return None
    v = int(p.get("units", "0")) + p.get("nanos", 0) / 1e9
    return f"{v:.2f} {p.get('currencyCode')}"


def play():
    print("== PLAY ==")
    creds = service_account.Credentials.from_service_account_info(
        json.loads(os.environ["PLAY_SA_JSON"]),
        scopes=["https://www.googleapis.com/auth/androidpublisher"])
    s = AuthorizedSession(creds)
    base = ("https://androidpublisher.googleapis.com/androidpublisher/v3"
            f"/applications/{PKG}")
    e = s.post(base + "/edits", json={})
    print("PLAY edit create", e.status_code, e.text[:300] if not e.ok else "")
    if e.ok:
        eid = e.json()["id"]
        for what in ("details", "listings", "tracks"):
            d = s.get(f"{base}/edits/{eid}/{what}")
            print(f"PLAY {what}", d.status_code,
                  json.dumps(d.json())[:2500] if d.ok else d.text[:300])
        for l in (s.get(f"{base}/edits/{eid}/listings").json()
                  .get("listings", [])):
            fd = l.get("fullDescription") or ""
            print("PLAY listing fields", l["language"],
                  "title", repr(l.get("title")), len(l.get("title") or ""),
                  "short", repr(l.get("shortDescription")),
                  len(l.get("shortDescription") or ""),
                  "video", l.get("video"))
            print("PLAY listing claims", l["language"],
                  "len", len(fd), "25/41", ("25" in fd or "٢٥" in fd)
                  and ("41" in fd or "٤١" in fd),
                  "rewarded", "rewarded" in fd or "بمكافأة" in fd,
                  "pro_lifetime", "pro_lifetime" in fd,
                  "9.99", "9.99" in fd,
                  "old42", "42" in fd or "٤٢" in fd,
                  "eula", "Terms of Use (EULA)" in fd,
                  "privacy", "app-privacy" in fd)
        # images per listing language
        d = s.get(f"{base}/edits/{eid}/listings")
        langs = [l["language"] for l in d.json().get("listings", [])] if d.ok else []
        for lang in langs:
            for itype in ("icon", "featureGraphic", "phoneScreenshots",
                          "sevenInchScreenshots", "tenInchScreenshots"):
                r = s.get(f"{base}/edits/{eid}/listings/{lang}/{itype}")
                n = len(r.json().get("images", [])) if r.ok else -1
                print("PLAY images", lang, itype, r.status_code, "count", n,
                      [(i.get("sha1"), i.get("url"))
                       for i in r.json().get("images", [])]
                      if itype in ("icon", "featureGraphic") else "")
        s.delete(f"{base}/edits/{eid}")
        print("PLAY edit deleted (nothing committed)")
    for name in NAMES:
        pid = f"{PKG}.{name}"
        r = s.get(f"{base}/subscriptions/{pid}")
        if r.ok:
            sub = r.json()
            for bp in sub.get("basePlans", []):
                regs = {rc["regionCode"]: money(rc.get("price"))
                        for rc in bp.get("regionalConfigs", [])
                        if rc["regionCode"] in ("US", "TR")}
                other = bp.get("otherRegionsConfig") or {}
                print("PLAY sub", name, bp["basePlanId"], bp.get("state"),
                      regs, "otherUSD", money(other.get("usdPrice")),
                      "regions", len(bp.get("regionalConfigs", [])))
            continue
        r = s.get(f"{base}/oneTimeProducts/{pid}")
        if r.ok:
            otp = r.json()
            print("PLAY otp listings", json.dumps(otp.get("listings"))[:400])
            for po in otp.get("purchaseOptions", []):
                regs = {rc["regionCode"]: money(rc.get("price"))
                        for rc in po.get(
                            "regionalPricingAndAvailabilityConfigs", [])
                        if rc["regionCode"] in ("US", "TR")}
                new = po.get("newRegionsConfig") or {}
                print("PLAY otp", name, po.get("purchaseOptionId"),
                      po.get("state"), regs, "newUSD",
                      money(new.get("usdPrice")), "regions",
                      len(po.get("regionalPricingAndAvailabilityConfigs", [])))
        else:
            print("PLAY product missing", name, r.status_code, r.text[:200])


ASC = "https://api.appstoreconnect.apple.com"


def asc_token():
    now = int(time.time())
    return jwt.encode(
        {"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 900,
         "aud": "appstoreconnect-v1"},
        os.environ["ASC_KEY_P8"], algorithm="ES256",
        headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})


def asc_get(path, **params):
    r = requests.get(ASC + path, params=params or None,
                     headers={"Authorization": "Bearer " + asc_token()},
                     timeout=60)
    return r.status_code, (r.json() if r.text else {})


def asc_all(path, **params):
    out, url, p = [], path, dict(params, limit=200)
    while url:
        s, d = asc_get(url, **p)
        if s >= 300:
            print("ASC GET", url, s, json.dumps(d)[:300])
            break
        out += d.get("data", [])
        nxt = (d.get("links") or {}).get("next")
        url = nxt.replace(ASC, "") if nxt else None
        p = {}
    return out


def footer_check(desc):
    d = desc or ""
    return {
        "terms_eula_label": "Terms of Use (EULA)" in d,
        "terms_url": "app-terms" in d,
        "privacy_label": "Privacy" in d,
        "privacy_url": "app-privacy" in d,
        "len": len(d),
    }


def apple():
    print("== APPLE ==")
    apps = asc_all("/v1/apps", **{"filter[bundleId]": BUNDLE})
    if not apps:
        print("APPLE app not found for bundle", BUNDLE)
        return
    app = apps[0]
    aid = app["id"]
    print("APPLE app", aid, app["attributes"].get("name"),
          "sku", app["attributes"].get("sku"),
          "primaryLocale", app["attributes"].get("primaryLocale"))
    for info in asc_all(f"/v1/apps/{aid}/appInfos"):
        print("APPLE appInfo", info["id"], info["attributes"].get("state"),
              "ageRating", info["attributes"].get("appStoreAgeRating"))
        for cat in ("primaryCategory", "secondaryCategory"):
            s, d = asc_get(f"/v1/appInfos/{info['id']}/{cat}")
            print("APPLE", cat, s,
                  (d.get("data") or {}).get("id") if s < 300 else "")
        for loc in asc_all(f"/v1/appInfos/{info['id']}/appInfoLocalizations"):
            a = loc["attributes"]
            print("APPLE appInfoLoc", a.get("locale"), "name", a.get("name"),
                  len(a.get("name") or ""), "subtitle", a.get("subtitle"),
                  len(a.get("subtitle") or ""),
                  "privacyPolicyUrl", a.get("privacyPolicyUrl"),
                  "privacyChoicesUrl", a.get("privacyChoicesUrl"))
    # availability (paginated relationship read; included caps at 50)
    s, d = asc_get(f"/v2/appAvailabilities/{aid}")
    if s >= 300:
        print("APPLE availability", s, json.dumps(d)[:300])
    else:
        tas = asc_all(f"/v2/appAvailabilities/{aid}/territoryAvailabilities",
                      include="territory")
        avail = [i for i in tas if i["attributes"].get("available")]
        terr = {i["relationships"]["territory"]["data"]["id"]
                for i in avail
                if i.get("relationships", {}).get("territory", {}).get("data")}
        print("APPLE availability territories", len(tas),
              "available", len(avail), "TUR", "TUR" in terr,
              "USA", "USA" in terr,
              "availableInNewTerritories",
              d.get("data", {}).get("attributes", {}).get(
                  "availableInNewTerritories"))
    for ver in asc_all(f"/v1/apps/{aid}/appStoreVersions"):
        va = ver["attributes"]
        print("APPLE version", va.get("versionString"),
              va.get("appStoreState"), "releaseType", va.get("releaseType"),
              "platform", va.get("platform"),
              "copyright", va.get("copyright"))
        s, d = asc_get(f"/v1/appStoreVersions/{ver['id']}/build")
        print("APPLE version build", s,
              (d.get("data") or {}).get("attributes", {}).get("version")
              if s < 300 else json.dumps(d)[:200])
        for loc in asc_all(
                f"/v1/appStoreVersions/{ver['id']}"
                "/appStoreVersionLocalizations"):
            a = loc["attributes"]
            print("APPLE versionLoc", a.get("locale"),
                  "supportUrl", a.get("supportUrl"),
                  "marketingUrl", a.get("marketingUrl"),
                  "promo_len", len(a.get("promotionalText") or ""), "keywords_len", len(a.get("keywords") or ""), "desc_len", len(a.get("description") or ""), "whatsNew", a.get("whatsNew"),
                  "keywords", a.get("keywords"),
                  "desc", footer_check(a.get("description")),
                  "claims", {
                      "25/41": ("25" in (a.get("description") or "")
                                or "٢٥" in (a.get("description") or ""))
                      and ("41" in (a.get("description") or "")
                           or "٤١" in (a.get("description") or "")),
                      "rewarded": "rewarded" in (a.get("description") or "")
                      or "بمكافأة" in (a.get("description") or ""),
                      "pro_lifetime": "pro_lifetime" in
                      (a.get("description") or ""),
                      "9.99": "9.99" in (a.get("description") or ""),
                      "old42": "42" in (a.get("description") or "")
                      or "٤٢" in (a.get("description") or "")},
                  "promo", a.get("promotionalText"))
            for ss in asc_all(
                    f"/v1/appStoreVersionLocalizations/{loc['id']}"
                    "/appScreenshotSets"):
                shots = asc_all(
                    f"/v1/appScreenshotSets/{ss['id']}/appScreenshots")
                states = [x["attributes"].get("assetDeliveryState", {})
                          .get("state") for x in shots]
                print("APPLE screenshots", a.get("locale"),
                      ss["attributes"].get("screenshotDisplayType"),
                      "count", len(shots), states)
            for pl in asc_all(
                    f"/v1/appStoreVersionLocalizations/{loc['id']}"
                    "/placements", limit=50):
                print("APPLE placement", a.get("locale"),
                      json.dumps(pl.get("attributes"))[:300])
        s, d = asc_get(f"/v1/appStoreVersions/{ver['id']}"
                       "/appStoreReviewDetail")
        if s < 300 and d.get("data"):
            a = d["data"]["attributes"]
            notes = a.get("notes") or ""
            print("APPLE reviewDetail claims",
                  "25/41", "25 of the 66" in notes and "41" in notes,
                  "rewarded", "rewarded" in notes,
                  "old", "completely free" in notes)
            print("APPLE reviewDetail notes_len", len(notes),
                  "contactEmail set", bool(a.get("contactEmail")),
                  "demoAccountRequired", a.get("demoAccountRequired"))
        else:
            print("APPLE reviewDetail", s, json.dumps(d)[:200])
    # asset library
    s, d = asc_get(f"/v1/apps/{aid}/assetLibrary")
    if s < 300 and d.get("data"):
        lib = d["data"]["id"]
        imgs = asc_all(f"/v1/appAssetLibraries/{lib}/images", limit=100)
        for im in imgs:
            print("APPLE assetLibrary image",
                  json.dumps(im.get("attributes"))[:300])
        print("APPLE assetLibrary images total", len(imgs))
    else:
        print("APPLE assetLibrary", s, json.dumps(d)[:200])
    # products
    subs = {}
    for g in asc_all(f"/v1/apps/{aid}/subscriptionGroups"):
        print("APPLE subGroup", g["id"],
              g["attributes"].get("referenceName"))
        for sub in asc_all(f"/v1/subscriptionGroups/{g['id']}/subscriptions"):
            subs[sub["attributes"]["productId"]] = sub
    iaps = {i["attributes"]["productId"]: i
            for i in asc_all(f"/v1/apps/{aid}/inAppPurchasesV2")}
    print("APPLE all subs", sorted(subs))
    print("APPLE all iaps", sorted(iaps))
    for name in NAMES:
        pid = f"{BUNDLE}.{name}"
        if pid in subs:
            sub = subs[pid]
            print("APPLE sub", name, sub["attributes"].get("state"),
                  sub["attributes"].get("subscriptionPeriod"))
        elif pid in iaps:
            iap = iaps[pid]
            s, d = asc_get(f"/v2/inAppPurchases/{iap['id']}/iapPriceSchedule",
                           include="baseTerritory,manualPrices")
            print("APPLE iap", name, iap["attributes"].get("state"),
                  "type", iap["attributes"].get("inAppPurchaseType"),
                  "schedule", s, json.dumps(d)[:600])
        else:
            print("APPLE product missing", name)


def revenuecat():
    print("== REVENUECAT ==")
    key = os.environ.get("REVENUECAT_DEV_KEY", "")
    if not key:
        print("RC no key in env")
        return
    h = {"Authorization": "Bearer " + key}
    base = "https://api.revenuecat.com/v2"
    projects, url = [], base + "/projects?limit=100"
    while url:
        r = requests.get(url, headers=h, timeout=60)
        print("RC projects page", r.status_code)
        if not r.ok:
            print(r.text[:300])
            return
        d = r.json()
        projects += d.get("items", [])
        nxt = d.get("next_page")
        url = ("https://api.revenuecat.com" + nxt) if nxt else None
    print("RC projects total", len(projects))
    for p in projects:
        if "walk" in (p.get("name") or "").lower():
            print("RC project match", p["id"], p.get("name"))
            pid = p["id"]
            for what in ("apps", "products", "entitlements", "offerings"):
                r = requests.get(f"{base}/projects/{pid}/{what}?limit=100",
                                 headers=h, timeout=60)
                print("RC", what, r.status_code,
                      json.dumps(r.json())[:3000] if r.ok else r.text[:300])


if __name__ == "__main__":
    play()
    apple()
    revenuecat()
    print("INSPECT OK")
