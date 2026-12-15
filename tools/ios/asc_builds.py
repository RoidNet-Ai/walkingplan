import os,sys
sys.path.insert(0,'tools/ios')
os.environ.setdefault('ASC_KEY_P8','')
# reuse token/call from asc_submit without running main: copy minimal
import time,json,jwt,requests
KEY_ID="XNCL6YSP92"; ISSUER="b2ce6a35-e81a-49bf-8d70-71266b8ae739"
tok=jwt.encode({"iss":ISSUER,"iat":int(time.time()),"exp":int(time.time())+900,
 "aud":"appstoreconnect-v1"},os.environ["ASC_KEY_P8"],algorithm="ES256",
 headers={"kid":KEY_ID,"typ":"JWT"})
h={"Authorization":f"Bearer {tok}"}
for path in ["/v1/apps/6847137598/builds?limit=10",
             "/v1/builds?filter[app]=6847137598&limit=10&sort=-uploadedDate",
             "/v1/apps/6847137598/buildUploads?limit=10"]:
 r=requests.get("https://api.appstoreconnect.apple.com"+path,headers=h,timeout=60)
 print(path,r.status_code,r.text[:1500])
