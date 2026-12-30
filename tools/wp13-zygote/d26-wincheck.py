#!/usr/bin/env python3
"""d26-wincheck.py -- X window queries for the D26 VM proof (guest-side).

ctypes + libX11 only: the guest image has no xwininfo, and the D26 proof
body (d26-vm-inner.sh) needs the same window-id snapshots the 2026-12-16
proof took with `xwininfo -root -tree` on the desk. Same plumbing as
tools/xlaunchtime.py / tools/xwaitwin.py (proven inside the guest on
2026-12-29 with the D100 rehearsal).

usage: d26-wincheck.py ids           every window id in the tree, hex, one per line
       d26-wincheck.py tree          one line per window: id  aid  wtype  name
       d26-wincheck.py props <id>    the _SUGAR_* + name properties of one window
                                     (id in hex, 0x… or plain)

Run as the session user; DISPLAY/XAUTHORITY come from the environment (the
captured session.env). The _SUGAR_ACTIVITY_ID / _SUGAR_WINDOW_TYPE reads are
EVIDENCE here -- the proof's WINDOW/WGONE markers diff the id snapshots, the
same contract the 2026-12-16 proof used. Exit 0 on success, 1 on no display.
"""
import ctypes
import os
import sys

x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XDefaultRootWindow.restype = ctypes.c_ulong
x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x11.XQueryTree.restype = ctypes.c_int
x11.XQueryTree.argtypes = [ctypes.c_void_p, ctypes.c_ulong,
                           ctypes.POINTER(ctypes.c_ulong),
                           ctypes.POINTER(ctypes.c_ulong),
                           ctypes.POINTER(ctypes.POINTER(ctypes.c_void_p)),
                           ctypes.POINTER(ctypes.c_uint)]
x11.XInternAtom.restype = ctypes.c_ulong
x11.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
x11.XGetWindowProperty.restype = ctypes.c_int
x11.XGetWindowProperty.argtypes = [
    ctypes.c_void_p, ctypes.c_ulong, ctypes.c_ulong,   # display, window, property
    ctypes.c_ulong,                                    # type (0 = ANY)
    ctypes.c_ulong, ctypes.c_ulong, ctypes.c_int,      # offset, length, delete
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.POINTER(ctypes.c_ubyte))]
x11.XFree.argtypes = [ctypes.c_void_p]
x11.XFetchName.restype = ctypes.c_int
x11.XFetchName.argtypes = [ctypes.c_void_p, ctypes.c_ulong,
                           ctypes.POINTER(ctypes.c_char_p)]


def prop(d, wid, atom):
    """String property value, or None. Reads the whole property (offset 0)."""
    t = ctypes.c_ulong()
    f = ctypes.c_int()
    n = ctypes.c_ulong()
    ba = ctypes.c_ulong()
    p = ctypes.POINTER(ctypes.c_ubyte)()
    if x11.XGetWindowProperty(d, wid, atom, 0, 0, 4096, 0,
                              ctypes.byref(t), ctypes.byref(f), ctypes.byref(n),
                              ctypes.byref(ba), ctypes.byref(p)) != 0:
        return None
    val = None
    if t.value != 0 and f.value == 8 and p:
        val = ctypes.string_at(p, n.value).decode("utf-8", "replace")
    if p:
        x11.XFree(p)
    return (val or "").strip("\x00 \n\r") or None


def walk(d, wid, depth, out):
    """Every window below wid (depth-capped; metacity reparents)."""
    if depth > 8:
        return
    root = ctypes.c_ulong()
    parent = ctypes.c_ulong()
    kids = ctypes.POINTER(ctypes.c_void_p)()
    n = ctypes.c_uint()
    if not x11.XQueryTree(d, wid, ctypes.byref(root), ctypes.byref(parent),
                          ctypes.byref(kids), ctypes.byref(n)):
        return
    for i in range(n.value):
        kid = kids[i]
        if kid:
            out.append(int(kid))
            walk(d, kid, depth + 1, out)
    if kids:
        x11.XFree(kids)


def main():
    if len(sys.argv) < 2 or sys.argv[1] not in ("ids", "tree", "props"):
        print(__doc__.strip().splitlines()[5])
        return 1
    d = x11.XOpenDisplay(None)
    if not d:
        print("no display: %r" % os.environ.get("DISPLAY"), file=sys.stderr)
        return 1
    a_act = x11.XInternAtom(d, b"_SUGAR_ACTIVITY_ID", 0)
    a_typ = x11.XInternAtom(d, b"_SUGAR_WINDOW_TYPE", 0)
    root = x11.XDefaultRootWindow(d)
    wins = []
    walk(d, root, 0, wins)

    if sys.argv[1] == "ids":
        for w in wins:
            print("%x" % w)
        return 0

    def line(w):
        aid = prop(d, w, a_act) or "-"
        wtype = prop(d, w, a_typ) or "-"
        name = b""
        if x11.XFetchName(d, w, ctypes.byref(name)) and name:
            nm = name.value.decode("utf-8", "replace").replace("\n", " ")
        else:
            nm = ""
        return "%x  aid=%s  wtype=%s  name=%s" % (w, aid, wtype, nm)

    if sys.argv[1] == "tree":
        for w in wins:
            print(line(w))
        return 0

    # props <id>  (hex, with or without the 0x prefix)
    wid = int(sys.argv[2], 16)
    print(line(wid))
    return 0


if __name__ == "__main__":
    sys.exit(main())