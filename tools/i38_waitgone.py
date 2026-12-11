#!/usr/bin/env python
# i38_waitgone.py - verify an activity's windows are gone before the next launch.
#
# usage: i38_waitgone.py <bundle> [timeout_s=20] [poll_s=0.5]
# exit 0 = no non-launcher window with _SUGAR_BUNDLE_ID == bundle remains (GONE)
# exit 1 = windows still present at timeout (STILL-PRESENT -> the stop click
#         missed; the caller must WARN/record, because a leftover activity
#         window silently poisons the next launch measurement)
# exit 2 = X error / usage
#
# Rationale: Instruction 38 devmem boot 1 (attempt 2, 2026-12-11) measured a
# Paint timeout because the PREVIOUS activity's stop-button click had missed --
# the leftover Calculate window swallowed the Paint click (found=None twice),
# and only the shot analysis afterwards revealed it. This makes that failure
# mode loud at the point it happens. Python 2.7 (card host has no python3).
import sys, os, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import i38_measure as M   # reuse the X11 ctypes plumbing + bundle scan

def main():
    if len(sys.argv) < 2:
        print("usage: i38_waitgone.py <bundle> [timeout_s] [poll_s]"); sys.exit(2)
    bundle = sys.argv[1]
    timeout = float(sys.argv[2]) if len(sys.argv) > 2 else 20.0
    poll = float(sys.argv[3]) if len(sys.argv) > 3 else 0.5

    d = M.x11.XOpenDisplay(b":0")
    if not d:
        print("FAIL XOpenDisplay(:0)"); sys.exit(2)
    M.x11.XSetErrorHandler(M._xerr_cb)
    root = M.x11.XDefaultRootWindow(d)
    a_bun = M.x11.XInternAtom(d, b"_SUGAR_BUNDLE_ID", 0)
    a_wt = M.x11.XInternAtom(d, b"_SUGAR_WINDOW_TYPE", 0)

    t0 = time.time()
    while True:
        wins = M.bundle_windows(d, root, a_bun, a_wt, bundle)
        if not wins:
            print("GONE after %.1f s (%s)" % (time.time() - t0, bundle))
            sys.exit(0)
        if time.time() - t0 >= timeout:
            print("STILL-PRESENT after %.1f s: %d window(s) with bundle %s: %s"
                  % (time.time() - t0, len(wins), bundle,
                     " ".join("0x%08x" % w for w in sorted(wins))))
            sys.exit(1)
        time.sleep(poll)

main()