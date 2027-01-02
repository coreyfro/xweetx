#!/usr/bin/env python3
"""ctrlq.py — XTEST: hold Control_L, tap KEY (default q), release Control_L.

Closes a focused Sugar activity (Ctrl+Q is Sugar's own Stop); with an argument
it sends any Ctrl+<key> combo (e.g. `ctrlq.py v` for Ctrl+V paste, proven on
the K91 final round 2027-01-02). The window must hold focus — k46-round.sh
does a focus click inside the window first. Recreated 2026-12-26 (cron-0600,
K48(b)/A-290): the original /tmp/k46-tools copy was lost to the K48(a)
restart; same shape as tools/xo-xtest.py (ctypes on libX11/libXtst, no
dependencies). Run as the session user (olpc).

usage: ctrlq.py [keysym]
"""
import ctypes
import os
import sys
import time

x11 = ctypes.CDLL("libX11.so.6")
xtst = ctypes.CDLL("libXtst.so.6")

x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XFlush.argtypes = [ctypes.c_void_p]
x11.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]
x11.XStringToKeysym.restype = ctypes.c_ulong
x11.XStringToKeysym.argtypes = [ctypes.c_char_p]
x11.XKeysymToKeycode.restype = ctypes.c_uint
x11.XKeysymToKeycode.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
xtst.XTestFakeKeyEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
                                   ctypes.c_int, ctypes.c_ulong]


def kc(d, sym):
    ks = x11.XStringToKeysym(sym.encode())
    if not ks:
        print("no keysym", sym)
        sys.exit(1)
    code = x11.XKeysymToKeycode(d, ks)
    if not code:
        print("no keycode for", sym)
        sys.exit(1)
    return code


def main():
    disp = os.environ.get("DISPLAY", ":0")  # card default
    d = x11.XOpenDisplay(disp if isinstance(disp, bytes) else disp.encode())
    if not d:
        print("FAIL: XOpenDisplay returned NULL")
        sys.exit(1)
    ctrl = kc(d, "Control_L")
    tap = kc(d, sys.argv[1] if len(sys.argv) > 1 else "q")
    xtst.XTestFakeKeyEvent(d, ctrl, 1, 0)  # hold Control_L
    x11.XFlush(d)
    time.sleep(0.05)
    xtst.XTestFakeKeyEvent(d, tap, 1, 0)  # tap the key
    x11.XFlush(d)
    time.sleep(0.05)
    xtst.XTestFakeKeyEvent(d, tap, 0, 0)
    x11.XFlush(d)
    time.sleep(0.05)
    xtst.XTestFakeKeyEvent(d, ctrl, 0, 0)  # release Control_L
    x11.XFlush(d)
    x11.XSync(d, 0)
    print("ctrl-%s sent at t=%.3f" % (sys.argv[1] if len(sys.argv) > 1 else "q", time.time()))


if __name__ == "__main__":
    main()
