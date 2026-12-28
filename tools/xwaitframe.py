#!/usr/bin/env python
# xwaitframe.py - the moment the Sugar frame window (Home) is mapped, on the card's clock (K44).
#
# usage: xwaitframe.py [timeout_s]        (default 300; run on the card, DISPLAY=:0)
#   prints: FRAME <uptime_s> <epoch> <window_id_hex>   exit 0
#           TIMEOUT                                    exit 2
#           FAIL: ...                                  exit 1
#
# <uptime_s> is /proc/uptime's clock at the frame's discovery: seconds from kernel start.
# Why not the camera: the bench camera went blind 2026-12-28 (black frames, lens covered or
# misaimed - physical, not remote-fixable), so K44's time-to-Home is measured on the card
# itself. Run it over SSH the moment dropbear is up: dropbear (S50) starts before the Sugar
# session (S90), so the detector is watching before the frame maps. The frame window is the
# first window of the jarabe.main process that is at least 800x600 (the shell's other windows
# are 1-200 px helpers; activity windows are smaller and open later).
# Polls every 0.15 s (the xwaitwin.py pattern); costs the one CPU almost nothing.
import ctypes, glob, os, sys, time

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
x11.XGetGeometry.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
    ctypes.POINTER(ctypes.c_void_p), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_uint),
    ctypes.POINTER(ctypes.c_uint), ctypes.POINTER(ctypes.c_uint),
    ctypes.POINTER(ctypes.c_uint)]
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

def jarabe_pid():
    for p in glob.glob("/proc/[0-9]*/cmdline"):
        try:
            c = open(p, "rb").read().decode("utf-8", "replace")
        except OSError:
            continue
        if "jarabe.main" in c:
            return int(p.split("/")[2])
    return None

def uptime():
    return float(open("/proc/uptime").read().split()[0])

def main():
    timeout = float(sys.argv[1]) if len(sys.argv) > 1 else 300.0
    d = x11.XOpenDisplay(os.environ.get("DISPLAY", ":0").encode())
    if not d:
        print("FAIL: XOpenDisplay(:0) NULL"); sys.exit(1)
    root = x11.XDefaultRootWindow(d)
    a_pid = x11.XInternAtom(d, b"_NET_WM_PID", 0)
    t0 = time.time()
    while time.time() - t0 < timeout:
        pid = jarabe_pid()
        if pid:
            wins = []
            walk(d, root, 0, wins)
            for w in wins:
                p = prop(d, w, a_pid)
                if not p or int.from_bytes(p, "little") != pid:
                    continue
                x = ctypes.c_int(); y = ctypes.c_int()
                bw = ctypes.c_uint(); dep = ctypes.c_uint()
                wdt = ctypes.c_uint(); hgt = ctypes.c_uint()
                if not x11.XGetGeometry(d, w, ctypes.byref(ctypes.c_void_p()),
                        ctypes.byref(x), ctypes.byref(y), ctypes.byref(wdt),
                        ctypes.byref(hgt), ctypes.byref(bw), ctypes.byref(dep)):
                    continue
                if wdt.value >= 800 and hgt.value >= 600:
                    print("FRAME %.3f %.3f %x" % (uptime(), time.time(), w))
                    sys.exit(0)
        time.sleep(0.15)
    print("TIMEOUT")
    sys.exit(2)

main()