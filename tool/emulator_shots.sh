#!/usr/bin/env bash
# Runs on the CI runner inside an Android emulator: installs the debug build,
# walks the app, and captures real screenshots from the device.
set -uo pipefail

pkg=com.roidnet.walkingplan
# Which language the device runs in, and where the frames land. The walk below
# matches nodes in both languages, so the only difference between the two runs
# is this and the output directory.
LOCALE=${LOCALE:-ar-SA}
LANG_CODE=${LOCALE%%-*}
out=${OUT:-build/emulator-shots}
mkdir -p "$out"

# Pixel Launcher throws an "isn't responding" dialog over the app when the
# runner is starved, and the frame underneath it is fine. The dialog is the
# launcher's, not the app's, so it is sent away before the capture and never
# reaches an artifact. The focus check stays: if the dialog survives the
# dismissal, the frame is not taken and the step says so.
dismiss_system_dialog() {
  local focus
  focus=$(adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus || true)
  case "$focus" in
    *"isn't responding"*|*"Not Responding"*|*"Application Error"*|*"System UI"*)
      echo "a system dialog is in front ($focus), sending it away"
      adb shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS >/dev/null 2>&1 || true
      adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true
      sleep 2
      focus=$(adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus || true)
      case "$focus" in
        *"isn't responding"*|*"Not Responding"*|*"Application Error"*)
          echo "the dialog is still in front ($focus), not capturing over it"
          return 1 ;;
      esac ;;
  esac
  return 0
}

shot() {
  dismiss_system_dialog || return 0
  # A frame that shows the launcher means the app left the foreground, and the
  # picture cannot say why. Name the moment here and keep logcat with the
  # frames, so the next such run explains itself.
  local focus
  focus=$(adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus || true)
  case "$focus" in
    *"$pkg"*) ;;
    *)
      echo "WARNING: the app is not in front before $1 ($focus)"
      # The whole buffer is dumped at the end of the run, and by then it has
      # rolled over: the first time this fired, the reason was already gone.
      # Keep the buffer as it stands at the moment the app is missing.
      # Filtered here rather than later: the uiautomator dumps this walk makes
      # every three seconds fill the buffer, and an unfiltered 2000-line tail
      # came back with no mention of the app at all. The process id goes with it,
      # so an empty id says the app is gone rather than unfocused.
      adb logcat -d -v time 2>/dev/null \
        | grep -iE "roidnet|flutter|AndroidRuntime|ActivityManager|FATAL" \
        | tail -400 > "$out/not-in-front-$1.txt" || true
      echo "process: $(adb shell pidof "$pkg" 2>/dev/null || echo none)" >> "$out/not-in-front-$1.txt"
      ;;
  esac
  adb exec-out screencap -p > "$out/$1.png" || true
  echo "captured $1"
}
tap() { adb shell input tap "$1" "$2" || true; sleep "${3:-2}"; }

# The tab bar's three destinations, found rather than assumed. The labels are
# not in the dump and the bar moves when an ad banner loads, so a fixed point
# near the bottom lands on the creative (that tap opened Chrome once) or on the
# start button above it (that tap started nothing). What identifies a
# destination is its shape: a clickable node in the bottom quarter of the glass
# that is narrower than the screen. The banner and the start button are both
# wide, so both are skipped.
tab_tap() {
  local index="$1" wait="${2:-4}" coords slot
  # The destinations follow the reading direction, so the leftmost node is the
  # first destination in English and the last one in Arabic. Without this the
  # Arabic pass tapped Today where it meant Settings, the walk never started, and
  # the fallback tap landed on the ad.
  if [ "$LANG_CODE" = "ar" ]; then slot=$((2 - index)); else slot=$index; fi
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
  adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null 2>&1 || true
  coords=$(python3 - "$H" "$W" "$slot" <<'PY2'
import re, sys, xml.etree.ElementTree as ET
H, W, idx = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3])
try:
    root = ET.parse('/tmp/ui.xml').getroot()
except Exception:
    sys.exit(0)
groups = {}
for n in root.iter('node'):
    if n.get('clickable') != 'true':
        continue
    m = re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', n.get('bounds') or '')
    if not m:
        continue
    x1, y1, x2, y2 = map(int, m.groups())
    cx, cy, w = (x1 + x2) // 2, (y1 + y2) // 2, x2 - x1
    if cy < H * 0.75 or w > W * 0.6:
        continue
    groups.setdefault(cy // 40, []).append((cx, cy))
best = max(groups.values(), key=len) if groups else []
if len(best) >= 3:
    best.sort()
    print(best[idx][0], best[idx][1])
PY2
)
  if [ -n "$coords" ]; then
    echo "tab $index at $coords"
    adb shell input tap $coords || true
  else
    echo "no tab nodes found, tapping the fallback for $index"
    case "$slot" in
      0) adb shell input tap "$today_x" "$tab_y" || true ;;
      1) adb shell input tap "$mid_x" "$tab_y" || true ;;
      2) adb shell input tap "$settings_x" "$tab_y" || true ;;
    esac
  fi
  sleep "$wait"
}

tap() { adb shell input tap "$1" "$2" || true; sleep "${3:-2}"; }

# Where the tab bar starts, measured rather than assumed. An ad banner is the
# last thing on the screen and it moves the tab bar up by its own height, so a
# fixed point near the bottom lands on the ad: the run that found this tapped a
# test creative and opened Chrome. The widest clickable node in the bottom third
# is the banner; its top edge is where the tab bar ends.
tab_bar_bottom() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
  adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null 2>&1 || true
  python3 - <<'PY2'
import re, sys, xml.etree.ElementTree as ET
try:
    root = ET.parse('/tmp/ui.xml').getroot()
except Exception:
    sys.exit(0)
best = None
for n in root.iter('node'):
    if n.get('clickable') != 'true':
        continue
    m = re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', n.get('bounds') or '')
    if not m:
        continue
    x1, y1, x2, y2 = map(int, m.groups())
    w, h = x2 - x1, y2 - y1
    if w < 700 or h > 400 or y1 < 1200:
        continue
    if best is None or w > best[0]:
        best = (w, y1)
if best:
    print(best[1])
PY2
}


# The first on-screen node whose text or description matches, printed as "x y".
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
    if text.strip() and pat.search(text) and m:
        print((int(m.group(1)) + int(m.group(3))) // 2,
              (int(m.group(2)) + int(m.group(4))) // 2)
        break
PY
}

# A cold debug build on a slow emulator can take a minute to become tappable,
# so wait for the node instead of tapping a screen that is still drawing.
wait_node() {
  local pattern="$1" limit="${2:-150}" t=0 coords
  while [ "$t" -lt "$limit" ]; do
    coords=$(find_node "$pattern")
    if [ -n "$coords" ]; then
      echo "'$pattern' is on screen after ${t}s"
      return 0
    fi
    sleep 3
    t=$((t + 3))
  done
  echo "'$pattern' never appeared"
  return 1
}

tap_text() {
  local pattern="$1" fallback_x="$2" fallback_y="$3" wait="${4:-3}" coords
  coords=$(find_node "$pattern")
  if [ -n "$coords" ]; then
    echo "tap '$pattern' at $coords"
    adb shell input tap $coords || true
  else
    echo "no node for '$pattern', tapping $fallback_x,$fallback_y"
    adb shell input tap "$fallback_x" "$fallback_y" || true
  fi
  sleep "$wait"
}

echo "waiting for device"
adb wait-for-device
for s in window_animation_scale transition_animation_scale animator_duration_scale; do
  adb shell settings put global "$s" 0 || true
done
adb shell wm size || true
# The stock launcher ANRs on a cold, slow emulator and covers the app with a
# dialog. Our app does not need it.
adb shell am force-stop com.google.android.apps.nexuslauncher || true
# The device language decides which of the app's two languages it starts in,
# because the app's own setting is "system" until someone changes it. The
# framework restarts once.
adb root >/dev/null 2>&1 || true
sleep 2
adb shell setprop persist.sys.locale "$LOCALE" || true
adb shell setprop persist.sys.language "$LANG_CODE" || true
adb shell setprop persist.sys.country "${LOCALE##*-}" || true
adb shell stop || true
sleep 2
adb shell start || true
adb wait-for-device
sleep 20
adb shell settings put global anr_show_background 0 || true

# Google Play asks for phone screenshots at 9:16 and this emulator is 9:20, which
# would mean cutting a fifth of every frame away. The device is told to be a 9:16
# phone instead, and every coordinate below is read from wm size so that no part
# of the walk depends on the height.
adb shell wm size 1080x1920 || true
sleep 3
size=$(adb shell wm size | tr -d '\r' | tail -1 | sed 's/.*: //')
W=${size%x*}; H=${size#*x}
echo "capturing at ${W}x${H}"
mid_x=$((W / 2))
tab_y=$((H - 110))
today_x=$((W / 6))
settings_x=$((W * 5 / 6))
card_y=$((H * 39 / 100))
accept_y=$((H * 63 / 100))
start_y=$((H * 75 / 100))
pause_y=$((H * 83 / 100))

echo "installing"
adb install -r build/app/outputs/flutter-apk/app-debug.apk

echo "launching"
adb shell monkey -p "$pkg" -c android.intent.category.LAUNCHER 1 || adb shell am start -W -n "$pkg/.MainActivity" || true

wait_node 'اختر مستواي|Choose my level' 240
shot 01-first-screen

# The intro asks for a level first, then shows the disclaimer once.
tap_text 'اختر مستواي|Choose my level' "$mid_x" "$((H - 250))" 5
wait_node 'أبدأ من الصفر|Starting from zero' 90
shot 02-levels
tap_text 'أبدأ من الصفر|Starting from zero' "$mid_x" "$card_y" 6
wait_node 'فهمت|I understand' 90
shot 03-disclaimer
tap_text 'فهمت|I understand' "$mid_x" "$accept_y" 6

# Today, the plan and the settings, in that order.
#
# The tab bar has three slots and the dump does not expose their labels: this
# build keeps the NavigationBar text out of the accessibility tree, which is why
# every tab tap fell through to a fixed point. Those points were tuned for
# Arabic, so in English the settings tap landed on today and the frame came out
# as a second copy of today's screen, which the frame check caught. The slots
# are tapped by position now and mirrored for Arabic, which reads right to left.
if [ "$LANG_CODE" = "ar" ]; then
  today_x=$((W * 5 / 6)); settings_x=$((W / 6))
else
  today_x=$((W / 6)); settings_x=$((W * 5 / 6))
fi
wait_node 'اليوم|Today' 90
shot 04-today
tab_tap 1 5; shot 05-plan
# The plan runs past one screen, and the later weeks are where the labels
# that state a change live (دقيقتان أكثر من الأسبوع الأول). Scroll until
# those rows are on the glass, then capture them.
adb shell input swipe "$mid_x" "$((H * 75 / 100))" "$mid_x" "$((H * 29 / 100))" 400; sleep 2
adb shell input swipe "$mid_x" "$((H * 75 / 100))" "$mid_x" "$((H * 29 / 100))" 400; sleep 2
shot 05b-plan-weeks
tab_tap 2 5; shot 06-settings
tab_tap 0 5

# Today's walk: start it, then pause it.
wait_node 'ابدأ المشي|Start the walk' 90
tap_text 'ابدأ المشي|Start the walk' "$mid_x" "$start_y" 6
shot 07-walk
tap_text 'إيقاف مؤقت|Pause' "$mid_x" "$pause_y" 4
shot 08-walk-next

# The plan tab's first card used to be tapped here as a paywall probe, but on a
# device with no store connection the tap changes nothing and the frame is the
# walk screen again under a second name, which the frame check correctly calls a
# duplicate. The store set does not use it, so it is not captured.

# Landscape: a one-star review of the app this replaces says it only ran in
# portrait and turned upside down. Rotate the device, capture today's screen
# sideways, then rotate back so nothing after this depends on it.
# The walk page has no tab bar, so the sideways frame has to leave it first.
# The close button opens a confirmation dialog whose text and buttons do not
# appear in the accessibility dump, so the fallback tap hit nothing and the frame
# kept coming out as the walk screen. Back leaves the same route without a
# dialog: the page has no back interceptor. What follows is today's screen,
# which is the screen this captures turned sideways.
adb shell input keyevent KEYCODE_BACK || true
sleep 3
wait_node 'ابدأ المشي|Start the walk' 60 || true
# This frame is evidence that the app runs sideways, not a store frame, and the
# 9:16 override is a portrait size: rotating with it on leaves a black band down
# one side, because the panel is wider than the surface the app is given. The
# override comes off for this one capture and stays off, since nothing follows it.
adb shell wm size reset || true
sleep 3
adb shell settings put system accelerometer_rotation 0 || true
adb shell settings put system user_rotation 1 || true
sleep 4
shot 10-landscape-today
adb shell settings put system user_rotation 0 || true
sleep 3

# logcat travels with the frames: a run that ends on the launcher, or with a
# screen that never advanced, is explained here and nowhere else.
adb logcat -d -v time 2>/dev/null | grep -iE "flutter|AdsInit|AndroidRuntime|roidnet|ANR in" | tail -300 > "$out/logcat.txt" || true
echo "logcat written to $out/logcat.txt"

ls -la "$out"
