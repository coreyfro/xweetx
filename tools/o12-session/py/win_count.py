#!/usr/bin/env python3
"""win_count.py — census of activity/dialog windows on :0.

Companion to xwaitwin.py (same X property logic, proven). Counts top-level
windows, optionally filtered by a substring matched against
_SUGAR_ACTIVITY_ID / _SUGAR_BUNDLE_ID / WM_CLASS / _NET_WM_NAME. Used for
"window appeared / disappeared / how many instances" checks that xwaitwin's
wait-for-new semantics cannot express.

Run as the session user; the display comes from $DISPLAY (session.env when
sourced), defaulting to :0. (A-88/D28: the vxo virtual XO-1 runs its session
on a remote display, e.g. 10.0.2.2:17, so hardcoding :0 broke window census
there; the card path is unchanged.)
usage: win_count.py [substring]
stdout: one WIN line per matching window, then COUNT <n>.
"""
import ctypes
import os
import sys

x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XDefaultRootWindow.restype = ctypes.c_void_p
x11.XQueryTree.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
    ctypes.POINTER(ctypes.c_void_p), ctypes.POINTER(ctypes.c_void_p),
    ctypes.POINTER(ctypes.POINTER(ctypes.c_ulong)), ctypes.POINTER(ctypes.c_uint)]
x11.XInternAtom.restype = ctypes.c_ulong
x11.XGetWindowProperty.argtypes = [ctypes.c_void_p, ctypes.c_ulong,
    ctypes.c_ulong, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_int,
    ctypes.c_ulong,  # req_type — A-93: was MISSING; 11 args vs 12 params
                     # shifted every out-param one slot and SEGFAULTED the
                     # tool on the first window with any property set.
                     # Now mirrors xwaitwin.py's proven 12-arg call.
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.c_void_p)]

NEEDLE = (sys.argv[1] if len(sys.argv) > 1 else "").lower()

d = x11.XOpenDisplay((os.environ.get("DISPLAY") or ":0").encode())
if not d:
    print("NODISPLAY", file=sys.stderr)
    sys.exit(1)
root = x11.XDefaultRootWindow(d)
A_ID = x11.XInternAtom(d, b"_SUGAR_ACTIVITY_ID", 0)
A_BUNDLE = x11.XInternAtom(d, b"_SUGAR_BUNDLE_ID", 0)
A_WTYPE = x11.XInternAtom(d, b"_SUGAR_WINDOW_TYPE", 0)
A_CLASS = x11.XInternAtom(d, b"WM_CLASS", 0)
A_NAME = x11.XInternAtom(d, b"_NET_WM_NAME", 0)


def prop(w, atom):
    rt, rf = ctypes.c_int(), ctypes.c_int()
    nr, br = ctypes.c_ulong(), ctypes.c_ulong()
    data = ctypes.c_void_p()
    if x11.XGetWindowProperty(d, w, atom, 0, 4096, 0, 0,
                              ctypes.byref(rt), ctypes.byref(rf),
                              ctypes.byref(nr), ctypes.byref(br),
                              ctypes.byref(data)):
        return ""
    if rt.value == 0 or not data or nr.value == 0:
        if data:
            x11.XFree(data)
        return ""
    val = ctypes.string_at(data, nr.value * max(1, rf.value // 8))
    x11.XFree(data)
    return val.decode("utf-8", "replace").replace("\0", "").strip()


def walk(w, out):
    out.append(w)
    rr, pr = ctypes.c_void_p(), ctypes.c_void_p()
    ch = ctypes.POINTER(ctypes.c_ulong)()
    n = ctypes.c_uint()
    if x11.XQueryTree(d, w, ctypes.byref(rr), ctypes.byref(pr),
                      ctypes.byref(ch), ctypes.byref(n)):
        for i in range(n.value):
            walk(ch[i], out)
        x11.XFree(ch)


ws = []
walk(root, ws)
count = 0
for w in ws:
    if w == root:
        continue
    aid = prop(w, A_ID)
    bundle = prop(w, A_BUNDLE)
    wtype = prop(w, A_WTYPE)
    cls = prop(w, A_CLASS)
    name = prop(w, A_NAME)
    blob = (" ".join([aid, bundle, cls, name])).lower()
    if NEEDLE and NEEDLE not in blob:
        continue
    count += 1
    print("WIN %x aid=%s bundle=%s wtype=%s cls=%s name=%s"
          % (w, aid, bundle, wtype, cls, name))
print("COUNT %d" % count)
