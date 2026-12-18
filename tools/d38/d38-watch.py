#!/usr/bin/env python3
"""d35-watch.py — D35: X window event logger for the boot-to-Home timing.

Runs in the vxo guest as root; watches the session display (the host Xvfb
through the socat bridge, e.g. DISPLAY=10.0.2.2:17). Polls the window tree
every 0.2 s and logs every NEW viewable window and every unmap/destroy with
the guest clock (/proc/uptime + epoch), window id, title, class, owning pid
and the Sugar properties — so "jarabe first frame" and "home view" moments
land on the same timeline as the rcS D35T markers.

Design lessons baked in (boots 1-2 post-mortem):
  * Xlib's DEFAULT error handler calls exit() on BadWindow — windows ARE
    destroyed between polls while Sugar starts, so an ignore-all error
    handler is installed FIRST (boot 2: watcher died silently).
  * XWindowAttributes' layout is NOT portable (64-bit host vs 32-bit guest,
    and the field list varies) — instead of a guessed ctypes.Structure, the
    map_state offset is CALIBRATED at startup: two test windows (one mapped,
    one not) are diffed and the single differing word is map_state (proven
    on Xvfb: exactly one word differs, 2 vs 0). Boot 3.
  * stdout must NOT be redirected to the winlog file: log() appends to
    WINLOG itself (boot 1 double-wrote every line).

Window-property code adapted from tools/o12-session/py/win_count.py
(proven on card + VM; keeps the A-93 12-arg XGetWindowProperty call).

usage: d35-watch.py [seconds]     (default: run forever)
output: WINLOG file (D35_WINLOG, default /tmp/d35-windows.log) + stdout
"""
import ctypes
import os
import struct
import sys
import time

DISPLAY = os.environ.get("DISPLAY") or "10.0.2.2:17"
WINLOG = os.environ.get("D35_WINLOG", "/tmp/d35-windows.log")
POLL = 0.2

x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XDefaultRootWindow.restype = ctypes.c_void_p
x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x11.XQueryTree.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
    ctypes.POINTER(ctypes.c_void_p), ctypes.POINTER(ctypes.c_void_p),
    ctypes.POINTER(ctypes.POINTER(ctypes.c_ulong)), ctypes.POINTER(ctypes.c_uint)]
x11.XInternAtom.restype = ctypes.c_ulong
x11.XGetWindowProperty.argtypes = [ctypes.c_void_p, ctypes.c_ulong,
    ctypes.c_ulong, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_int,
    ctypes.c_ulong,  # req_type — A-93 fix (see win_count.py)
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.c_void_p)]
x11.XFree.argtypes = [ctypes.c_void_p]
x11.XGetWindowAttributes.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_void_p]
x11.XCreateSimpleWindow.restype = ctypes.c_ulong
x11.XCreateSimpleWindow.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_int,
    ctypes.c_int, ctypes.c_uint, ctypes.c_uint, ctypes.c_uint,
    ctypes.c_ulong, ctypes.c_ulong]
x11.XMapWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XDestroyWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]

# --- ignore-all X error handler (BEFORE any request that could error) -------
_XERR_H = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p)
def _xerr_ignore(_disp, _ev):
    return 0
_xerr_ref = _XERR_H(_xerr_ignore)   # keep a reference: GC'ing it = crash
x11.XSetErrorHandler.argtypes = [ctypes.c_void_p]
x11.XSetErrorHandler.restype = ctypes.c_void_p
x11.XSetErrorHandler(ctypes.cast(_xerr_ref, ctypes.c_void_p))


def _open():
    # D38: retry instead of exiting on the first failure. With S40xorg's
    # sleep-3 gone, rcS finishes ~3 s earlier and the watcher starts before
    # slirp has an address on eth0 -> one XOpenDisplay failure killed the
    # watcher and no window was ever logged (D38 bridge-1, 2026-12-18).
    # Retry for up to 240 s; measurement semantics unchanged (every window
    # from the moment it connects is logged, with its own timestamps).
    import time as _time
    deadline = _time.time() + 240
    n = 0
    while True:
        n += 1
        d = x11.XOpenDisplay(DISPLAY.encode())
        if d:
            if n > 1:
                sys.stderr.write("d38-watch: connected on attempt %d\n" % n)
            return d
        if _time.time() > deadline:
            sys.stderr.write("d38-watch: cannot open DISPLAY=%s after %d attempts\n" % (DISPLAY, n))
            sys.exit(1)
        _time.sleep(2)

d = _open()
root = x11.XDefaultRootWindow(d)
A_ID = x11.XInternAtom(d, b"_SUGAR_ACTIVITY_ID", 0)
A_BUNDLE = x11.XInternAtom(d, b"_SUGAR_BUNDLE_ID", 0)
A_WTYPE = x11.XInternAtom(d, b"_SUGAR_WINDOW_TYPE", 0)
A_CLASS = x11.XInternAtom(d, b"WM_CLASS", 0)
A_NAME = x11.XInternAtom(d, b"_NET_WM_NAME", 0)
A_PID = x11.XInternAtom(d, b"_NET_WM_PID", 0)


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


def attrs_buf(w):
    """XGetWindowAttributes into a raw buffer (layout-agnostic)."""
    buf = ctypes.create_string_buffer(320)
    if not x11.XGetWindowAttributes(d, w, buf):
        return None
    return buf.raw


MS_OFF = None  # calibrated map_state offset


def calibrate_map_state():
    """Find map_state's offset by diffing a mapped vs an unmapped test
    window: exactly one 4-byte word differs (2 vs IsUnmapped=0) — proven on
    Xvfb. Returns the offset, or None if not uniquely determinable."""
    global MS_OFF
    wm = x11.XCreateSimpleWindow(d, root, 5, 5, 20, 15, 0, 0, 0)
    wu = x11.XCreateSimpleWindow(d, root, 40, 5, 20, 15, 0, 0, 0)
    x11.XMapWindow(d, wm)
    x11.XSync(d, 0)
    am, au = attrs_buf(wm), attrs_buf(wu)
    x11.XDestroyWindow(d, wm)
    x11.XDestroyWindow(d, wu)
    x11.XSync(d, 0)
    if am is None or au is None:
        return None
    cands = []
    for off in range(0, min(len(am), len(au)) - 4, 4):
        a = struct.unpack_from("<i", am, off)[0]
        b = struct.unpack_from("<i", au, off)[0]
        if a != b and a == 2 and b == 0:
            cands.append(off)
    if len(cands) == 1:
        MS_OFF = cands[0]
    return MS_OFF


def is_viewable(w):
    raw = attrs_buf(w)
    if raw is None:
        return False          # window gone — skip (never a false WNEW)
    if MS_OFF is None:
        return True           # calibration failed: stay permissive
    return struct.unpack_from("<i", raw, MS_OFF)[0] == 2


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


def clock():
    try:
        with open("/proc/uptime") as f:
            up = f.read().split()[0]
    except OSError:
        up = "?"
    return "%s %.3f" % (up, time.time())


def log(line):
    sys.stdout.write(line + "\n")
    sys.stdout.flush()
    try:
        with open(WINLOG, "a") as f:
            f.write(line + "\n")
    except OSError:
        pass


MS_OFF = calibrate_map_state()
log("CALIB map_state_off=%s display=%s" % (MS_OFF, DISPLAY))

seen = {}          # wid -> True (currently tracked, viewable)
t_start = time.time()
limit = float(sys.argv[1]) if len(sys.argv) > 1 else None
log("WATCH-BEGIN %s display=%s pid=%d" % (clock(), DISPLAY, os.getpid()))
while True:
    ws = []
    walk(root, ws)
    cur = set()
    for w in ws:
        if w == root:
            continue
        try:
            if not is_viewable(w):
                continue
            cur.add(w)
            if w not in seen:
                seen[w] = True
                name = prop(w, A_NAME)
                cls = prop(w, A_CLASS)
                aid = prop(w, A_ID)
                bundle = prop(w, A_BUNDLE)
                wtype = prop(w, A_WTYPE)
                pid = prop(w, A_PID)
                log("WNEW %s wid=%x pid=%s cls=%r name=%r aid=%s bundle=%s wtype=%s"
                    % (clock(), w, pid, cls, name, aid, bundle, wtype))
        except Exception as e:   # never let one window kill the watcher
            log("WERR %s wid=%x %r" % (clock(), w, e))
    for w in list(seen):
        if w not in cur:
            del seen[w]
            log("WUNMAP %s wid=%x" % (clock(), w))
    if limit is not None and time.time() - t_start > limit:
        break
    time.sleep(POLL)
log("WATCH-END %s" % clock())