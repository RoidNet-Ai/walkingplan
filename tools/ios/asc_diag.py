import os,time,json,jwt,requests
KEY_ID="XNCL6YSP92"; ISSUER="b2ce6a35-e81a-49bf-8d70-71266b8ae739"
tok=jwt.encode({"iss":ISSUER,"iat":int(time.time()),"exp":int(time.time())+900,
 "aud":"appstoreconnect-v1"},os.environ["ASC_KEY_P8"],algorithm="ES256",
 headers={"kid":KEY_ID,"typ":"JWT"})
h={"Authorization":f"Bearer {tok}","Content-Type":"application/json"}
B="https://api.appstoreconnect.apple.com"
aid="6847137598"; info="603a33a5-3130-443f-9c70-ae12551a614f"
def call(m,path,body=None):
 r=requests.request(m,B+path,headers=h,json=body,timeout=60)
 print(m,path,r.status_code,r.text[:1200]); print("---"); return r
call("GET",f"/v1/appInfos/{info}")
# free app pricing
r=call("GET",f"/v1/apps/{aid}/appPricePoints?filter[territory]=USA&limit=5")
try:
 pts=r.json()["data"]
 free=[p for p in pts if float(p["attributes"]["customerPrice"])==0]
 print("free point",free[:1])
 if free:
  call("POST","/v1/appPriceSchedules",{"data":{"type":"appPriceSchedules",
   "relationships":{"app":{"data":{"type":"apps","id":aid}},
    "baseTerritory":{"data":{"type":"territories","id":"USA"}},
    "manualPrices":{"data":[{"type":"appPrices","id":"${price1}"}]}}},
   "included":[{"type":"appPrices","id":"${price1}","attributes":{"startDate":None},
    "relationships":{"appPricePoint":{"data":{"type":"appPricePoints","id":free[0]["id"]}}}}]})
except Exception as e: print("pricing err",e)
# medical device declaration attempts
for attrs in [{"regulatedMedicalDevice":False},
              {"isRegulatedMedicalDevice":False},
              {"medicalDeviceDeclaration":False}]:
 call("PATCH",f"/v1/appInfos/{info}",{"data":{"type":"appInfos","id":info,"attributes":attrs}})
