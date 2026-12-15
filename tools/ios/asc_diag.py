import os,time,json,jwt,requests
KEY_ID="XNCL6YSP92"; ISSUER="b2ce6a35-e81a-49bf-8d70-71266b8ae739"
tok=jwt.encode({"iss":ISSUER,"iat":int(time.time()),"exp":int(time.time())+900,
 "aud":"appstoreconnect-v1"},os.environ["ASC_KEY_P8"],algorithm="ES256",
 headers={"kid":KEY_ID,"typ":"JWT"})
h={"Authorization":f"Bearer {tok}"}
B="https://api.appstoreconnect.apple.com"
vid="de403bfc-84fe-4711-a381-506028b482c4"
for path in [f"/v1/appStoreVersions/{vid}?include=build,ageRatingDeclaration,appStoreReviewDetail",
 f"/v1/appStoreVersions/{vid}/appStoreReviewDetail",
 f"/v1/apps/6847137598/appInfos",
 "/v2/inAppPurchases/6847144133/versions",
 "/v1/inAppPurchases/6847144133/versions",
 "/v2/inAppPurchases/6847746236/versions",
 f"/v1/appStoreVersions/{vid}/appStoreVersionLocalizations"]:
 r=requests.get(B+path,headers=h,timeout=60)
 print(path,r.status_code,r.text[:2500]); print("---")
