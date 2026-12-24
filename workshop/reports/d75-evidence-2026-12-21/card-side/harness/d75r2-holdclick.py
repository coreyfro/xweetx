#!/usr/bin/env python3
"""d75r2-holdclick.py — single-process XTEST click with a deliberate hold.

K4 lesson: a two-process 80 ms press/release did not register on mesh icons;
one process holding press/release ~150 ms did. Same ctypes approach as
tools/xo-xtest.py (no deps beyond libX11/libXtst). DISPLAY=:0, no auth.

usage: d75r2-holdclick.py X Y [hold_ms] [button]
"""
import ctypes
import sys
import time

x = int(sys.argv[1])
y = int(sys.argv[2])
hold = float(sys.argv[3]) / 1000.0 if len(sys.argv) > 3 else 0.15
button = int(sys.argv[4]) if len(sys.argv) > 4 else 1

x11 = ctypes.CDLL("libX11.so.6")
xtst = ctypes.CDLL("libXtst.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
d = x11.XOpenDisplay(None)
if not d:
    sys.exit("XOpenDisplay failed")

class XTestFakeButton(ctypes.Structure):
    pass

# XTEST: XTestFakeButtonEvent(display, button, is_press, delay)
xtst.XTestFakeButtonEvent.restype = ctypes.c_int
xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
                                      ctypes.c_int, ctypes.c_ulong]
# CRITICAL: also fake the MOTION — without it the press/release land at
# wherever the pointer happens to be, not at (x, y) (cost us three failed
# Connect clicks on 2026-12-21; xo-xtest.py separates move and click, and
# this combined script must move first). XTestFakeMotionEvent is in libXtst.
xtst.XTestFakeMotionEvent.restype = ctypes.c_int
xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int,
                                      ctypes.c_int, ctypes.c_int,
                                      ctypes.c_ulong]
x11.XFlush.argtypes = [ctypes.c_void_p]

xtst.XTestFakeMotionEvent(d, -1, x, y, 0)
x11.XFlush(d)
time.sleep(0.05)
xtst.XTestFakeButtonEvent(d, button, True, 0)
x11.XFlush(d)
time.sleep(hold)
xtst.XTestFakeButtonEvent(d, button, False, 0)
x11.XFlush(d)
print("holdclick %d %d hold=%.3fs t=%.3f" % (x, y, hold, time.time()))