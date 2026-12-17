#!/usr/bin/env python3
"""xshow.py — map/raise (or unmap) an X window by id.

A-93: the jarabe 0.122 frame hosts its Journal view in a hidden window;
its AT-SPI rows only materialise with real coordinates once the window is
mapped (run 9: stage F found zero rows; a live probe showed rows appear
after XMapRaised on the Journal window). Clicking the hidden window's
phantom geometry (0,0,570,124) does nothing.

XSetInputFocus is deliberately NOT used: it returns BadMatch on this
image for every window tried (Terminal, Journal — runs 8/9 + probes),
while XMapRaised works. Row clicks deliver focus via the WM anyway.

Run as the session user with DISPLAY set.
usage: xshow.py <hex-window-id> [--hide]
"""
import ctypes
import os
import sys

x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p

if len(sys.argv) < 2:
    print("usage: xshow.py <hex-window-id> [--hide]", file=sys.stderr)
    sys.exit(2)

wid = int(sys.argv[1], 16)
# (A-88/D28: the vxo virtual XO-1 runs its session on a remote display, e.g.
# 10.0.2.2:17, so take DISPLAY from the env like win_count.py; the card path
# (DISPLAY=:0 or unset) is unchanged.)
d = x11.XOpenDisplay((os.environ.get("DISPLAY") or ":0").encode())
if not d:
    print("NODISPLAY", file=sys.stderr)
    sys.exit(1)

if "--hide" in sys.argv:
    x11.XUnmapWindow(d, wid)
else:
    x11.XMapRaised(d, wid)
x11.XSync(d, 1)
print("OK %s %s" % ("unmapped" if "--hide" in sys.argv else "mapped+raised", hex(wid)))