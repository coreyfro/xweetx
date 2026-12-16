#!/usr/bin/env python3
"""click_xy.py — move + (double-)click at absolute screen coords via XTEST.
Companion to find_node.py (coords come from its HIT lines). Same XTEST setup
as tools/xo-xtest.py (proven on this card); run as the session user.

usage: click_xy.py X Y [button] [hold_ms] [--dclick]
  --dclick  press/release twice ~120 ms apart (Sugar opens rows/icons on a
            real double-click — select+Return is focus-flaky, K10 lesson)
"""
import ctypes
import sys
import time

x11 = ctypes.CDLL("libX11.so.6")
xtst = ctypes.CDLL("libXtst.so.6")

x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int,
                                      ctypes.c_int, ctypes.c_int, ctypes.c_ulong]
xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
                                      ctypes.c_int, ctypes.c_ulong]

args = [a for a in sys.argv[1:] if a != "--dclick"]
dclick = "--dclick" in sys.argv[1:]
if len(args) < 2:
    print("usage: click_xy.py X Y [button] [hold_ms] [--dclick]", file=sys.stderr)
    sys.exit(2)
X, Y = int(args[0]), int(args[1])
BTN = int(args[2]) if len(args) > 2 else 1
HOLD = int(args[3]) if len(args) > 3 else 120

d = x11.XOpenDisplay(None)
if not d:
    print("NODISPLAY", file=sys.stderr)
    sys.exit(3)
xtst.XTestFakeMotionEvent(d, -1, X, Y, 0)
x11.XSync(d, 0)
time.sleep(0.15)
for _ in range(2 if dclick else 1):
    xtst.XTestFakeButtonEvent(d, BTN, 1, 0)
    time.sleep(HOLD / 1000.0)
    xtst.XTestFakeButtonEvent(d, BTN, 0, 0)
    time.sleep(0.12)
x11.XSync(d, 0)
x11.XCloseDisplay(d)
print("CLICKED %d %d btn=%d dclick=%d" % (X, Y, BTN, 1 if dclick else 0))
