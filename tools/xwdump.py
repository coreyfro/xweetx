#!/usr/bin/env python
# xwdump.py - diagnostic: dump the X window tree with geometry, map state and
# Sugar properties, to see what happens to an activity window during launch.
# usage: xwdump.py [bundle_substring]
#   prints one line per window, parents before children (bottom-to-top stacking):
#   <depth> <stack_idx> <wid_hex> abs=(x,y) <w>x<h> map=<state> pid=<p> bun=<b> name=<n>
#
# XWindowAttributes layout per Xlib (i386), fixed 2026-12-11 per architect note
# (e7b25d4): the previous struct was too short, so XGetWindowAttributes wrote
# past the buffer (segfault) and map_state was read from the wrong place.
# Window ids are passed as c_ulong (XID = unsigned long).
import ctypes, sys, struct

x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XDefaultRootWindow.restype = ctypes.c_ulong
x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x11.XQueryTree.argtypes = [ctypes.c_void_p, ctypes.c_ulong,
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.POINTER(ctypes.c_ulong)), ctypes.POINTER(ctypes.c_uint)]
x11.XInternAtom.restype = ctypes.c_ulong
x11.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
x11.XGetWindowProperty.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_ulong,
    ctypes.c_ulong, ctypes.c_ulong, ctypes.c_int, ctypes.c_ulong,
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.POINTER(ctypes.c_ubyte))]
x11.XFree.argtypes = [ctypes.c_void_p]
_UB = ctypes.POINTER(ctypes.c_ubyte)
_XErrProc = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p)
def _ignore_xerr(_d, _e):
    return 0
_xerr_cb = _XErrProc(_ignore_xerr)

class XWindowAttributes(ctypes.Structure):
    # Xlib order (i386): 6 ints; visual ptr; root ulong; class, bit_gravity,
    # win_gravity, backing_store ints; backing_planes, backing_pixel ulongs;
    # save_under int; colormap ulong; map_installed, map_state ints;
    # all_event_masks, your_event_mask, do_not_propagate_mask longs;
    # override_redirect int; screen ptr.  sizeof = 92 on i386.
    _fields_ = [
        ("x", ctypes.c_int), ("y", ctypes.c_int),
        ("width", ctypes.c_int), ("height", ctypes.c_int),
        ("border_width", ctypes.c_int), ("depth", ctypes.c_int),
        ("visual", ctypes.c_void_p),
        ("root", ctypes.c_ulong),
        ("class", ctypes.c_int),
        ("bit_gravity", ctypes.c_int),
        ("win_gravity", ctypes.c_int),
        ("backing_store", ctypes.c_int),
        ("backing_planes", ctypes.c_ulong),
        ("backing_pixel", ctypes.c_ulong),
        ("save_under", ctypes.c_int),
        ("colormap", ctypes.c_ulong),
        ("map_installed", ctypes.c_int),
        ("map_state", ctypes.c_int),
        ("all_event_masks", ctypes.c_long),
        ("your_event_mask", ctypes.c_long),
        ("do_not_propagate_mask", ctypes.c_long),
        ("override_redirect", ctypes.c_int),
        ("screen", ctypes.c_void_p),
    ]
x11.XGetWindowAttributes.argtypes = [ctypes.c_void_p, ctypes.c_ulong,
    ctypes.POINTER(XWindowAttributes)]
x11.XGetWindowAttributes.restype = ctypes.c_int

MAPS = {0: "unmapped", 1: "visible", 2: "viewable"}

def prop(d, wid, atom):
    # NOTE: on the XO's Xorg, XGetWindowProperty returned 0 even on success
    # (measured 2026-12-11: rc=0 with type=0x1f/nitems=26 on a window that HAS
    # the property).  So the Status return is not checked; actual_type_return
    # (t.value == 0 => no such property) is the reliable signal.
    t = ctypes.c_ulong(); f = ctypes.c_int(); n = ctypes.c_ulong()
    ba = ctypes.c_ulong(); p = _UB()
    x11.XGetWindowProperty(d, wid, atom, 0, 4096, 0, 0,
            ctypes.byref(t), ctypes.byref(f), ctypes.byref(n),
            ctypes.byref(ba), ctypes.byref(p))
    if t.value == 0:
        if p: x11.XFree(p)
        return None
    sz = n.value * max(1, f.value // 8)
    val = ctypes.string_at(p, sz) if p else b""
    x11.XFree(p)
    return (val, f.value, n.value)

def clean(b):
    if not b: return ""
    return b.decode("utf-8", "replace").strip("\x00 \n\r")

def get_pid(d, wid, a_pid):
    p = prop(d, wid, a_pid)
    if p and len(p[0]) >= 4:
        return struct.unpack("<I", p[0][:4])[0]   # CARDINAL = 4 bytes/item on i386
    return None

def dump(d, wid, depth, ax, ay, stack0, filt, a_bun, a_pid, a_name):
    attrs = XWindowAttributes()
    # XGetWindowAttributes returns non-zero on SUCCESS, 0 on failure.
    if x11.XGetWindowAttributes(d, wid, ctypes.byref(attrs)) == 0:
        return
    bun = ""
    pb = prop(d, wid, a_bun)
    if pb: bun = clean(pb[0])
    pid = get_pid(d, wid, a_pid)
    name = ""
    pn = prop(d, wid, a_name)
    if pn: name = clean(pn[0])
    if not filt or filt in bun or filt in name:
        print("%d %d 0x%08x abs=(%d,%d) %dx%d map=%s pid=%s bun=%s name=%s" % (
            depth, stack0, wid, ax + attrs.x, ay + attrs.y,
            attrs.width, attrs.height, MAPS.get(attrs.map_state, attrs.map_state),
            pid, bun, name[:40]))
    # children: bottom-to-top stacking order; child x,y are relative to us
    root = ctypes.c_ulong(); parent = ctypes.c_ulong()
    kids = ctypes.POINTER(ctypes.c_ulong)(); n = ctypes.c_uint()
    if not x11.XQueryTree(d, wid, ctypes.byref(root), ctypes.byref(parent),
            ctypes.byref(kids), ctypes.byref(n)):
        return
    cx = ax + attrs.x; cy = ay + attrs.y
    for i in range(n.value):
        dump(d, kids[i], depth + 1, cx, cy, i, filt, a_bun, a_pid, a_name)
    if kids: x11.XFree(kids)

def main():
    filt = sys.argv[1] if len(sys.argv) > 1 else None
    d = x11.XOpenDisplay(b":0")
    if not d:
        print("FAIL XOpenDisplay(:0)"); sys.exit(1)
    x11.XSetErrorHandler(_xerr_cb)
    root = x11.XDefaultRootWindow(d)
    a_bun = x11.XInternAtom(d, b"_SUGAR_BUNDLE_ID", 0)
    a_pid = x11.XInternAtom(d, b"_NET_WM_PID", 0)
    a_name = x11.XInternAtom(d, b"WM_NAME", 0)
    dump(d, root, 0, 0, 0, 0, filt, a_bun, a_pid, a_name)

main()