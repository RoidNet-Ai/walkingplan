#!/usr/bin/env python3
"""Prepare App Store Connect for walkingplan (no submission, no build):
listing text + EULA/Privacy footer, releaseType MANUAL, territory
availability, App Review notes, and the single pro_lifetime IAP at
USD 9.99 base (Apple equalizes). Idempotent; prints before/after."""
import hashlib
import json
import os
import sys
import time

import jwt
import requests

API = "https://api.appstoreconnect.apple.com"
BUNDLE = os.environ.get("BUNDLE_ID", "com.roidnet.walkingplan")
USD = 9.99
FAIL = []
# Promotional text source of truth: fastlane/metadata/ios/<locale>/
# promotional_text.txt (169/170 en-US, 168/170 ar-SA chars).


def token():
    now = int(time.time())
    return jwt.encode(
        {"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 900,
         "aud": "appstoreconnect-v1"},
        os.environ["ASC_KEY_P8"], algorithm="ES256",
        headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})


def call(method, path, body=None, **params):
    r = requests.request(method, API + path, params=params or None,
                         json=body, timeout=90,
                         headers={"Authorization": "Bearer " + token()})
    try:
        d = r.json() if r.text else {}
    except Exception:
        d = {"raw": r.text[:500]}
    return r.status_code, d


def getall(path, **params):
    out, url, p = [], path, dict(params, limit=200)
    while url:
        s, d = call("GET", url, **p)
        if s >= 300:
            print("GET", url, s, json.dumps(d)[:300])
            break
        out += d.get("data", [])
        nxt = (d.get("links") or {}).get("next")
        url = nxt.replace(API, "") if nxt else None
        p = {}
    return out


def write(label, method, path, body):
    s, d = call(method, path, body)
    print(label, "->", s, json.dumps(d)[:400] if s >= 300 else "")
    if s >= 300:
        FAIL.append(label)
    return s, d


def rd(path):
    return open(path).read().strip()


def iap_prices(iap_id):
    s, d = call("GET", f"/v2/inAppPurchases/{iap_id}/iapPriceSchedule")
    if s >= 300 or not d.get("data"):
        return s, {}
    sid = d["data"]["id"]
    s, d = call("GET", f"/v1/inAppPurchasePriceSchedules/{sid}/manualPrices",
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


def main():
    apps = getall("/v1/apps", **{"filter[bundleId]": BUNDLE})
    if not apps:
        print("app not found")
        return 1
    app = apps[0]
    aid = app["id"]
    print("APP", aid, app["attributes"].get("name"))
    territories = [t["id"] for t in getall("/v1/territories")]
    print("territories total", len(territories))

    # App info localizations: name/subtitle/privacy URL from repo sources.
    for info in getall(f"/v1/apps/{aid}/appInfos"):
        s, d = call("GET", f"/v1/appInfos/{info['id']}/primaryCategory")
        print("primaryCategory", s,
              (d.get("data") or {}).get("id") if s < 300 else "")
        if s >= 300 or (d.get("data") or {}).get("id") != "HEALTH_AND_FITNESS":
            write("set primaryCategory", "PATCH", f"/v1/appInfos/{info['id']}",
                  {"data": {"type": "appInfos", "id": info["id"],
                            "relationships": {"primaryCategory": {
                                "data": {"type": "appCategories",
                                         "id": "HEALTH_AND_FITNESS"}}}}})
        s, d = call("GET", f"/v1/appInfos/{info['id']}/secondaryCategory")
        print("secondaryCategory", s,
              (d.get("data") or {}).get("id") if s < 300 else "")
        if s >= 300 or (d.get("data") or {}).get("id") != "LIFESTYLE":
            write("set secondaryCategory", "PATCH", f"/v1/appInfos/{info['id']}",
                  {"data": {"type": "appInfos", "id": info["id"],
                            "relationships": {"secondaryCategory": {
                                "data": {"type": "appCategories",
                                         "id": "LIFESTYLE"}}}}})
        for loc in getall(f"/v1/appInfos/{info['id']}/appInfoLocalizations"):
            a = loc["attributes"]
            locale = a["locale"]
            want = {"name": rd(f"fastlane/metadata/ios/{locale}/name.txt"),
                    "subtitle": rd(f"fastlane/metadata/ios/{locale}/subtitle.txt"),
                    "privacyPolicyUrl": rd(
                        f"fastlane/metadata/ios/{locale}/privacy_url.txt")}
            print("appInfoLoc", locale, "live", a.get("name"),
                  len(a.get("name") or ""), "|", a.get("subtitle"),
                  len(a.get("subtitle") or ""), "|",
                  a.get("privacyPolicyUrl"))
            if any(a.get(k) != v for k, v in want.items()):
                write(f"appInfoLoc {locale}", "PATCH",
                      f"/v1/appInfoLocalizations/{loc['id']}",
                      {"data": {"type": "appInfoLocalizations",
                                "id": loc["id"], "attributes": want}})

    # Territory availability.
    s, d = call("GET", f"/v2/appAvailabilities/{aid}")
    if s >= 300 or not d.get("data"):
        print("availability missing", s, json.dumps(d)[:300])
        write("create availability", "POST", "/v2/appAvailabilities",
              {"data": {"type": "appAvailabilities",
                        "attributes": {"availableInNewTerritories": True},
                        "relationships": {
                            "app": {"data": {"type": "apps", "id": aid}},
                            "territoryAvailabilities": {"data": [
                                {"type": "territoryAvailabilities",
                                 "id": "${ta%d}" % i}
                                for i in range(len(territories))]}}},
               "included": [
                   {"type": "territoryAvailabilities", "id": "${ta%d}" % i,
                    "attributes": {"available": True},
                    "relationships": {"territory": {
                        "data": {"type": "territories", "id": t}}}}
                   for i, t in enumerate(territories)]})
    else:
        tas = getall(f"/v2/appAvailabilities/{aid}/territoryAvailabilities")
        avail = [i for i in tas if i["attributes"].get("available")]
        print("availability territories", len(tas), "available", len(avail),
              "availableInNewTerritories",
              d["data"]["attributes"].get("availableInNewTerritories"))

    # Version: MANUAL release, listing text, review notes.
    notes = open("docs/store/app-review-notes.txt").read().strip()
    for ver in getall(f"/v1/apps/{aid}/appStoreVersions"):
        va = ver["attributes"]
        print("VERSION", va.get("versionString"), va.get("appStoreState"),
              "releaseType", va.get("releaseType"))
        vwant = {}
        if va.get("releaseType") != "MANUAL":
            vwant["releaseType"] = "MANUAL"
        if va.get("copyright") != "2026 RoidNet":
            vwant["copyright"] = "2026 RoidNet"
        print("VERSION copyright", va.get("copyright"))
        if vwant:
            write("version attrs", "PATCH",
                  f"/v1/appStoreVersions/{ver['id']}",
                  {"data": {"type": "appStoreVersions", "id": ver["id"],
                            "attributes": vwant}})
        for loc in getall(f"/v1/appStoreVersions/{ver['id']}"
                          "/appStoreVersionLocalizations"):
            a = loc["attributes"]
            locale = a["locale"]
            want = {
                "description": rd(
                    f"fastlane/metadata/ios/{locale}/description.txt"),
                "keywords": rd(f"fastlane/metadata/ios/{locale}/keywords.txt"),
                "supportUrl": rd(
                    f"fastlane/metadata/ios/{locale}/support_url.txt"),
                "marketingUrl": "https://roidnet.com/",
                "promotionalText": rd(
                    f"fastlane/metadata/ios/{locale}/promotional_text.txt"),
            }
            print("versionLoc", locale, "desc_len", len(a.get("description") or ""),
                  "keywords_len", len(a.get("keywords") or ""),
                  "promo_len", len(a.get("promotionalText") or ""),
                  "supportUrl", a.get("supportUrl"),
                  "marketingUrl", a.get("marketingUrl"))
            if any((a.get(k) or "") != v for k, v in want.items()):
                write(f"versionLoc {locale}", "PATCH",
                      f"/v1/appStoreVersionLocalizations/{loc['id']}",
                      {"data": {"type": "appStoreVersionLocalizations",
                                "id": loc["id"], "attributes": want}})
        s, d = call("GET", f"/v1/appStoreVersions/{ver['id']}"
                    "/appStoreReviewDetail")
        if s < 300 and d.get("data"):
            a = d["data"]["attributes"]
            print("reviewDetail notes_len", len(a.get("notes") or ""))
            if (a.get("notes") or "") != notes:
                write("review notes", "PATCH",
                      f"/v1/appStoreReviewDetails/{d['data']['id']}",
                      {"data": {"type": "appStoreReviewDetails",
                                "id": d["data"]["id"],
                                "attributes": {"notes": notes}}})
        else:
            print("reviewDetail missing", s, json.dumps(d)[:300])
            FAIL.append("reviewDetail missing")

    # The single IAP.
    iaps = {i["attributes"]["productId"]: i
            for i in getall(f"/v1/apps/{aid}/inAppPurchasesV2")}
    pid = f"{BUNDLE}.pro_lifetime"
    iap = iaps.get(pid)
    if not iap:
        print("IAP missing", pid)
        return 1
    print("IAP", pid, iap["attributes"].get("state"))
    locs = {"en-US": ("Walking Plan Pro",
                      "All 66 walks unlocked, no ads, one payment."),
            "ar-SA": ("خطة المشي الكاملة",
                      "المشيات الست والستون كلها، بلا إعلانات، دفعة واحدة.")}
    have = {l["attributes"]["locale"]: l for l in
            getall(f"/v2/inAppPurchases/{iap['id']}/inAppPurchaseLocalizations")}
    for locale, (name, desc) in locs.items():
        if locale in have:
            cur = have[locale]["attributes"]
            if cur.get("name") != name or cur.get("description") != desc:
                write(f"iap loc {locale}", "PATCH",
                      f"/v1/inAppPurchaseLocalizations/{have[locale]['id']}",
                      {"data": {"type": "inAppPurchaseLocalizations",
                                "id": have[locale]["id"],
                                "attributes": {"name": name,
                                               "description": desc}}})
        else:
            write(f"iap loc {locale}", "POST", "/v1/inAppPurchaseLocalizations",
                  {"data": {"type": "inAppPurchaseLocalizations",
                            "attributes": {"name": name, "description": desc,
                                           "locale": locale},
                            "relationships": {"inAppPurchaseV2": {
                                "data": {"type": "inAppPurchases",
                                         "id": iap["id"]}}}}})
    s, prices = iap_prices(iap["id"])
    print("IAP prices before", s, prices)
    usa = prices.get("USA")
    if usa is None or abs(float(usa) - USD) > 0.005:
        pts = getall(f"/v2/inAppPurchases/{iap['id']}/pricePoints",
                     **{"filter[territory]": "USA"})
        best = min(pts, key=lambda p: abs(
            float(p["attributes"]["customerPrice"]) - USD), default=None)
        print("USA pricePoints", len(pts), "best",
              best["attributes"]["customerPrice"] if best else None)
        if best:
            write("iap price schedule", "POST",
                  "/v1/inAppPurchasePriceSchedules",
                  {"data": {"type": "inAppPurchasePriceSchedules",
                            "relationships": {
                                "inAppPurchase": {"data": {
                                    "type": "inAppPurchases",
                                    "id": iap["id"]}},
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
    s, d = call("GET", f"/v2/inAppPurchases/{iap['id']}"
                "/inAppPurchaseAvailability")
    print("IAP availability", s, bool(d.get("data")))
    if s >= 300 or not d.get("data"):
        write("iap availability", "POST", "/v1/inAppPurchaseAvailabilities",
              {"data": {"type": "inAppPurchaseAvailabilities",
                        "attributes": {"availableInNewTerritories": True},
                        "relationships": {
                            "inAppPurchase": {"data": {
                                "type": "inAppPurchases", "id": iap["id"]}},
                            "availableTerritories": {"data": [
                                {"type": "territories", "id": t}
                                for t in territories]}}}})
    s, d = call("GET", f"/v2/inAppPurchases/{iap['id']}"
                "/appStoreReviewScreenshot")
    print("IAP reviewScreenshot", s, (d.get("data") or {}).get("id"))
    if s >= 300 or not d.get("data"):
        path = "fastlane/screenshots/en-US/designed/01.png"
        data = open(path, "rb").read()
        s, d = write("iap review screenshot reserve", "POST",
                     "/v1/inAppPurchaseAppStoreReviewScreenshots",
                     {"data": {"type": "inAppPurchaseAppStoreReviewScreenshots",
                               "attributes": {"fileName": "01.png",
                                              "fileSize": len(data)},
                               "relationships": {"inAppPurchaseV2": {
                                   "data": {"type": "inAppPurchases",
                                            "id": iap["id"]}}}}})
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
            write("iap review screenshot commit", "PATCH",
                  f"/v1/inAppPurchaseAppStoreReviewScreenshots/{shot['id']}",
                  {"data": {"type": "inAppPurchaseAppStoreReviewScreenshots",
                            "id": shot["id"],
                            "attributes": {
                                "uploaded": True,
                                "sourceFileChecksum":
                                    hashlib.md5(data).hexdigest()}}})
    s, prices = iap_prices(iap["id"])
    print("IAP prices after", s, prices)
    print("FAILURES", FAIL)
    return 1 if FAIL else 0


if __name__ == "__main__":
    sys.exit(main())
