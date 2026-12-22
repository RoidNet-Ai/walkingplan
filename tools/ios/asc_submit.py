#!/usr/bin/env python3
"""Attach latest VALID build to version 1.0 (automatic release after approval), one review submission
with version + both IAPs, submit, read back. Owner order 2026-12-15."""
import json, os, sys, time, jwt, requests

KEY_ID = os.environ.get("ASC_KEY_ID", "XNCL6YSP92")
ISSUER = os.environ.get("ASC_ISSUER_ID", "b2ce6a35-e81a-49bf-8d70-71266b8ae739")
BUNDLE = "com.roidnet.walkingplan"
BASE = "https://api.appstoreconnect.apple.com"

def token():
    return jwt.encode({"iss": ISSUER, "iat": int(time.time()),
                       "exp": int(time.time()) + 900, "aud": "appstoreconnect-v1"},
                      os.environ["ASC_KEY_P8"], algorithm="ES256",
                      headers={"kid": KEY_ID, "typ": "JWT"})

def call(method, path, body=None, **params):
    r = requests.request(method, BASE + path, params=params or None,
                         json=body, timeout=120,
                         headers={"Authorization": f"Bearer {token()}",
                                  "Content-Type": "application/json"})
    try: d = r.json()
    except Exception: d = {"raw": r.text[:500]}
    return r.status_code, d

def getall(path, **params):
    out, url, p = [], path, dict(params, limit=200)
    while url:
        s, d = call("GET", url, **p)
        if s >= 400:
            print("GET", url, s, json.dumps(d)[:400]); break
        out += d.get("data", [])
        nxt = (d.get("links") or {}).get("next")
        url, p = (nxt.replace(BASE, "") if nxt else None), {}
    return out

apps = getall("/v1/apps", **{"filter[bundleId]": BUNDLE})
aid = apps[0]["id"]; print("app", aid)
vers = getall(f"/v1/apps/{aid}/appStoreVersions",
              **{"filter[platform]": "IOS"})
ver = [v for v in vers if v["attributes"]["versionString"] == "1.0"][0]
vid = ver["id"]
print("version", vid, ver["attributes"].get("appStoreState"),
      ver["attributes"].get("releaseType"))
if ver["attributes"].get("appStoreState") == "WAITING_FOR_REVIEW":
    print("ALREADY WAITING_FOR_REVIEW; not submitting again")
    sys.exit(0)
if ver["attributes"].get("appStoreState") != "PREPARE_FOR_SUBMISSION":
    sys.exit("version state is %s, want PREPARE_FOR_SUBMISSION"
             % ver["attributes"].get("appStoreState"))

# Wait for build 12 VALID.
build = None
for i in range(40):
    builds = getall(f"/v1/apps/{aid}/builds")
    print("builds seen", len(builds), flush=True)
    for b in builds:
        a = b["attributes"]
        print("build", a.get("version"), a.get("processingState"),
              a.get("uploadedDate"))
        if str(a.get("version")) == "12" and a.get("processingState") == "VALID":
            build = b; break
    if build: break
    print("waiting build processing...", flush=True); time.sleep(30)
if not build:
    sys.exit("build 12 not VALID in time")
bid = build["id"]; print("build VALID", bid)

s, d = call("PATCH", f"/v1/appStoreVersions/{vid}/relationships/build",
            {"data": {"type": "builds", "id": bid}})
print("attach build", s, json.dumps(d)[:300])
s, d = call("PATCH", f"/v1/appStoreVersions/{vid}",
            {"data": {"type": "appStoreVersions", "id": vid,
                      "attributes": {"releaseType": "AFTER_APPROVAL",
                                     "copyright": "2026 RoidNet"}}})
print("RELEASE_TYPE", s, json.dumps(d)[:300])

s, d = call("PATCH", f"/v1/apps/{aid}",
            {"data": {"type": "apps", "id": aid, "attributes": {
                "contentRightsDeclaration": "DOES_NOT_USE_THIRD_PARTY_CONTENT"}}})
print("contentRights", s, json.dumps(d)[:400], flush=True)

# Review notes.
notes = open("docs/store/app-review-notes.txt").read().strip()
s, d = call("GET", f"/v1/appStoreVersions/{vid}/appStoreReviewDetail")
rd = (d.get("data") or {})
if rd.get("id"):
    s2, d2 = call("PATCH", f"/v1/appStoreReviewDetails/{rd['id']}",
                  {"data": {"type": "appStoreReviewDetails", "id": rd["id"],
                            "attributes": {"notes": notes}}})
    print("review notes", s2, len(notes))

# Availability read-back.
s, d = call("GET", f"/v2/appAvailabilities/{aid}")
print("availability", s)
tas = getall(f"/v2/appAvailabilities/{aid}/territoryAvailabilities")
avail = sum(1 for t in tas if t["attributes"].get("available"))
print("territories", len(tas), "available", avail)
if avail != 175:
    sys.exit("availability is %s/175, refusing to submit" % avail)

iaps = {i["attributes"]["productId"]: i for i in
        getall(f"/v1/apps/{aid}/inAppPurchasesV2")}
for pid in ("com.roidnet.walkingplan.pro_lifetime",
            "com.roidnet.walkingplan.pro_lifetime_discount"):
    i = iaps.get(pid)
    print("iap", pid, i and i["id"], i and i["attributes"].get("state"))

# One review submission.
subs = getall(f"/v1/apps/{aid}/reviewSubmissions",
              **{"filter[platform]": "IOS"})
sub = None
for x in subs:
    print("existing submission", x["id"], x["attributes"].get("state"))
    if x["attributes"].get("state") == "WAITING_FOR_REVIEW":
        print("ALREADY WAITING_FOR_REVIEW submission", x["id"])
        sys.exit(0)
    if x["attributes"].get("state") == "READY_FOR_REVIEW":
        sub = x
if not sub:
    s, d = call("POST", "/v1/reviewSubmissions",
                {"data": {"type": "reviewSubmissions",
                          "attributes": {"platform": "IOS"},
                          "relationships": {"app": {"data": {
                              "type": "apps", "id": aid}}}}})
    print("create submission", s, json.dumps(d)[:400]); d["data"]["id"]
    sub = d["data"]
sid = sub["id"]
# Products first, version last, in one combined submission.
items = []
for p in ("com.roidnet.walkingplan.pro_lifetime",
          "com.roidnet.walkingplan.pro_lifetime_discount"):
    if p in iaps:
        vs = getall(f"/v2/inAppPurchases/{iaps[p]['id']}/versions")
        print("iap versions", p, [(v["id"], v["attributes"].get("state")) for v in vs])
        if vs:
            items.append(("inAppPurchaseVersion", vs[0]["id"]))
items.append(("appStoreVersion", vid))
for rel, rid in items:
    body = {"data": {"type": "reviewSubmissionItems",
                     "relationships": {
                         "reviewSubmission": {"data": {
                             "type": "reviewSubmissions", "id": sid}},
                         rel: {"data": {"type": {
                             "appStoreVersion": "appStoreVersions",
                             "inAppPurchaseVersion": "inAppPurchaseVersions"}[rel],
                             "id": rid}}}}}
    s, d = call("POST", "/v1/reviewSubmissionItems", body)
    print("add item", rel, rid, s, json.dumps(d), flush=True)
    already = "already added to this reviewSubmission" in json.dumps(d)
    if s >= 400 and not already:
        sys.exit("add item %s failed %s; not submitting partial set" % (rel, s))
s, d = call("PATCH", f"/v1/reviewSubmissions/{sid}",
            {"data": {"type": "reviewSubmissions", "id": sid,
                      "attributes": {"submitted": True}}})
print("SUBMIT", s, json.dumps(d)[:600])
if s >= 400:
    sys.exit("submit failed %s" % s)

# Read-back.
time.sleep(10)
s, d = call("GET", f"/v1/reviewSubmissions/{sid}")
print("READBACK submission", s, (d.get("data") or {}).get("attributes"))
its = getall(f"/v1/reviewSubmissions/{sid}/items")
for it in its:
    print("READBACK item", it["id"], it["attributes"])
s, d = call("GET", f"/v1/appStoreVersions/{vid}")
print("READBACK version", (d.get("data") or {}).get("attributes"))
s, d = call("GET", f"/v1/appStoreVersions/{vid}/build")
print("READBACK build", (d.get("data") or {}).get("attributes"))
print("ASC SUBMIT DONE")
