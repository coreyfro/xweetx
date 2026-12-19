#!/usr/bin/env python3
"""d56-press.py — D56: XTEST input with guest-clock epochs bracketing events.

Runs in the vxo guest as the session user (session.env sourced). Modelled on
tools/xo-xtest.py (same ctypes Xlib/XTEST patterns, proven on card + VM) but
records time.time() immediately around the button event, so press timings land
on the same guest clock as the D35 watcher's WNEW/WUNMAP lines (busybox date
has no %N — the D41 lesson; a wrapped xo-xtest.py call would put the python
start-up INSIDE the timed window).

usage:
  d56-press.py move X Y
  d56-press.py click X Y [button]     # motion, ~120 ms settle, press/release
  d56-press.py key SYM                # F1..F6, Return, Escape, Tab
  d56-press.py pos
output lines (guest clock; <epoch> <uptime>):
  POS <epoch> <uptime> x y
  MOVE <epoch> <uptime> tx ty -> (px,py)
  PRESS <epoch> <uptime>            # immediately before the press event
  RELEASE <epoch> <uptime>          # immediately after the release event
  CLICK <epoch> <uptime> x y button
  KEY <epoch> <uptime> SYM
Exit 2 + "… FATAL …" when the display cannot be opened.
"""
import ctypes
import os
import sys
import time


def now():
    return '%.3f' % time.time()


def uptime():
    try:
        with open('/proc/uptime') as f:
            return f.read().split()[0]
    except OSError:
        return '?'


x11 = ctypes.CDLL('libX11.so.6')
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XDefaultRootWindow.restype = ctypes.c_void_p
x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x11.XFlush.argtypes = [ctypes.c_void_p]
x11.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]
x11.XQueryPointer.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
    ctypes.POINTER(ctypes.c_void_p), ctypes.POINTER(ctypes.c_void_p),
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_uint)]

xtst = ctypes.CDLL('libXtst.so.6')
xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int,
    ctypes.c_int, ctypes.c_int, ctypes.c_ulong]
xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
    ctypes.c_bool, ctypes.c_ulong]
xtst.XTestFakeKeyEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
    ctypes.c_bool, ctypes.c_ulong]

KEYSYMS = {'F1': 0xffbe, 'F2': 0xffbf, 'F3': 0xffc0, 'F4': 0xffc1,
           'F5': 0xffc2, 'F6': 0xffc3, 'Return': 0xff0d, 'Escape': 0xff1b,
           'Tab': 0xff09, 'ctrl': 0xffe3, 'shift': 0xffe1, 'alt': 0xffe9,
           'super': 0xffeb}


def keysym_for(tok):
    """Named key (F3, Return, …) or a single letter (q → 0x71). Case-
    insensitive: the dict keys are lowercased once here (bug fix: the first
    calibrate run printed 'KEY FATAL unknown sym F3' because the lookup
    lowercased the token but not the dict keys)."""
    t = tok.lower()
    if t in _KEYS:
        return _KEYS[t]
    if len(tok) == 1 and tok.isalpha():
        return ord(tok.lower())
    return None


_KEYS = {k.lower(): v for k, v in KEYSYMS.items()}


def send_key(seq):
    """seq like 'F3', 'Return', or 'ctrl+q' (modifiers held across the main)."""
    parts = [p for p in seq.split('+') if p]
    mods = [keysym_for(p) for p in parts[:-1]]
    main = keysym_for(parts[-1]) if parts else None
    if main is None or any(m is None for m in mods):
        print('KEY FATAL unknown sym %s' % seq)
        sys.exit(2)
    for m in mods:
        xtst.XTestFakeKeyEvent(d, m, True, 0)
    x11.XFlush(d)
    time.sleep(0.05)
    xtst.XTestFakeKeyEvent(d, main, True, 0)
    x11.XFlush(d)
    time.sleep(0.05)
    xtst.XTestFakeKeyEvent(d, main, False, 0)
    for m in reversed(mods):
        xtst.XTestFakeKeyEvent(d, m, False, 0)
    x11.XFlush(d)
    x11.XSync(d, 0)
    print('KEY %s %s %s' % (now(), uptime(), seq))

disp = os.environ.get('DISPLAY') or ':0'
d = x11.XOpenDisplay(disp.encode())
if not d:
    print('PRESS FATAL cannot open DISPLAY=%s' % disp)
    sys.exit(2)
root = x11.XDefaultRootWindow(d)


def pos():
    rr = ctypes.c_void_p()
    ch = ctypes.c_void_p()
    rx = ctypes.c_int(); ry = ctypes.c_int()
    wx = ctypes.c_int(); wy = ctypes.c_int()
    mask = ctypes.c_uint()
    if x11.XQueryPointer(d, root, ctypes.byref(rr), ctypes.byref(ch),
                         ctypes.byref(rx), ctypes.byref(ry),
                         ctypes.byref(wx), ctypes.byref(wy),
                         ctypes.byref(mask)):
        # single-screen Xvfb: root-relative == screen coords
        return wx.value, wy.value
    return -1, -1


cmd = sys.argv[1] if len(sys.argv) > 1 else 'pos'
if cmd == 'pos':
    x, y = pos()
    print('POS %s %s %d %d' % (now(), uptime(), x, y))
elif cmd == 'move':
    x, y = int(sys.argv[2]), int(sys.argv[3])
    xtst.XTestFakeMotionEvent(d, -1, x, y, 0)
    x11.XFlush(d); time.sleep(0.1); x11.XSync(d, 0)
    px, py = pos()
    print('MOVE %s %s %d %d -> (%d,%d)' % (now(), uptime(), x, y, px, py))
elif cmd == 'click':
    x, y = int(sys.argv[2]), int(sys.argv[3])
    b = int(sys.argv[4]) if len(sys.argv) > 4 else 1
    xtst.XTestFakeMotionEvent(d, -1, x, y, 0)
    x11.XFlush(d); time.sleep(0.12); x11.XSync(d, 0)
    pe, pu = now(), uptime()
    xtst.XTestFakeButtonEvent(d, b, True, 0)
    x11.XFlush(d)
    time.sleep(0.08)
    xtst.XTestFakeButtonEvent(d, b, False, 0)
    x11.XFlush(d); x11.XSync(d, 0)
    print('PRESS %s %s' % (pe, pu))
    print('RELEASE %s %s' % (now(), uptime()))
    print('CLICK %s %s %d %d %d' % (now(), uptime(), x, y, b))
elif cmd == 'key':
    send_key(sys.argv[2])
else:
    print('PRESS FATAL usage: move X Y | click X Y [b] | key SYM | pos')
    sys.exit(2)