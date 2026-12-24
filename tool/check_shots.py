#!/usr/bin/env python3
"""The frames a store listing will actually upload, checked before anyone looks.

Four things have gone wrong with screenshots on this fleet: a frame captured
before the app drew anything (the splash), a frame so small it was mostly one
colour, two frames that were the same picture under different names, and a set
captured on a 9:20 emulator, which Play does not take for a phone. None of them
is visible from a file listing, and all of them are cheap to catch here.

    python3 tool/check_shots.py build/emulator-shots

Exits 1 and names the file when a frame is missing, too small, a flat colour, or
identical to another frame. It also prints the sizes, because the difference
between two runs is easier to read than to describe.
"""
import hashlib
import os
import sys

MIN_BYTES = 40 * 1024
# A real screen, downsampled to 64x64, lands between 200 and 600 distinct
# colours in these captures. The splash and a frame that never drew are far
# below 100. The first version of this check used 400 and called every real
# screen flat, which is the check being wrong rather than the capture.
MIN_COLOURS = 120


def flatness(path):
    """Roughly how many distinct colours a PNG has, without decoding it fully.

    A screenshot of a real screen has thousands. The splash is a logo on one
    background, and a blank frame is one colour; both are far below this.
    """
    try:
        from PIL import Image
    except ImportError:
        return None
    with Image.open(path) as im:
        small = im.convert('RGB').resize((64, 64))
        return len(set(small.getdata()))


def shape(path):
    """The frame's pixel size, or None when Pillow is not installed."""
    try:
        from PIL import Image
    except ImportError:
        return None
    with Image.open(path) as im:
        return im.size


def main():
    args = sys.argv[1:]
    # Two flags, added 24 December for the committed tree rather than the capture output.
    # --recursive: fastlane/screenshots keeps its frames in a directory per locale, so a
    # top-level listing finds nothing. --duplicates-only: the duplicate rule is the one that
    # applies to a tree that ships, because a composed frame is 1320x2868 and 9:16 does not
    # describe a store frame's designed size; the size and flatness rules are about raw
    # captures off a device and would refuse correct art.
    dups_only = '--duplicates-only' in args
    recursive = '--recursive' in args
    args = [a for a in args if not a.startswith('--')]
    if not args:
        sys.exit('usage: check_shots.py [--recursive] [--duplicates-only] <dir> [<dir> ...]')
    failed = []
    directories = []
    for directory in args:
        if not os.path.isdir(directory):
            failed.append('%s: no such directory' % directory)
            continue
        if recursive:
            directories.extend(os.path.join(r, '') for r, _ds, ns in os.walk(directory)
                               if any(n.endswith('.png') for n in ns))
        else:
            directories.append(directory)
    for directory in directories:
        frames = sorted(f for f in os.listdir(directory) if f.endswith('.png'))
        if not frames:
            failed.append('%s: no frames captured' % directory)
            continue
        print('%s: %d frames' % (directory, len(frames)))
        seen = {}
        for name in frames:
            path = os.path.join(directory, name)
            size = os.path.getsize(path)
            digest = hashlib.sha256(open(path, 'rb').read()).hexdigest()
            colours = flatness(path)
            pixels = shape(path)
            print('  %-24s %7d bytes  %s  %s' % (
                name, size,
                'colours unknown' if colours is None else '%d colours' % colours,
                'size unknown' if pixels is None
                else '%dx%d' % (pixels[0], pixels[1])))
            if dups_only:
                if digest in seen:
                    failed.append('%s and %s are the same picture' % (path, seen[digest]))
                seen[digest] = path
                continue
            if size < MIN_BYTES:
                failed.append('%s: %d bytes, under the %d-byte floor. A real '
                              'screen at this size is either the splash or a '
                              'frame that did not draw.'
                              % (path, size, MIN_BYTES))
            if colours is not None and colours < MIN_COLOURS:
                failed.append('%s: %d distinct colours, which is a flat frame, '
                              'not a screen with text on it' % (path, colours))
            # The landscape frame is a capability check, not a store frame: it
            # exists to show the app runs sideways, so it is taken at the
            # device's own size and is not held to the 9:16 store rule.
            if pixels is not None and not name.startswith('10-'):
                wide, tall = pixels
                ratio = max(wide, tall) / min(wide, tall)
                # Play's phone screenshots are 9:16 portrait or 16:9 landscape.
                # A frame off a 9:20 emulator is neither, and the difference is
                # invisible until the upload is refused.
                if abs(ratio - 16 / 9) > 0.02:
                    failed.append('%s: %dx%d is %.2f:1, and a phone screenshot '
                                  'is 9:16 or 16:9' % (path, wide, tall, ratio))
            if digest in seen:
                failed.append('%s and %s are the same picture' % (path, seen[digest]))
            seen[digest] = path
    if failed:
        print()
        print('frame check failed, %d problem%s:' % (len(failed),
                                                     '' if len(failed) == 1 else 's'))
        for line in failed:
            print('  ' + line)
        return 1
    print()
    print('frame check passed: every frame is a distinct, drawn screen')
    return 0


if __name__ == '__main__':
    sys.exit(main())
