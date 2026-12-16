#!/usr/bin/env python
# xwaitwin.py - wait for a Sugar activity window on :0. Host-side (card OS python2.7
# has libX11; the chroot's long-running processes would trip xo-sugar-chroot's
# all_pids check). Polls every window (recursive: metacity reparents) for
# _SUGAR_ACTIVITY_ID, skipping _SUGAR_WINDOW_TYPE=launcher (the launch screen).
# usage: xwaitwin.py [timeout_s]        (default 180)
# prints: FOUND <epoch> <window_id_hex> <bundle_id> <activity_id>   (exit 0)
#         TIMEOUT                                                     (exit 2)
import ctypes, os, sys, time

x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XDefaultRootWindow.restype = ctypes.c_void_p
x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x11.XQueryTree.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
    ctypes.POINTER(ctypes.c_void_p), ctypes.POINTER(ctypes.c_void_p),
    ctypes.POINTER(ctypes.POINTER(ctypes.c_void_p)), ctypes.POINTER(ctypes.c_uint)]
x11.XInternAtom.restype = ctypes.c_ulong
x11.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
x11.XGetWindowProperty.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_ulong,
    ctypes.c_ulong, ctypes.c_ulong, ctypes.c_int, ctypes.c_ulong,
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.POINTER(ctypes.c_ubyte))]
x11.XFree.argtypes = [ctypes.c_void_p]
_KIDS = ctypes.POINTER(ctypes.c_void_p)   # hoisted: py2.7 quirk on in-function POINTER()
_UB = ctypes.POINTER(ctypes.c_ubyte)

def prop(d, wid, atom):
    t = ctypes.c_ulong(); f = ctypes.c_int(); n = ctypes.c_ulong(); ba = ctypes.c_ulong()
    p = _UB()
    if x11.XGetWindowProperty(d, wid, atom, 0, 4096, 0, 0,
            ctypes.byref(t), ctypes.byref(f), ctypes.byref(n),
            ctypes.byref(ba), ctypes.byref(p)) != 0:
        return None
    if t.value == 0:
        if p: x11.XFree(p)
        return None
    val = ctypes.string_at(p, n.value * max(1, f.value // 8)) if p else b""
    x11.XFree(p)
    return val

def clean(b):
    return (b or b"").decode("utf-8", "replace").strip("\x00 \n\r")

def walk(d, wid, depth, out):
    if depth > 8: return
    root = ctypes.c_void_p(); parent = ctypes.c_void_p(); kids = _KIDS(); n = ctypes.c_uint()
    if not x11.XQueryTree(d, wid, ctypes.byref(root), ctypes.byref(parent), ctypes.byref(kids), ctypes.byref(n)):
        return
    for i in range(n.value):
        k = kids[i]
        out.append(k)
        walk(d, k, depth + 1, out)
    if kids: x11.XFree(kids)

def act_windows(d, root, a_act, a_wt):
    """Current non-launcher activity windows (the shell's hidden Journal window counts)."""
    out = set()
    wins = []
    walk(d, root, 0, wins)
    for w in wins:
        if prop(d, w, a_act) and clean(prop(d, w, a_wt)) != "launcher":
            out.add(w)
    return out

def main():
    timeout = float(sys.argv[1]) if len(sys.argv) > 1 else 180.0
    _d = os.environ.get("DISPLAY", ":0")   # card default; VM runs point DISPLAY at the Xvfb
    d = x11.XOpenDisplay(_d if isinstance(_d, bytes) else _d.encode())
    if not d:
        print("FAIL: XOpenDisplay(:0) NULL"); sys.exit(1)
    root = x11.XDefaultRootWindow(d)
    a_act = x11.XInternAtom(d, b"_SUGAR_ACTIVITY_ID", 0)
    a_bun = x11.XInternAtom(d, b"_SUGAR_BUNDLE_ID", 0)
    a_wt  = x11.XInternAtom(d, b"_SUGAR_WINDOW_TYPE", 0)
    # Baseline the windows already present: the shell's hidden Journal window also
    # carries _SUGAR_ACTIVITY_ID, so "any activity window" would fire instantly.
    # We wait for a NEW one = the activity we launched or resumed.
    base = act_windows(d, root, a_act, a_wt)
    t0 = time.time()
    while time.time() - t0 < timeout:
        wins = []
        walk(d, root, 0, wins)
        for w in wins:
            if w in base: continue
            act = prop(d, w, a_act)
            if not act: continue
            if clean(prop(d, w, a_wt)) == "launcher": continue
            print("FOUND %.3f %x %s %s" % (time.time(), w, clean(prop(d, w, a_bun)), clean(act)))
            sys.exit(0)
        time.sleep(0.15)
    print("TIMEOUT")
    sys.exit(2)

main()