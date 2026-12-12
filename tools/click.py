#!/usr/bin/env python
# click.py - minimal XTEST clicker for wizard/UI handling (Instruction 39 item 3b).
# Pipe mode (dropbear has no SFTP):  ssh card 'DISPLAY=:0 python - X Y [btn] [hold]' < click.py
# Setup pattern copied from i38_measure.py / xo-xtest.py (proven on this card).
# Python 2 compatible (stock XO interpreters are 2.7).
import ctypes, sys, time

x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
xtst = ctypes.CDLL("libXtst.so.6")
xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int,
    ctypes.c_int, ctypes.c_int, ctypes.c_ulong]
xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
    ctypes.c_int, ctypes.c_ulong]

def main():
    if len(sys.argv) < 3:
        print("usage: click.py X Y [button] [hold_s]")
        return 2
    x = int(sys.argv[1]); y = int(sys.argv[2])
    btn = int(sys.argv[3]) if len(sys.argv) > 3 else 1
    hold = float(sys.argv[4]) if len(sys.argv) > 4 else 0.12
    dpy = x11.XOpenDisplay(None)          # uses DISPLAY from the environment
    if not dpy:
        print("ERROR: XOpenDisplay failed (DISPLAY unset?)")
        return 1
    xtst.XTestFakeMotionEvent(dpy, 0, x, y, 0)
    time.sleep(0.15)
    xtst.XTestFakeButtonEvent(dpy, btn, 1, 0)   # press
    time.sleep(hold)
    xtst.XTestFakeButtonEvent(dpy, btn, 0, 0)   # release
    time.sleep(0.15)
    x11.XCloseDisplay(dpy)
    print("CLICKED %d,%d btn=%d" % (x, y, btn))
    return 0

if __name__ == "__main__":
    sys.exit(main())