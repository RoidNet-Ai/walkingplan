# Open: the Arabic capture pass loses the app after the disclaimer

Recorded 2026-12-14, when the store screenshots for the ten apps were frozen and
all code changes to them stopped. This is written down so whoever resumes starts
from the evidence rather than from scratch. Nothing here is worked on today.

## What happens

`tool/emulator_shots.sh` runs twice per job, once per language. On the Arabic
pass, and only on the Arabic pass, the app leaves the foreground right after the
disclaimer is accepted: the launcher comes up first, then the Messages app, and
every frame after that point is one of those two instead of the app. The frame
check then fails on duplicates, which is how it was first noticed.

CORRECTED 2026-12-24: the English pass is NOT clean. This document said it was,
and that claim would send the next person to run the control in step 4 and read
it backwards. The committed English raw tree has five of ten slots that are one
file written twice: 01, 08 and 09 are the same 132,494 bytes, and 03 and 10 are
the same file. ar-SA raw 01 and 09 are the same bytes too. Byte equality is
proof, not a percentage: no reading of a caption makes one file into two screens.
So the stall is in both passes, and the Arabic-only framing in this document is
wrong. What is still true is that the Arabic pass loses the app after the
disclaimer, which is a different fault with the same symptom, and the resume steps
below are still the way to chase that one.

Seen on runs 49265844409 (head 0da6661), 49270984627 (f23e5ce) and 49297715209
(54bd5c2). In 49297715209 the English pass was clean and the Arabic pass failed,
so the difference is the pass and not the build.

## What has been ruled out

- The tab-bar tap. It used to land on the ad banner once a banner loaded (that
  tap opened Chrome) and, after a first attempt at measuring the bar, on the
  start button above it. The three destinations are now found by shape and the
  slot is mirrored for Arabic (3b947af, 54bd5c2). With that in, the English pass
  is clean; the Arabic failure happens before any tab is tapped.
- The walk itself. The failure is at the transition out of the disclaimer, before
  the levels or the plan screens are reached in that pass.
- A missing node. The script waits for the today screen for 90 seconds and the
  focus check names the launcher, so the app is not merely slow to draw.

## What is not known

Whether the process died or was merely backgrounded. The first attempt to
capture the reason kept an unfiltered 2000-line logcat tail, and it came back
with no mention of the app at all: the uiautomator dump this walk runs every
three seconds fills the buffer faster than the app writes to it.

7a8ec3d is the commit that fixes the capture: the dump is filtered to the lines
that could explain a disappearance (roidnet, flutter, AndroidRuntime,
ActivityManager, FATAL) and the app's process id is appended, so an empty id
distinguishes a dead process from an unfocused one.

## How to resume

1. Dispatch `.github/workflows/shots.yml` on the current head. One run.
2. Read `emulator-shots/not-in-front-04-today.txt` from the `store-shots`
   artifact. The last line is `process: <pid>` or `process: none`.
3. If it says none, the app died and the filtered lines above it are the reason.
   If it says a pid, the app is alive and the foreground was taken by something
   else, which points at the emulator rather than the app.
4. The emulator is shared by the two passes and the first pass leaves Chrome and
   Messages in its wake. A cheap control: run the job with only the Arabic pass,
   and see whether it still loses the app.

## Also worth knowing

The capture lane now runs on a 9:16 device (`adb shell wm size 1080x1920`), so
its frames are valid phone screenshots for Play, and `tool/check_shots.py` fails
on any frame that is not 9:16 or 16:9, on a flat frame, and on two frames that
are the same picture.
