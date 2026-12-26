#!/usr/bin/env bash
# Runs on the CI runner inside an Android emulator: installs the debug build,
# walks the app, and captures real screenshots from the device.
set -uo pipefail

pkg=com.roidnet.walkingplan
# OUT is set by the workflow, one directory per pass. It used to be hardcoded, so the two passes
# wrote the same directory and the second silently replaced the first - which is how a set with
# every Arabic frame identical to its English twin got committed.
out="${OUT:-build/emulator-shots}"
mkdir -p "$out"

shot() { local f="$out/$1.png"; for i in 1 2; do adb exec-out screencap -p > "$f" 2>/dev/null; [ -s "$f" ] && break; sleep 2; done; [ -s "$f" ] || { echo "::error::screencap wrote nothing for $1 after two attempts; this lane's evidence would be missing that frame"; exit 1; }; echo "captured $1"; }
tap() { adb shell input tap "$1" "$2" || true; sleep "${3:-2}"; }

dump_ui() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
  adb pull /sdcard/ui.xml "$out/ui-$1.xml" >/dev/null 2>&1 || true
  cp /tmp/ui.xml "$out/ui-$1.xml" 2>/dev/null || true
}

find_node() {
  local pattern="$1"
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
  adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null 2>&1 || true
  python3 - "$pattern" <<'PY'
import re, sys, xml.etree.ElementTree as ET
try:
    root = ET.parse('/tmp/ui.xml').getroot()
except Exception:
    sys.exit(0)
pat = re.compile(sys.argv[1])
for node in root.iter('node'):
    text = (node.get('text') or '') + ' ' + (node.get('content-desc') or '')
    m = re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', node.get('bounds') or '')
    if not (text.strip() and pat.search(text) and m):
        continue
    x = (int(m.group(1)) + int(m.group(3))) // 2
    y = (int(m.group(2)) + int(m.group(4))) // 2
    print(x, y)
    break
PY
}

wait_node() {
  local pattern="$1" limit="${2:-150}" t=0 coords
  while [ "$t" -lt "$limit" ]; do
    coords=$(find_node "$pattern")
    if [ -n "$coords" ]; then echo "'$pattern' on screen after ${t}s"; return 0; fi
    sleep 3; t=$((t + 3))
  done
  echo "'$pattern' never appeared"; return 1
}

tap_text() {
  local pattern="$1" fx="$2" fy="$3" wait="${4:-3}" coords
  coords=$(find_node "$pattern")
  if [ -n "$coords" ]; then echo "tap '$pattern' at $coords"; adb shell input tap $coords || true
  else echo "no node for '$pattern', tapping $fx,$fy"; adb shell input tap "$fx" "$fy" || true; fi
  sleep "$wait"
}

tapw() {  # pattern fx% fy% [wait]  -- content-desc tap with retries, fraction fallback
  local pat="$1" fx="$2" fy="$3" wait="${4:-3}" i=0 coords W H
  while [ "$i" -lt 3 ]; do
    coords=$(find_node "$pat"); [ -n "$coords" ] && break
    sleep 3; i=$((i+1))
  done
  read W H <<EOF2
$(adb shell wm size | sed 's/.*: //' | tr 'x' ' ')
EOF2
  if [ -n "$coords" ]; then echo "tapw '$pat' at $coords"; adb shell input tap $coords || true
  else echo "tapw '$pat' missed; tapping $((W*fx/100)),$((H*fy/100))"; adb shell input tap $((W*fx/100)) $((H*fy/100)) || true; fi
  sleep "$wait"
}

echo "waiting for device"; adb wait-for-device
# The store set is captured in the listing's language: the app follows the
# device locale by default, so an Arabic set needs an Arabic device.
# The workflow passes LOCALE=en-US / ar-SA. This read CAPTURE_LOCALE and compared it to "ar",
# so both passes ran as English and no Arabic set was ever captured.
LOCALE="${CAPTURE_LOCALE:-${LOCALE:-en}}"
case "$LOCALE" in
  ar*) LOCALE=ar ;;
  *) LOCALE=en ;;
esac
if [ "$LOCALE" = "ar" ]; then
  adb root >/dev/null 2>&1 || true
  adb shell setprop persist.sys.locale ar-SA || true
  adb shell settings put system system_locales ar-SA || true
  adb reboot || true
  adb wait-for-device
  for i in $(seq 1 60); do [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ] && break; sleep 3; done
  echo "locale now: $(adb shell getprop persist.sys.locale)"
fi
if [ "$LOCALE" = "ar" ]; then
  L_WELCOME='اختر مستواي|مشية اليوم'
  L_CHOOSE='اختر مستواي'
  L_LEVELS='من أين تبدأ'
  L_LITTLE='أمشي'
  L_UNDERSTAND='فهمت'
  L_STARTWALK='ابدأ المشي'
  L_PLAN='الخطة'
  L_SETTINGS='الإعدادات'
  FX_SETTINGS=10
else
  L_WELCOME='Choose my level|Where are you starting|Today.s walk'
  L_CHOOSE='Choose my level'
  L_LEVELS='Where are you starting'
  L_LITTLE='I walk a little'
  L_UNDERSTAND='I understand'
  L_STARTWALK='Start the walk'
  L_PLAN='^Plan$'
  L_SETTINGS='Settings'
  FX_SETTINGS=90
fi
# Play takes 9:16 phone frames and the runner boots a 20:9 profile (1080x2400), so the geometry is
# forced here and the run fails if it does not take. Eight frames at 2.22:1 are not uploadable
# whatever they show, and a set that cannot be uploaded is not a set.
adb shell wm size 1080x1920 >/dev/null 2>&1 || true
adb shell wm density 480 >/dev/null 2>&1 || true
# wm size prints two lines once an override is set - 'Physical size: ...' then 'Override size: ...' -
# so the effective size is the last one, not the whole block. The first version of this check
# compared the two-line string against 1080x1920 and failed a run where the override had worked.
GEOMETRY=$(adb shell wm size | tr -d '\r' | sed 's/.*: //' | tail -1)
case "$GEOMETRY" in
  1080x1920) echo "geometry: $GEOMETRY" ;;
  *) echo "::error::the device reports ${GEOMETRY:-nothing}, not 1080x1920. Play will not take a phone screenshot at that ratio, so this run cannot produce an uploadable set."; exit 1 ;;
esac
for s in window_animation_scale transition_animation_scale animator_duration_scale; do
  adb shell settings put global "$s" 0 || true
done
adb shell wm size || true
adb shell am force-stop com.google.android.apps.nexuslauncher || true
adb shell settings put global anr_show_background 0 || true

echo "installing"
adb install -r build/app/outputs/flutter-apk/app-debug.apk

echo "launching"
adb shell monkey -p "$pkg" -c android.intent.category.LAUNCHER 1 || true
sleep 12

# 1. First run: welcome, then where you are starting.
wait_node "$L_WELCOME" 240
shot 01-welcome; dump_ui 01
tapw "$L_CHOOSE" 50 92 8
shot 02-levels; dump_ui 02
tapw "$L_LITTLE" 50 30 8
shot 03-safety; dump_ui 03

# 2. The safety check, then home.
tapw "$L_UNDERSTAND" 50 78 8
shot 04-home; dump_ui 04

# 3. The walk itself: the screen the app exists for, with the clock running.
tapw "$L_STARTWALK" 50 92 10
shot 05-walk; dump_ui 05
sleep 8
shot 06-walk-running; dump_ui 06

# 4. Plan and settings.
adb shell input keyevent 4 || true; sleep 4
tapw "$L_PLAN" 50 96 6
shot 07-plan; dump_ui 07
tapw "$L_SETTINGS" $FX_SETTINGS 96 6
shot 08-settings; dump_ui 08
adb shell input keyevent 4 || true; sleep 3

ls -la "$out"
