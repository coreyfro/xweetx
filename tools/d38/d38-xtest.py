#!/usr/bin/env python3
# D38: minimal XOpenDisplay test (ctypes, same lib as d35-watch).
# argv[1] = DISPLAY string. Exit 0 = full X connection established.
import ctypes, sys
x11 = ctypes.CDLL("libX11.so.6")
disp = sys.argv[1] if len(sys.argv) > 1 else ":17"
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
d = x11.XOpenDisplay(disp.encode())
if not d:
    print("XOpenDisplay(%s) -> FAILED" % disp)
    sys.exit(1)
x11.XCloseDisplay(d)
print("XOpenDisplay(%s) -> OK" % disp)
sys.exit(0)
