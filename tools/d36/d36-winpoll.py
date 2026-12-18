#!/usr/bin/env python3
"""d36-winpoll.py — poll the X tree for NEW mapped windows, print with
timestamps. Runs in the guest as the session user (DISPLAY from session.env).

usage: d36-winpoll.py SECONDS [interval]
stdout lines: WINPOLL <epoch.%03d> NEW wid=<xid> cls=<class> name=<name>
              WINPOLL <epoch.%03d> BASE n=<count>
Exit 0 after SECONDS. Baseline census printed first (BASE n=...).
ctypes-only (same approach as win_count.py / d35-watch.py; BadWindow-proof:
per-window try/except, default error handler ignored).
"""
import ctypes
import sys
import time

SECS = float(sys.argv[1]) if len(sys.argv) > 1 else 30.0
INTERVAL = float(sys.argv[2]) if len(sys.argv) > 2 else 0.1

x11 = ctypes.CDLL('libX11.so.6')
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XDefaultRootWindow.restype = ctypes.c_void_p
x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x11.XQueryTree.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
                           ctypes.POINTER(ctypes.c_void_p),
                           ctypes.POINTER(ctypes.c_void_p),
                           ctypes.POINTER(ctypes.c_void_p),
                           ctypes.POINTER(ctypes.c_uint)]
x11.XGetClassHint.restype = ctypes.c_int


class XClassHint(ctypes.Structure):
    _fields_ = [('res_name', ctypes.c_char_p), ('res_class', ctypes.c_char_p)]


x11.XGetClassHint.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
                              ctypes.POINTER(XClassHint)]
x11.XFetchName.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
                           ctypes.POINTER(ctypes.c_char_p)]
x11.XFree.argtypes = [ctypes.c_void_p]
# ignore-all error handler (BadWindow during Sugar churn kills default handler)
CFUNCTYPE = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p)
_err = CFUNCTYPE(lambda d, e: 0)
x11.XSetErrorHandler(_err)

d = x11.XOpenDisplay(None)
if not d:
    print('WINPOLL FATAL no display')
    sys.exit(1)
root = x11.XDefaultRootWindow(d)


def census():
    children = (ctypes.c_void_p * 64)()
    nparent = ctypes.c_void_p()
    nroot = ctypes.c_void_p()
    n = ctypes.c_uint()
    if not x11.XQueryTree(d, root, ctypes.byref(nroot),
                          ctypes.byref(nparent), children, ctypes.byref(n)):
        return set()
    out = set()
    for i in range(n.value):
        w = children[i]
        if not w:
            continue
        out.add(w)
    return out


def describe(w):
    ch = XClassHint()
    cls = ''
    try:
        if x11.XGetClassHint(d, w, ctypes.byref(ch)):
            cls = (ch.res_class.decode(errors='replace')
                   if ch.res_class else '')
    except Exception:
        pass
    name = ''
    p = ctypes.c_char_p()
    try:
        if x11.XFetchName(d, w, ctypes.byref(p)) and p.value:
            name = p.value.decode(errors='replace')[:40]
            x11.XFree(p)
    except Exception:
        pass
    return 'wid=%x cls=%r name=%r' % (w, cls, name)


base = census()
print('WINPOLL %.3f BASE n=%d' % (time.time(), len(base)))
sys.stdout.flush()
t_end = time.time() + SECS
while time.time() < t_end:
    time.sleep(INTERVAL)
    cur = census()
    for w in sorted(cur - base):
        print('WINPOLL %.3f NEW %s' % (time.time(), describe(w)))
        sys.stdout.flush()
    base = cur
print('WINPOLL %.3f END' % time.time())