#!/usr/bin/env python3
"""Press keys by name through XTEST (type.py only types letters).

  ssh guest 'DISPLAY=:0 python3 - F1' < tools/key.py
  ssh guest 'DISPLAY=:0 python3 - Alt_L+Shift_L+m Escape' < tools/key.py

Names are X keysyms. In Sugar: F1 Neighborhood, F2 Group, F3 Home, F4 the
running activity, F5 the Journal, F6 the Frame, Alt_L+Shift_L+m My Settings,
Alt_L+Escape closes the activity (jarabe/view/keyhandler.py).
"""
import ctypes
import sys
import time

x11 = ctypes.CDLL('libX11.so.6')
xtst = ctypes.CDLL('libXtst.so.6')
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XStringToKeysym.restype = ctypes.c_ulong
x11.XStringToKeysym.argtypes = [ctypes.c_char_p]
x11.XKeysymToKeycode.restype = ctypes.c_ubyte
x11.XKeysymToKeycode.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]
x11.XCloseDisplay.argtypes = [ctypes.c_void_p]
xtst.XTestFakeKeyEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
                                   ctypes.c_int, ctypes.c_ulong]


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    display = x11.XOpenDisplay(None)
    if not display:
        sys.exit('key.py: no display (is DISPLAY set?)')
    chords = []
    for chord in sys.argv[1:]:          # look all of them up before pressing any
        names = [x11.XStringToKeysym(k.encode()) for k in chord.split('+')]
        codes = [n and x11.XKeysymToKeycode(display, n) for n in names]
        if 0 in codes:
            sys.exit('key.py: no such key on this keyboard: ' + chord)
        chords.append((chord, codes))
    for chord, codes in chords:
        for down, order in ((1, codes), (0, codes[::-1])):
            for code in order:
                xtst.XTestFakeKeyEvent(display, code, down, 0)
                x11.XSync(display, 0)
                time.sleep(0.05)
        print('PRESSED ' + chord)
        time.sleep(0.3)
    x11.XCloseDisplay(display)


if __name__ == '__main__':
    main()
