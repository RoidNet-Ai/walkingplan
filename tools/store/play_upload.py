#!/usr/bin/env python3
"""Upload AAB to Play production, release notes en+ar, commit
changesNotSentForReview=false, independent read-back. Owner order 2026-12-15."""
import json, os, sys, requests
from google.oauth2 import service_account
from google.auth.transport.requests import Request as GRequest

PKG = "com.roidnet.walkingplan"
B = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PKG}"
U = f"https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/{PKG}"
info = json.loads(os.environ["PLAY_SA_JSON"])
creds = service_account.Credentials.from_service_account_info(
    info, scopes=["https://www.googleapis.com/auth/androidpublisher"])
creds.refresh(GRequest())
s = requests.Session()
s.headers["Authorization"] = f"Bearer {creds.token}"

aab = sys.argv[1]
notes = {
 "en-US": "A fresh, lively design: today's walk on a sunny path, a clear day-by-day plan, and simple words everywhere. 25 of 66 walks are free.",
 "ar": "تصميم جديد وحيوي: مشية اليوم على طريق مشمس، وخطة واضحة يومًا بيوم، وكلمات بسيطة في كل مكان. 25 من 66 مشية مجانية.",
}
e = s.post(B + "/edits", json={}); print("EDIT", e.status_code); e.raise_for_status()
eid = e.json()["id"]
r = s.post(f"{U}/edits/{eid}/bundles?uploadType=media",
           data=open(aab, "rb").read(),
           headers={"Content-Type": "application/octet-stream"})
print("BUNDLE UPLOAD", r.status_code, r.text[:500])
r.raise_for_status()
vc = r.json()["versionCode"]; print("versionCode", vc)
track = {"track": "production", "releases": [{
    "name": "1.0.3 (12)", "versionCodes": [str(vc)], "status": "draft"  # draft app: only draft releases; commit sends for review,
    "releaseNotes": [{"language": k, "text": v} for k, v in notes.items()]}]}
r = s.put(f"{B}/edits/{eid}/tracks/production", json=track)
print("TRACK", r.status_code, r.text[:500]); r.raise_for_status()
r = s.post(f"{B}/edits/{eid}:validate"); print("VALIDATE", r.status_code, r.text[:800])
r = s.post(f"{B}/edits/{eid}:commit", params={"changesNotSentForReview": "false"})
print("COMMIT changesNotSentForReview=false", r.status_code, r.text[:1000])
r.raise_for_status()

# Independent read-back in a fresh edit.
e = s.post(B + "/edits", json={}); eid2 = e.json()["id"]
r = s.get(f"{B}/edits/{eid2}/tracks/production")
print("READBACK production", r.status_code, json.dumps(r.json())[:1200])
for code in ("en-US", "ar"):
    r = s.get(f"{B}/edits/{eid2}/listings/{code}")
    d = r.json(); print("READBACK listing", code, d.get("title"),
                        len(d.get("fullDescription") or ""))
    for itype in ("icon", "featureGraphic", "phoneScreenshots"):
        r = s.get(f"{B}/edits/{eid2}/listings/{code}/{itype}")
        print("READBACK images", code, itype, r.status_code,
              len(r.json().get("images", [])),
              [i.get("sha256", "")[:12] for i in r.json().get("images", [])])
s.delete(f"{B}/edits/{eid2}")
for pid in ("pro_lifetime", "pro_lifetime_discount"):
    r = s.get(f"{B}/oneTimeProducts/{pid}")
    print("READBACK product", pid, r.status_code,
          [(o.get("state"), len(o.get("regionalPricingAndAvailabilityConfigs", [])))
           for o in r.json().get("purchaseOptions", [])])
print("PLAY UPLOAD DONE")
