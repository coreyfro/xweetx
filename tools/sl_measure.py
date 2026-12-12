#!/usr/bin/env python
# sl_measure.py - UNTESTED DRAFT (written 2026-12-12 ~05:45 UTC for the A-2
# re-measure; deploy to the card and test on boot 1 before trusting).
# sugar-launch 5a/5b measurement for OUR stacks, running ON THE CARD
# (python2.7 + libX11). Adapted from xwaitwin.py's proven scaffold.
#
# usage: sl_measure.py BUNDLE TIMEOUT [DBUS_ADDR] [SUGAR_VERSION] [SV_BUNDLE_VER]
#   BUNDLE      e.g. org.laptop.Calculate
#   DBUS_ADDR   session bus address (from the sugar-session /proc/PID/environ)
#   SUGAR_VERSION / SV_BUNDLE_VER: defaults unknown-0 (m2-sl.sh lesson: Paint
#     telemetry may need a real version; pass what the tree reports)
#
# Definitions (documented for auditability, per A-2's report requirement):
#   5a = t0 (exec of sugar-launch, pre-su) -> FIRST window carrying
#        _SUGAR_BUNDLE_ID == BUNDLE that was not in the pre-launch baseline
#        (placeholder windows count -- matches stock1311 practice)
#   5b = -> first window with _SUGAR_ACTIVITY_ID (not _SUGAR_WINDOW_TYPE=launcher)
#        AND XIsViewable() true, outside the pre-launch baseline
#   Launch runs via `su olpc -c` with injected env (m2-sl.sh v4 pattern:
#     DISPLAY=:0, DBUS addr, SUGAR_BUNDLE_ID/VERSION, SUGAR_VERSION).
# Prints: T0/T5A/T5B epoch lines + deltas; PARTIAL/TIMEOUT otherwise. Exit 0
# only when BOTH found.
import ctypes, os, subprocess, sys, time

x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XDefaultRootWindow.restype = ctypes.c_void_p
x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x11.XQueryTree.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
    ctypes.POINTER(ctypes.c_void_p), ctypes.POINTER(ctypes.c_void_p),
    ctypes.POINTER(ctypes.POINTER(ctypes.c_void_p)), ctypes.POINTER(ctypes.c_uint)]
x11.XInternAtom.restype = ctypes.c_ulong
x11.XInternAtom.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_int]
x11.XGetWindowProperty.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_ulong,
    ctypes.c_ulong, ctypes.c_ulong, ctypes.c_int, ctypes.c_ulong,
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.POINTER(ctypes.c_ubyte))]
x11.XFree.argtypes = [ctypes.c_void_p]
x11.XIsViewable.restype = ctypes.c_int
x11.XIsViewable.argtypes = [ctypes.c_void_p, ctypes.c_void_p]
_KIDS = ctypes.POINTER(ctypes.c_void_p)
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

def main():
    if len(sys.argv) < 3:
        print("usage: sl_measure.py BUNDLE TIMEOUT [DBUS_ADDR] [SUGAR_VERSION] [SV_BUNDLE_VER]"); sys.exit(1)
    bundle = sys.argv[1]; timeout = float(sys.argv[2])
    dbus_addr = sys.argv[3] if len(sys.argv) > 3 else ""
    sv = sys.argv[4] if len(sys.argv) > 4 else "unknown"
    sbv = sys.argv[5] if len(sys.argv) > 5 else "0"
    d = x11.XOpenDisplay(b":0")
    if not d: print("FAIL: XOpenDisplay(:0) NULL"); sys.exit(1)
    root = x11.XDefaultRootWindow(d)
    a_act = x11.XInternAtom(b"_SUGAR_ACTIVITY_ID", 0)
    a_bun = x11.XInternAtom(b"_SUGAR_BUNDLE_ID", 0)
    a_wt  = x11.XInternAtom(b"_SUGAR_WINDOW_TYPE", 0)
    def scan():
        wins = []; walk(d, root, 0, wins)
        bun, act = set(), set()
        for w in wins:
            if clean(prop(d, w, a_bun)) == bundle: bun.add(w)
            if prop(d, w, a_act) and clean(prop(d, w, a_wt)) != "launcher": act.add(w)
        return bun, act
    base_b, base_a = scan()
    # launch (su olpc, injected env; t0 pre-su ~ su overhead, negligible)
    cmd = ("DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=%s SUGAR_VERSION='%s' "
           "SUGAR_BUNDLE_ID=%s SUGAR_BUNDLE_VERSION=%s exec /usr/bin/sugar-launch %s"
           % (dbus_addr, sv, bundle, sbv, bundle))
    t0 = time.time()
    subprocess.Popen(["su", "olpc", "-c", cmd],
                     stdout=open("/dev/null", "w"), stderr=open("/dev/null", "w"),
                     stdin=open("/dev/null", "r"))
    t5a = t5b = None
    while time.time() - t0 < timeout:
        wins = []; walk(d, root, 0, wins)
        for w in wins:
            if t5a is None and w not in base_b and clean(prop(d, w, a_bun)) == bundle:
                t5a = time.time()
                print("T5A %.3f %x" % (t5a, w))
            if t5b is None and w not in base_a and prop(d, w, a_act) \
               and clean(prop(d, w, a_wt)) != "launcher" and x11.XIsViewable(d, w):
                t5b = time.time()
                print("T5B %.3f %x" % (t5b, w))
        if t5a and t5b:
            print("RESULT %s 5a=%.3f 5b=%.3f" % (bundle, t5a - t0, t5b - t0)); sys.exit(0)
        time.sleep(0.15)
    print("RESULT %s PARTIAL 5a=%s 5b=%s TIMEOUT after %.0fs"
          % (bundle, ("%.3f" % (t5a - t0)) if t5a else "none",
             ("%.3f" % (t5b - t0)) if t5b else "none", timeout))
    sys.exit(2)

main()