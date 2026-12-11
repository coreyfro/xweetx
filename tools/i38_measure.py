#!/usr/bin/env python
# i38_measure.py - Instruction 38 lean launch measurement for ONE activity.
# Clicks the icon via XTEST, measures click->FOUND (5a) and click->viewable (5b)
# by walking the window tree (XQueryTree + XGetWindowProperty only -- NO GetImage,
# no capture loop, no HTTP server), then takes ONE xwd -root 10s after viewable.
# Prints timings for the report.  Python 2.7 (card OS has no python3).
# usage: i38_measure.py <bundle> <icon_x> <icon_y> <shot_path> [timeout_s] [poll_s]
import ctypes, sys, time, struct, subprocess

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
x11.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]
_UB = ctypes.POINTER(ctypes.c_ubyte)
_XErrProc = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p)
def _ignore_xerr(_d, _e):
    return 0
_xerr_cb = _XErrProc(_ignore_xerr)

# XTEST (setup copied from xo-xtest.py, which is proven on this card)
xtst = ctypes.CDLL("libXtst.so.6")
xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int,
    ctypes.c_int, ctypes.c_int, ctypes.c_ulong]
xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
    ctypes.c_int, ctypes.c_ulong]

class XWindowAttributes(ctypes.Structure):
    # Xlib order (i386), sizeof = 92.  Same layout as xwdump.py (fixed per
    # architect note e7b25d4); map_state is the field we read for viewable.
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

def prop(d, wid, atom):
    # XO's Xorg returns 0 from XGetWindowProperty even on success, so the
    # Status return is not checked; actual_type_return == 0 means "no such prop".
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

def walk(d, wid, depth, out):
    if depth > 12: return
    root = ctypes.c_ulong(); parent = ctypes.c_ulong()
    kids = ctypes.POINTER(ctypes.c_ulong)(); n = ctypes.c_uint()
    if not x11.XQueryTree(d, wid, ctypes.byref(root), ctypes.byref(parent),
            ctypes.byref(kids), ctypes.byref(n)):
        return
    for i in range(n.value):
        k = kids[i]
        out.append(k)
        walk(d, k, depth + 1, out)
    if kids: x11.XFree(kids)

def bundle_windows(d, root, a_bun, a_wt, bundle):
    """Window ids whose _SUGAR_BUNDLE_ID == bundle, excluding launcher windows."""
    wins = []; walk(d, root, 0, wins)
    res = set()
    for w in wins:
        pb = prop(d, w, a_bun)
        if not pb or clean(pb[0]) != bundle:
            continue
        pw = prop(d, w, a_wt)
        if pw and clean(pw[0]) == "launcher":
            continue
        res.add(w)
    return res

def mstate(d, w):
    attrs = XWindowAttributes()
    if x11.XGetWindowAttributes(d, w, ctypes.byref(attrs)) == 0:
        return None
    return attrs.map_state   # 0 unmapped, 1 visible, 2 viewable

def main():
    bundle = sys.argv[1]
    ix = int(sys.argv[2]); iy = int(sys.argv[3])
    shot = sys.argv[4]
    timeout = float(sys.argv[5]) if len(sys.argv) > 5 else 150.0
    poll = float(sys.argv[6]) if len(sys.argv) > 6 else 0.25

    d = x11.XOpenDisplay(b":0")
    if not d:
        print("FAIL XOpenDisplay(:0)"); sys.exit(1)
    x11.XSetErrorHandler(_xerr_cb)
    root = x11.XDefaultRootWindow(d)
    a_bun = x11.XInternAtom(d, b"_SUGAR_BUNDLE_ID", 0)
    a_wt = x11.XInternAtom(d, b"_SUGAR_WINDOW_TYPE", 0)

    base = bundle_windows(d, root, a_bun, a_wt, bundle)
    if base:
        print("NOTE baseline windows with bundle: %d" % len(base))

    # click the icon (in-process XTEST, delay 0, sync so t_click is real)
    xtst.XTestFakeMotionEvent(d, -1, ix, iy, 0)
    x11.XSync(d, 0)
    xtst.XTestFakeButtonEvent(d, 1, 1, 0)   # press
    xtst.XTestFakeButtonEvent(d, 1, 0, 0)   # release
    x11.XSync(d, 0)
    t_click = time.time()
    print("CLICK %.3f at (%d,%d)" % (t_click, ix, iy)); sys.stdout.flush()

    t_found = None; wid = None; t_view = None
    while time.time() - t_click < timeout:
        new = bundle_windows(d, root, a_bun, a_wt, bundle) - base
        if new:
            if t_found is None:
                t_found = time.time(); wid = sorted(new)[0]
                print("FOUND %.3f 0x%08x" % (t_found, wid)); sys.stdout.flush()
            for w in sorted(new):
                if mstate(d, w) == 2:
                    t_view = time.time()
                    print("VIEWABLE %.3f 0x%08x" % (t_view, w)); sys.stdout.flush()
                    break
        if t_view is not None:
            break
        time.sleep(poll)

    if t_found is None or t_view is None:
        print("TIMEOUT found=%r view=%r" % (t_found, t_view)); sys.exit(2)

    # one screenshot 10s after viewable (vision check that it drew)
    rem = 10.0 - (time.time() - t_view)
    if rem > 0:
        time.sleep(rem)
    rc = subprocess.call(["xwd", "-root", "-display", ":0", "-silent", "-out", shot])
    print("SHOT rc=%d %s" % (rc, shot))
    print("RESULT 5A %.3f 5B %.3f" % (t_found - t_click, t_view - t_click))

if __name__ == "__main__":
    main()