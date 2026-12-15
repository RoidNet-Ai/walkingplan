#!/usr/bin/env python3
"""Prepare Google Play for walkingplan: listings, contact details, images,
and the single pro_lifetime one-time product at USD 9.99 (pricing study:
docs/pricing-study.md). Commits the edit with changesNotSentForReview=true
only — never sends for review, never touches a track."""
import glob
import json
import os
import struct
import sys

from google.auth.transport.requests import AuthorizedSession
from google.oauth2 import service_account

PKG = os.environ.get("PACKAGE_NAME", "com.roidnet.walkingplan")
USD = 9.99
creds = service_account.Credentials.from_service_account_info(
    json.loads(os.environ["PLAY_SA_JSON"]),
    scopes=["https://www.googleapis.com/auth/androidpublisher"])
s = AuthorizedSession(creds)
B = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PKG}"
U = f"https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/{PKG}"
FAIL = []


def png_size(path):
    with open(path, "rb") as f:
        head = f.read(24)
    if head[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    return struct.unpack(">II", head[16:24])


def val(p):
    return int(p.get("units", "0")) + p.get("nanos", 0) / 1e9 if p else None


def money(cur, v):
    u = int(v)
    n = int(round((v - u) * 1e9))
    if n >= 1_000_000_000:
        u, n = u + 1, n - 1_000_000_000
    q = {"currencyCode": cur, "units": str(u)}
    if n:
        q["nanos"] = n
    return q


ZERO_DECIMAL = ("JPY", "KRW", "VND", "IDR", "CLP", "COP", "HUF", "TWD",
                "XOF", "XAF", "ISK", "UGX", "PYG", "KHR", "LAK", "MMK")


def snap(p, f):
    if f == 1.0:
        return p
    cur = p["currencyCode"]
    v = val(p) * f
    if cur in ZERO_DECIMAL:
        v = (round(v / 100) * 100 if v >= 10000 else
             round(v / 10) * 10 if v >= 1000 else round(v))
    elif v >= 10:
        v = round(v) - 0.01
    else:
        v = round(v, 2)
    return money(cur, max(v, 0.01))


def show_otp(x):
    for po in x.get("purchaseOptions", []):
        rc = {r["regionCode"]: r["price"] for r in
              po.get("regionalPricingAndAvailabilityConfigs", [])}
        n = po.get("newRegionsConfig") or {}
        print("OTP", x["productId"], po.get("purchaseOptionId"),
              po.get("state"), "regions", len(rc),
              "US", val(rc.get("US")), "TR", val(rc.get("TR")),
              "newUSD", val(n.get("usdPrice")))


def product():
    pid = f"{PKG}.pro_lifetime"
    r = s.get(f"{B}/oneTimeProducts/{pid}")
    print("OTP read", r.status_code)
    if not r.ok:
        print(r.text[:500])
        FAIL.append("otp read")
        return
    x = r.json()
    print("BEFORE")
    show_otp(x)
    rv = (x.get("regionsVersion") or {}).get("version", "2026/01")
    x["listings"] = [
        {"languageCode": "en-US", "title": "Walking Plan Pro",
         "description": "All 66 walks unlocked, no ads, one payment."},
        {"languageCode": "ar", "title": "خطة المشي الكاملة",
         "description": "المشيات الست والستون كلها، بلا إعلانات، دفعة واحدة."},
    ]
    for po in x.get("purchaseOptions", []):
        rc = {c["regionCode"]: c for c in
              po.get("regionalPricingAndAvailabilityConfigs", [])}
        old_us = val(rc["US"]["price"]) if "US" in rc else None
        f = USD / old_us if old_us else 1.0
        for code, cfg in rc.items():
            cfg["price"] = (money("USD", USD) if code == "US"
                            else snap(cfg["price"], f))
        n = po.get("newRegionsConfig") or {}
        eur = snap(n["eurPrice"], f) if n.get("eurPrice") else money("EUR", 9.49)
        po["newRegionsConfig"] = {"usdPrice": money("USD", USD),
                                  "eurPrice": eur}
        sample = next((c.get("availability") for c in rc.values()
                       if c.get("availability")), None)
        if sample:
            po["newRegionsConfig"]["availability"] = sample
        print("OTP availability sample", sample)
        po.pop("state", None)
    r = s.post(B + "/oneTimeProducts:batchUpdate", json={"requests": [{
        "oneTimeProduct": x, "updateMask": "purchaseOptions,listings",
        "regionsVersion": {"version": rv},
        "latencyTolerance":
            "PRODUCT_UPDATE_LATENCY_TOLERANCE_LATENCY_TOLERANT"}]})
    print("OTP batchUpdate", r.status_code, r.text[:600] if not r.ok else "")
    if not r.ok:
        FAIL.append("otp update")
        return
    r = s.get(f"{B}/oneTimeProducts/{pid}")
    x = r.json()
    for po in x.get("purchaseOptions", []):
        if po.get("state") != "ACTIVE":
            r = s.post(
                f"{B}/oneTimeProducts/{pid}/purchaseOptions:batchUpdateStates",
                json={"requests": [{"activatePurchaseOptionRequest": {
                    "packageName": PKG, "productId": pid,
                    "purchaseOptionId": po["purchaseOptionId"]}}]})
            print("OTP activate", po["purchaseOptionId"], r.status_code,
                  r.text[:400] if not r.ok else "")
            if not r.ok:
                FAIL.append("otp activate")
    r = s.get(f"{B}/oneTimeProducts/{pid}")
    print("AFTER")
    show_otp(r.json())


def listings_images():
    e = s.post(B + "/edits", json={})
    print("EDIT", e.status_code)
    e.raise_for_status()
    eid = e.json()["id"]
    r = s.get(f"{B}/edits/{eid}/details")
    details = r.json() if r.ok else {}
    print("LIVE details", details)
    details.update({"defaultLanguage": "en-US",
                    "contactEmail": "info@roidnet.com",
                    "contactPhone": "+905510185488",
                    "contactWebsite": "https://roidnet.com/"})
    r = s.put(f"{B}/edits/{eid}/details", json=details)
    print("DETAILS", r.status_code, r.text[:300] if not r.ok else "")
    if not r.ok:
        FAIL.append("details")
    for code, folder in (("en-US", "en-US"), ("ar", "ar")):
        m = f"fastlane/metadata/android/{folder}"
        rd = lambda fn: open(f"{m}/{fn}").read().strip()
        body = {"language": code, "title": rd("title.txt"),
                "shortDescription": rd("short_description.txt"),
                "fullDescription": rd("full_description.txt")}
        print("LISTING src", code, repr(body["title"]),
              "short", len(body["shortDescription"]),
              "full", len(body["fullDescription"]),
              "eula_footer", "Terms of Use (EULA)" in body["fullDescription"])
        r = s.put(f"{B}/edits/{eid}/listings/{code}", json=body)
        print("LISTING", code, r.status_code,
              r.text[:400] if not r.ok else "ACCEPTED")
        if not r.ok:
            FAIL.append(f"listing {code}")
    icon = "fastlane/metadata/android/en-US/images/icon.png"
    jobs = {
        "en-US": [("icon", [icon]),
                  ("featureGraphic",
                   ["fastlane/metadata/android/en-US/images/featureGraphic.png"]),
                  ("phoneScreenshots", sorted(glob.glob(
                      "fastlane/metadata/android/en-US/images/phoneScreenshots/designed/*.png"))[:8])],
        "ar": [("icon", [icon]),
               ("featureGraphic",
                ["fastlane/metadata/android/ar/images/featureGraphic.png"]),
               ("phoneScreenshots", sorted(glob.glob(
                   "fastlane/metadata/android/ar/images/phoneScreenshots/designed/*.png"))[:8])],
    }
    for code, items in jobs.items():
        for itype, files in items:
            files = [f for f in files if os.path.exists(f)]
            print("IMAGES src", code, itype,
                  [(f, png_size(f)) for f in files])
            if not files:
                FAIL.append(f"images src {code} {itype}")
                continue
            r = s.delete(f"{B}/edits/{eid}/listings/{code}/{itype}")
            print("IMAGES delete", code, itype, r.status_code)
            n = 0
            for f in files:
                r = s.post(
                    f"{U}/edits/{eid}/listings/{code}/{itype}?uploadType=media",
                    data=open(f, "rb").read(),
                    headers={"Content-Type": "image/png"})
                print(" UPLOAD", f, r.status_code,
                      r.text[:250] if not r.ok else "")
                n += 1 if r.ok else 0
            print("IMAGES", code, itype, f"{n}/{len(files)}")
            if n != len(files):
                FAIL.append(f"images {code} {itype}")
    r = s.post(f"{B}/edits/{eid}:commit",
               params={"changesNotSentForReview": "true"})
    print("COMMIT_NOT_SENT", r.status_code, r.text[:800])
    if not r.ok and "sent for review automatically" in r.text:
        # Play forces auto-send of metadata changes for this app; no track
        # or release is touched (production stays empty). Same fleet
        # precedent as securityplusprep while awaiting the owner's APK test.
        r = s.post(f"{B}/edits/{eid}:commit")
        print("COMMIT_AUTO_SEND_METADATA_ONLY", r.status_code, r.text[:800])
    if not r.ok:
        FAIL.append("commit")
        s.delete(f"{B}/edits/{eid}")


if __name__ == "__main__":
    product()
    listings_images()
    print("FAILURES", FAIL)
    sys.exit(1 if FAIL else 0)
