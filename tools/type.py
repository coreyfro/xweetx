#!/usr/bin/env python
# type.py - XTEST keyboard+click helper (Instruction 39 item 3b: first-run wizard
# handling; also useful for any stock-device UI input during M2 runs).
# Pipe mode (dropbear has no SFTP):
#   ssh card 'DISPLAY=:0 python - TEXT [x y]' < type.py
# Types TEXT (ascii, lowercase+digits; US layout via XKeysymToKeycode) and
# optionally clicks (x,y) first to focus a field. Python 2 compatible.
# XTEST setup pattern copied from i38_measure.py / xo-xtest.py (proven on this card).
import ctypes, sys, time

x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XKeysymToKeycode.restype = ctypes.c_uint
x11.XKeysymToKeycode.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
xtst = ctypes.CDLL("libXtst.so.6")
xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int,
    ctypes.c_int, ctypes.c_int, ctypes.c_ulong]
xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
    ctypes.c_int, ctypes.c_ulong]
xtst.XTestFakeKeyEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
    ctypes.c_int, ctypes.c_ulong]

def main():
    if len(sys.argv) < 2:
        print("usage: type.py TEXT [x y]")
        return 2
    text = sys.argv[1]
    dpy = x11.XOpenDisplay(None)          # uses DISPLAY from the environment
    if not dpy:
        print("ERROR: XOpenDisplay failed (DISPLAY unset?)")
        return 1
    if len(sys.argv) >= 4:
        x = int(sys.argv[2]); y = int(sys.argv[3])
        xtst.XTestFakeMotionEvent(dpy, 0, x, y, 0)
        time.sleep(0.15)
        xtst.XTestFakeButtonEvent(dpy, 1, 1, 0)
        time.sleep(0.08)
        xtst.XTestFakeButtonEvent(dpy, 1, 0, 0)
        time.sleep(0.2)
    typed = []
    for ch in text:
        kc = x11.XKeysymToKeycode(dpy, ord(ch))   # keysym -> keycode (US layout)
        if not kc:
            continue
        xtst.XTestFakeKeyEvent(dpy, kc, 1, 0)
        time.sleep(0.06)
        xtst.XTestFakeKeyEvent(dpy, kc, 0, 0)
        time.sleep(0.06)
        typed.append(ch)
    time.sleep(0.25)
    x11.XCloseDisplay(dpy)
    print("TYPED %r" % "".join(typed))
    return 0

if __name__ == "__main__":
    sys.exit(main())