#!/usr/bin/env bash
# Fresh-install RELEASE proof on the booted emulator: cold launch,
# onboarding, level picker (free/locked counts), health note, the one
# post-onboarding paywall, home with a free walk open, the walk screen,
# the plan list with locked days + rewarded offer, and settings.
# No seeded prefs, no debug build. Fails if the process dies or logcat
# shows a fatal exception.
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
adb logcat -c || true
echo "== cold launch =="
adb shell am start -S -W -n "$PKG/.MainActivity" 2>&1 | tee "$OUT/launch.txt" || true
sleep 15
shot() { adb exec-out screencap -p > "$OUT/$1.png" || true; echo "captured $1"; }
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
# UMP consent or a Pixel Launcher ANR dialog may cover the first screen.
tap_text "Wait" || true
tap_text "Consent" || tap_text "Do not consent" || true
tap_text "Wait" || true
shot 01_onboarding; dump 01
tap_text "Choose my level" || true
shot 02_levels; dump 02
grep -oE '[0-9]+ free[^"]*' "$OUT/ui-02.xml" | head -5 || true
tap_text "Starting from zero" || true
shot 03_disclaimer; dump 03
tap_text "I understand" || true
sleep 6
shot 04_paywall_once; dump 04
tap_text "Not now" || tap_text "Close" || true
sleep 3
shot 05_home_free; dump 05
grep -oE '[0-9]+ free[^"]*' "$OUT/ui-05.xml" | head -3 || true
tap_text "Start the walk" || true
sleep 3
shot 06_walk; dump 06
# Leave the walk through its close button (top start), then confirm.
read W H <<EOF2
$(adb shell wm size | sed 's/.*: //' | tr 'x' ' ')
EOF2
tap_text "Close" || adb shell input tap $((W*7/100)) $((H*5/100))
sleep 3
# The stop dialog confirms with "Finish the walk"; if the close tap
# missed, "Stop early" on the walk screen opens the same dialog.
if ! tap_text "Finish the walk"; then
  tap_text "Stop early" || true; sleep 2
  tap_text "Finish the walk" || true
fi
sleep 3
# Tap tab LABELS: the banner sits below the nav bar, so a %-of-height
# tap at the bottom hits the ad and leaves the app.
tap_text "Plan" || true; sleep 2
shot 07_plan_locked; dump 07
grep -oE 'Locked|[0-9]+ free[^"]*' "$OUT/ui-07.xml" | head -5 || true
adb shell input swipe $((W/2)) $((H*80/100)) $((W/2)) $((H*30/100)) 400; sleep 2
adb shell input swipe $((W/2)) $((H*80/100)) $((W/2)) $((H*30/100)) 400; sleep 2
shot 08_plan_scrolled; dump 08
tap_text "Locked" || true
sleep 2
shot 09_locked_offer; dump 09
grep -oE 'Watch an ad[^"]*' "$OUT/ui-09.xml" | head -3 || true
adb shell input keyevent KEYCODE_BACK || true; sleep 2
tap_text "Settings" || true; sleep 2
shot 10_settings; dump 10
PID=$(adb shell pidof "$PKG" 2>/dev/null | tr -d '\r' || true)
echo "PID after walk: ${PID:-DEAD}"
adb logcat -d > "$OUT/logcat.txt" 2>&1 || true
echo "== fatal / ads / billing lines =="
grep -nE 'FATAL EXCEPTION|Process: com.roidnet.walkingplan' "$OUT/logcat.txt" | head -20 || true
grep -iE 'AdsInit|RevenueCat|Purchases' "$OUT/logcat.txt" | tail -30 || true
ls -la "$OUT"
# The walk must actually have reached the key screens, not just survived.
fail=0
grep -q "Choose my level" "$OUT/ui-01.xml" || { echo "MISSING onboarding"; fail=1; }
grep -q "free" "$OUT/ui-02.xml" || { echo "MISSING level counts"; fail=1; }
grep -q "Unlock every walk" "$OUT/ui-04.xml" || { echo "MISSING paywall"; fail=1; }
grep -q "Start the walk" "$OUT/ui-05.xml" || { echo "MISSING home free walk"; fail=1; }
grep -q "Locked" "$OUT/ui-08.xml" || grep -q "Locked" "$OUT/ui-07.xml" || { echo "MISSING plan locked rows"; fail=1; }
grep -q "Watch an ad" "$OUT/ui-09.xml" || { echo "MISSING rewarded offer"; fail=1; }
grep -q "Settings" "$OUT/ui-10.xml" || { echo "MISSING settings"; fail=1; }
if [ "$fail" != "0" ]; then echo "RESULT INCOMPLETE screens-missing"; exit 4; fi
if [ -z "$PID" ]; then echo "RESULT CRASH process-dead"; exit 2; fi
if grep -q 'FATAL EXCEPTION' "$OUT/logcat.txt"; then echo "RESULT CRASH fatal-exception"; exit 3; fi
echo "RESULT ALIVE pid=$PID"
