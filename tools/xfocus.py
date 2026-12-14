#!/usr/bin/env python3
"""xfocus.py WID — force X input focus onto a window (test harness use).

Sets XSetInputFocus directly (ctypes + libX11, no xdotool on the card) on
the window given as a hex XID, then reads back the actual focus and prints
it. Used by the cron-1030 run to force focus onto a Sugar activity window
before injecting keys (e.g. TB paste test: `xfocus.py 0xc00002` then
`key CTRL-v`), when Sugar's own focus tracking left keys going nowhere.

Usage (on the card):
    DISPLAY=:0 python3 xfocus.py 0xc00002
    # -> "setfocus rc=0 now-focus=0xc00002" when it landed

NOTE: despite the original one-liner's claim, this sets INPUT FOCUS only —
it does not restack/raise. Restacking needs XRaiseWindow or a WM call;
say so in reports if raise matters for the test.

Stdlib only (ctypes); copy over with an SSH pipe (no scp on dropbear).
"""
import ctypes, sys
x11 = ctypes.CDLL("libX11.so.6")
d = x11.XOpenDisplay(None)
wid = ctypes.c_ulong(int(sys.argv[1], 16))
# XSetInputFocus(Display*, Window w, int revert_to, Time time); RevertToParent=2, CurrentTime=0
x11.XSetInputFocus.restype = ctypes.c_int
x11.XSetInputFocus.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_ulong]
rc = x11.XSetInputFocus(d, wid, 2, 0)
x11.XFlush(d)
x11.XSync(d, 0)
focus = ctypes.c_ulong(); revert = ctypes.c_int()
x11.XGetInputFocus.argtypes = [ctypes.c_void_p, ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_int)]
x11.XGetInputFocus(d, ctypes.byref(focus), ctypes.byref(revert))
print("setfocus rc=%d now-focus=0x%x" % (rc, focus.value))
x11.XCloseDisplay(d)