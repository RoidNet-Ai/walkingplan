#!/usr/bin/env bash
# Fresh-install RELEASE proof on the booted emulator, exact APK that ships:
# launcher icon, cold launch, onboarding, levels, disclaimer, first paywall
# -> close -> discount offer -> close -> home, banner above the bottom bar,
# rewarded entry + rewarded ad, plan native ad (labelled), locked sheet,
# settings, Arabic UI with Latin digits, free walk finished early ->
# interstitial, background -> return -> app-open. Screenshots + logcat are
# the evidence; ADPROOF lines state each format from the log, never assumed.
# Usage: release_emulator.sh <apk> <outdir>
set -uo pipefail
APK="$1"; OUT="${2:-release-out}"
PKG=com.roidnet.walkingplan
mkdir -p "$OUT"
adb shell settings put global anr_show_background 0 || true
adb shell am force-stop com.google.android.apps.nexuslauncher || true
adb uninstall "$PKG" >/dev/null 2>&1 || true
echo "== install $APK =="
adb install -r "$APK" 2>&1 | tee "$OUT/install.txt"
adb shell dumpsys package "$PKG" | grep -E 'versionCode|versionName' | head -4 || true
sha256sum "$APK" | tee "$OUT/apk-sha256.txt" || true
read W H <<EOF2
$(adb shell wm size | sed 's/.*: //' | tr 'x' ' ')
EOF2
echo "screen ${W}x${H}"
shot() { local f="$OUT/$1.png"; for i in 1 2; do adb exec-out screencap -p > "$f" 2>/dev/null; [ -s "$f" ] && break; sleep 2; done; [ -s "$f" ] || { echo "::error::screencap wrote nothing for $1 after two attempts; this lane's evidence would be missing that frame"; exit 1; }; echo "captured $1"; }
dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true; adb pull /sdcard/ui.xml "$OUT/ui-$1.xml" >/dev/null 2>&1 || true; }
tap_text() {
  local needle="$1"
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
  adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null 2>&1 || true
  python3 - "$needle" > /tmp/tap.txt <<'PYEOF'
import re,sys
needle=sys.argv[1]
try: xml=open('/tmp/ui.xml',encoding='utf-8',errors='ignore').read()
except OSError: sys.exit(0)
for m in re.finditer(r'<node[^>]*>',xml):
    tag=m.group(0)
    labels=re.findall(r'(?:text|content-desc)="([^"]*)"',tag)
    b=re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',tag)
    if b and any(needle.lower() in l.lower() for l in labels if l):
        print((int(b.group(1))+int(b.group(3)))//2,(int(b.group(2))+int(b.group(4)))//2); break
PYEOF
  local x y; read -r x y < /tmp/tap.txt || true
  if [ -z "${x:-}" ]; then echo "tap not found: $needle"; return 1; fi
  echo "tap $needle at $x $y"; adb shell input tap "$x" "$y"; sleep 4
}
wait_log() { # pattern seconds label
  local pat="$1" secs="$2" label="$3" i=0
  while [ "$i" -lt "$secs" ]; do
    if adb logcat -d 2>/dev/null | grep -q "$pat"; then echo "ADPROOF $label OK"; return 0; fi
    sleep 3; i=$((i+3))
  done
  echo "ADPROOF $label MISSING (no '$pat' in ${secs}s)"; return 1
}
close_ad() { # try X corners then back, a few rounds
  for i in 1 2 3 4 5 6; do
    adb shell input tap $((W*94/100)) $((H*4/100)); sleep 2
    adb shell input tap $((W*6/100)) $((H*4/100)); sleep 2
    if adb shell dumpsys window | grep -q "mCurrentFocus.*$PKG"; then
      # back in app UI if a tab label is dumpable
      adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
      adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null 2>&1 || true
      if grep -qE 'Start the walk|Today|Plan|Settings|مشية اليوم' /tmp/ui.xml; then echo "ad closed"; return 0; fi
    fi
    adb shell input keyevent KEYCODE_BACK; sleep 2
  done
  echo "close_ad: could not confirm return to app"; return 1
}

# --- Launcher icon proof ---
adb shell input keyevent KEYCODE_HOME; sleep 3
adb shell input swipe $((W/2)) $((H*95/100)) $((W/2)) $((H*40/100)) 300; sleep 3
adb shell input swipe $((W/2)) $((H*85/100)) $((W/2)) $((H*30/100)) 300; sleep 3
shot 00_launcher_drawer; dump 00
# Scroll the drawer toward W and capture again; the icon must be visible.
for i in 1 2 3 4 5 6; do adb shell input swipe $((W/2)) $((H*80/100)) $((W/2)) $((H*25/100)) 250; sleep 1; done
shot 00b_launcher_drawer_w; dump 00b
adb shell input keyevent KEYCODE_HOME; sleep 2
grep -o 'Walking Plan' "$OUT/ui-00.xml" | head -2 || echo "icon label not in drawer dump (see screenshot)"

adb logcat -c || true
echo "== cold launch =="
adb shell am start -S -W -n "$PKG/.MainActivity" 2>&1 | tee "$OUT/launch.txt" || true
sleep 12
tap_text "Wait" || true
tap_text "Consent" || tap_text "Do not consent" || true
shot 01_onboarding; dump 01
tap_text "Choose my level" || true
shot 02_levels; dump 02
tap_text "Starting from zero" || true
shot 03_disclaimer; dump 03
tap_text "I understand" || true
sleep 6
shot 04_paywall_once; dump 04
# Close first paywall -> discount offer immediately.
tap_text "Not now" || tap_text "Close" || true
sleep 5
shot 05_discount_offer; dump 05
tap_text "Continue with the free walks" || tap_text "Close" || true
sleep 4
shot 06_home_free; dump 06

# --- Banner above the bottom bar ---
wait_log "AdsInit: banner loaded" 150 "banner" || true
sleep 3
shot 07_home_banner_above_nav; dump 07

# --- Rewarded entry before free exhaustion, then the ad itself ---
adb shell input swipe $((W/2)) $((H*75/100)) $((W/2)) $((H*30/100)) 400; sleep 2
shot 08_rewarded_entry; dump 08
tap_text "Watch an ad, open 1 more day" || true
wait_log "AdsInit: rewarded loaded" 90 "rewarded-loaded" || true
sleep 4
shot 09_rewarded_ad; dump 09
sleep 20
shot 10_rewarded_ad_late
close_ad || true
sleep 3
shot 11_after_rewarded; dump 11
wait_log "AdsInit: rewarded earned" 10 "rewarded-earned" || true

# --- Plan: native ad labelled, locked sheet ---
tap_text "Plan" || true; sleep 3
adb shell input swipe $((W/2)) $((H*70/100)) $((W/2)) $((H*40/100)) 400; sleep 2
wait_log "AdsInit: native loaded" 120 "native" || true
sleep 3
shot 12_plan_native; dump 12
adb shell input swipe $((W/2)) $((H*75/100)) $((W/2)) $((H*30/100)) 400; sleep 2
adb shell input swipe $((W/2)) $((H*75/100)) $((W/2)) $((H*30/100)) 400; sleep 2
shot 13_plan_locked; dump 13
tap_text "Locked" || true; sleep 2
shot 14_locked_offer; dump 14
adb shell input keyevent KEYCODE_BACK; sleep 2

# --- Settings + Arabic UI (Latin digits) ---
tap_text "Settings" || true; sleep 2
shot 15_settings; dump 15
tap_text "Device language" || true; sleep 2
tap_text "العربية" || true; sleep 4
tap_text "اليوم" || true; sleep 3
shot 16_home_arabic; dump 16
tap_text "الخطة" || true; sleep 3
shot 17_plan_arabic; dump 17
tap_text "الإعدادات" || true; sleep 2
tap_text "العربية" || true; sleep 2
tap_text "English" || true; sleep 4
tap_text "Today" || true; sleep 3
shot 18_home_english_again; dump 18

# --- Free walk finished -> interstitial at the natural break ---
adb shell input swipe $((W/2)) $((H*30/100)) $((W/2)) $((H*80/100)) 400; sleep 2
tap_text "Start the walk" || true; sleep 4
shot 19_walk; dump 19
sleep 6
tap_text "Stop early" || true; sleep 2
tap_text "Finish the walk" || true; sleep 3
wait_log "AdsInit: interstitial showing" 60 "interstitial" || true
sleep 3
shot 20_interstitial; dump 20
close_ad || true
sleep 3
shot 21_home_after_interstitial; dump 21

# --- App-open on return from background (30s fullscreen cooldown first) ---
echo "waiting out the 30s app-open cooldown after the interstitial"
sleep 35
adb shell input keyevent KEYCODE_HOME; sleep 8
adb shell am start -W -n "$PKG/.MainActivity" || true
wait_log "AdsInit: appOpen showing" 60 "appOpen" || true
sleep 3
shot 22_app_open; dump 22
close_ad || true
sleep 3
shot 23_home_final; dump 23

PID=$(adb shell pidof "$PKG" 2>/dev/null | tr -d '\r' || true)
echo "PID after walk: ${PID:-DEAD}"
adb logcat -d > "$OUT/logcat.txt" 2>&1 || true
echo "== fatal / ads / billing lines =="
grep -nE 'FATAL EXCEPTION|Process: com.roidnet.walkingplan' "$OUT/logcat.txt" | head -20 || true
grep -iE 'AdsInit' "$OUT/logcat.txt" | tail -40 || true
ls -la "$OUT"
fail=0
grep -q "Choose my level" "$OUT/ui-01.xml" || { echo "MISSING onboarding"; fail=1; }
grep -q "free" "$OUT/ui-02.xml" || { echo "MISSING level counts"; fail=1; }
grep -q "Unlock every walk" "$OUT/ui-04.xml" || { echo "MISSING paywall"; fail=1; }
grep -qiE "smaller price|Unlock everything" "$OUT/ui-05.xml" || { echo "MISSING discount offer"; fail=1; }
grep -q "Start the walk" "$OUT/ui-06.xml" || grep -q "Start the walk" "$OUT/ui-18.xml" || { echo "MISSING home free walk"; fail=1; }
grep -q "Watch an ad" "$OUT/ui-08.xml" || { echo "MISSING rewarded entry"; fail=1; }
grep -q "Locked" "$OUT/ui-13.xml" || grep -q "Locked" "$OUT/ui-12.xml" || { echo "MISSING plan locked rows"; fail=1; }
grep -q "Settings" "$OUT/ui-15.xml" || { echo "MISSING settings"; fail=1; }
grep -qE "ابدأ المشي|أول خطوة" "$OUT/ui-16.xml" || { echo "MISSING arabic home"; fail=1; }
for pat in "banner loaded" "native loaded" "rewarded loaded" "interstitial showing" "appOpen showing"; do
  grep -q "AdsInit: $pat" "$OUT/logcat.txt" || { echo "ADPROOF MISSING $pat"; fail=1; }
done
if [ "$fail" != "0" ]; then echo "RESULT INCOMPLETE"; exit 4; fi
if [ -z "$PID" ]; then echo "RESULT CRASH process-dead"; exit 2; fi
if grep -q 'FATAL EXCEPTION' "$OUT/logcat.txt"; then echo "RESULT CRASH fatal-exception"; exit 3; fi
echo "RESULT ALIVE pid=$PID"
