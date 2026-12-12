#!/usr/bin/env python
# sl_stop.py - UNTESTED DRAFT (written 2026-12-12 ~05:45 UTC for A-2; deploy
# to the card and test before trusting). Gracefully stop a launched activity:
# send WM_DELETE_WINDOW client messages to its window(s) (Journal-saving close,
# the programmatic equivalent of Instruction 38's toolbar Stop -- whose hard-
# coded coords are unusable at 1200x900 fbdev), then verify the window is gone.
# Fallback: SIGTERM the window's _NET_WM_PID (recorded as KILLED).
#
# usage: sl_stop.py BUNDLE [wait_s]
# Prints: STOPPED <epoch> | KILLED <epoch> <pid> | NOWIN | FAIL <reason>
# i386 quirk honored (xolaunch lesson): _NET_WM_PID items are 4 bytes here.
import ctypes, os, signal, struct, sys, time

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
x11.XSendEvent.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_int,
    ctypes.c_ulong, ctypes.c_void_p]
# Ignore X errors (window destroyed mid-wait must not abort) -- i38_measure.py's pattern.
_XErrProc = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p)
def _ignore_xerr(_d, _e):
    return 0
_xerr_cb = _XErrProc(_ignore_xerr)
_KIDS = ctypes.POINTER(ctypes.c_void_p)
_UB = ctypes.POINTER(ctypes.c_ubyte)
WM_DELETE_WINDOW = None  # set in main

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

def send_wm_delete(d, w, del_atom):
    """Build a ClientMessage (type 33) with WM_DELETE_WINDOW on i386 (4-byte
    longs): common header 16B, window@16, message_type@20, format@24, data@28."""
    buf = bytearray(128)
    struct.pack_into("<i", buf, 0, 33)          # type = ClientMessage
    struct.pack_into("<i", buf, 16, w & 0xFFFFFFFF)   # window
    struct.pack_into("<i", buf, 20, int(del_atom) & 0xFFFFFFFF)  # message_type
    struct.pack_into("<i", buf, 24, 32)         # format
    struct.pack_into("<i", buf, 28, 0)          # data.l[0] = CurrentTime
    raw = (ctypes.c_ubyte * len(buf))()
    ctypes.memmove(raw, bytes(buf), len(buf))
    x11.XSendEvent(d, ctypes.c_void_p(w), 0, 0, ctypes.cast(raw, ctypes.c_void_p))

def main():
    global WM_DELETE_WINDOW
    if len(sys.argv) < 2:
        print("usage: sl_stop.py BUNDLE [wait_s]"); sys.exit(1)
    bundle = sys.argv[1]
    wait = float(sys.argv[2]) if len(sys.argv) > 2 else 30.0
    d = x11.XOpenDisplay(b":0")
    if not d: print("FAIL XOpenDisplay NULL"); sys.exit(1)
    x11.XSetErrorHandler(_xerr_cb)
    root = x11.XDefaultRootWindow(d)
    WM_DELETE_WINDOW = x11.XInternAtom(d, b"WM_DELETE_WINDOW", 0)
    a_bun = x11.XInternAtom(d, b"_SUGAR_BUNDLE_ID", 0)
    a_act = x11.XInternAtom(d, b"_SUGAR_ACTIVITY_ID", 0)
    a_wt  = x11.XInternAtom(d, b"_SUGAR_WINDOW_TYPE", 0)
    a_pid = x11.XInternAtom(d, b"_NET_WM_PID", 0)
    def targets():
        wins = []; walk(d, root, 0, wins)
        out = []
        for w in wins:
            if clean(prop(d, w, a_bun)) == bundle:
                out.append(w)
        # prefer real activity windows over launcher placeholders
        real = [w for w in out if prop(d, w, a_act) and clean(prop(d, w, a_wt)) != "launcher"]
        return real if real else out
    tg = targets()
    if not tg:
        print("NOWIN"); sys.exit(3)
    for w in tg:
        send_wm_delete(d, w, WM_DELETE_WINDOW)
    deadline = time.time() + wait
    while time.time() < deadline:
        time.sleep(0.5)
        if not targets():
            print("STOPPED %.3f" % time.time()); sys.exit(0)
    # fallback: SIGTERM the activity pid(s) (i386: 4-byte items)
    pids = set()
    for w in targets():
        raw = prop(d, w, a_pid)
        if raw:
            for i in range(0, len(raw) - 3, 4):
                pids.add(struct.unpack("<I", raw[i:i+4])[0])
    if not pids:
        print("FAIL windows survived WM_DELETE and no _NET_WM_PID found"); sys.exit(4)
    for p in pids:
        try: os.kill(p, signal.SIGTERM)
        except OSError as e: print("kill %d: %s" % (p, e))
    deadline = time.time() + 10
    while time.time() < deadline:
        time.sleep(0.5)
        if not targets():
            print("KILLED %.3f %s" % (time.time(), sorted(pids))); sys.exit(0)
    print("FAIL windows survived WM_DELETE and SIGTERM"); sys.exit(4)

main()