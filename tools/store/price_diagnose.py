#!/usr/bin/env python3
"""Why do paywall prices not show? Live evidence, no secret values printed.

1. The injected RC_ANDROID_KEY: call the RevenueCat SDK offerings endpoint
   with it and print offering/product identifiers it returns.
2. RevenueCat API v2 (dev key): project apps + offerings + products.
3. Play: tracks (what versionCodes are on which track) and one-time
   products with prices/regions.
"""
import json, os, urllib.request, urllib.error

def call(url, headers=None):
    r = urllib.request.Request(url, headers=headers or {})
    try:
        with urllib.request.urlopen(r, timeout=60) as resp:
            return resp.status, json.loads(resp.read().decode() or "{}")
    except urllib.error.HTTPError as e:
        try: return e.code, json.loads(e.read().decode() or "{}")
        except Exception: return e.code, {}

rc_android = os.environ.get("RC_ANDROID_KEY", "")
print("RC_ANDROID_KEY present:", bool(rc_android), "prefix:", rc_android[:5])
s, d = call(
    "https://api.revenuecat.com/v1/subscribers/%24RCAnonymousID%3Aprice-diagnose/offerings",
    {"Authorization": f"Bearer {rc_android}", "X-Platform": "android",
     "Content-Type": "application/json"})
print("SDK offerings status:", s)
for o in d.get("offerings", []):
    print("SDK offering", o.get("identifier"),
          [p.get("platform_product_identifier") for p in o.get("packages", [])])
print("SDK current_offering_id:", d.get("current_offering_id"))

dev = os.environ.get("REVENUECAT_DEV_KEY", "")
proj = "proj899eda79"
for path in [f"/v2/projects/{proj}/apps", f"/v2/projects/{proj}/offerings",
             f"/v2/projects/{proj}/products?limit=50"]:
    s, d = call("https://api.revenuecat.com" + path,
                {"Authorization": f"Bearer {dev}"})
    print("RC", path, s)
    for item in d.get("items", []):
        print("  ", {k: item.get(k) for k in
              ("id", "name", "type", "lookup_key", "store_identifier", "state")
              if item.get(k)})

# Play via service account
try:
    from google.oauth2 import service_account
    from google.auth.transport.requests import Request as GRequest
    info = json.loads(os.environ["PLAY_SA_JSON"])
    creds = service_account.Credentials.from_service_account_info(
        info, scopes=["https://www.googleapis.com/auth/androidpublisher"])
    creds.refresh(GRequest())
    tok = creds.token
    pkg = "com.roidnet.walkingplan"
    base = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}"
    s, d = call(base + "/edits", {"Authorization": f"Bearer {tok}"})
    # POST needed; use urllib directly
    req = urllib.request.Request(base + "/edits", data=b"{}", method="POST",
        headers={"Authorization": f"Bearer {tok}", "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=60) as resp:
        edit = json.loads(resp.read())["id"]
    s, d = call(f"{base}/edits/{edit}/tracks", {"Authorization": f"Bearer {tok}"})
    print("PLAY tracks", s)
    for t in d.get("tracks", []):
        print("  track", t.get("track"),
              [(r.get("name"), r.get("versionCodes"), r.get("status"))
               for r in t.get("releases", [])])
    req = urllib.request.Request(f"{base}/edits/{edit}", method="DELETE",
        headers={"Authorization": f"Bearer {tok}"})
    urllib.request.urlopen(req, timeout=60)
    for pid in ["pro_lifetime", "pro_lifetime_discount"]:
        s, d = call(f"{base}/oneTimeProducts/{pid}",
                    {"Authorization": f"Bearer {tok}"})
        opts = d.get("purchaseOptions", [])
        print("PLAY product", pid, s,
              [(o.get("purchaseOptionId"), o.get("state"),
                len(o.get("regionalPricingAndAvailabilityConfigs", [])))
               for o in opts])
except Exception as e:
    print("PLAY diagnose failed:", type(e).__name__, str(e)[:300])
print("DIAGNOSE DONE")
