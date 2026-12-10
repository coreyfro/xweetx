#!/usr/bin/env python
# xolaunch.py - measure click -> the activity's OWN window, per the architect's rule:
#   match a NEW window with _SUGAR_BUNDLE_ID == <bundle> AND _NET_WM_PID != <shell pid>.
# The launcher placeholder is the SHELL's window (pid == jarabe.main) and it ALSO carries
# the bundle id, so the pid!=shell test is exactly what excludes it. On the XO (i386) a
# CARDINAL property reads as 4 bytes per item (_NET_WM_PID unpacked as <I).
# Also captures throttled root frames (xwd) so the placeholder->activity frame transition
# (item 5b) can be measured offline.
# usage: xolaunch.py <bundle> [timeout_s] [frame_dir]
#   prints:  SHELL <pid> (<n> baseline windows)
#            FOUND <epoch> <wid_hex> <pid> <bundle>     (or TIMEOUT)
#            FRAME <epoch> <path>   (for each captured frame)
import ctypes, sys, time, os, struct, subprocess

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
_KIDS = ctypes.POINTER(ctypes.c_void_p)
_UB = ctypes.POINTER(ctypes.c_ubyte)
# X error handler: ignore transient errors. During a launch, metacity creates and
# destroys frame windows constantly; enumerating the tree can hit a window that was
# just destroyed -> BadWindow on XQueryTree. Xlib's DEFAULT handler aborts the whole
# process on the first error, so we install a no-op handler and just skip bad windows.
_XErrProc = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p)
def _ignore_xerr(_d, _e):
    return 0
_xerr_cb = _XErrProc(_ignore_xerr)

def prop(d, wid, atom):
    t = ctypes.c_ulong(); f = ctypes.c_int(); n = ctypes.c_ulong()
    ba = ctypes.c_ulong(); p = _UB()
    if x11.XGetWindowProperty(d, wid, atom, 0, 4096, 0, 0,
            ctypes.byref(t), ctypes.byref(f), ctypes.byref(n),
            ctypes.byref(ba), ctypes.byref(p)) != 0:
        return None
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
    if depth > 10: return
    root = ctypes.c_void_p(); parent = ctypes.c_void_p()
    kids = _KIDS(); n = ctypes.c_uint()
    if not x11.XQueryTree(d, wid, ctypes.byref(root), ctypes.byref(parent),
            ctypes.byref(kids), ctypes.byref(n)):
        return
    for i in range(n.value):
        k = kids[i]; out.append(k); walk(d, k, depth + 1, out)
    if kids: x11.XFree(kids)

def get_pid(d, wid, a_pid):
    p = prop(d, wid, a_pid)
    if p and len(p[0]) >= 4:
        return struct.unpack("<I", p[0][:4])[0]   # CARDINAL = 4 bytes/item on i386
    return None

def jarabe_pids():
    cands = []
    try:
        for e in os.listdir("/proc"):
            if not e.isdigit(): continue
            try:
                cmd = open("/proc/%s/cmdline" % e, "rb").read()
                if b"jarabe.main" in cmd:
                    cands.append(int(e))
            except Exception:
                pass
    except Exception:
        pass
    return cands

def main():
    bundle = sys.argv[1]
    timeout = float(sys.argv[2]) if len(sys.argv) > 2 else 60.0
    frame_dir = sys.argv[3] if len(sys.argv) > 3 else None
    d = x11.XOpenDisplay(b":0")
    if not d:
        print("FAIL XOpenDisplay(:0)"); sys.exit(1)
    x11.XSetErrorHandler(_xerr_cb)
    root = x11.XDefaultRootWindow(d)
    a_bun = x11.XInternAtom(d, b"_SUGAR_BUNDLE_ID", 0)
    a_pid = x11.XInternAtom(d, b"_NET_WM_PID", 0)

    wins = []; walk(d, root, 0, wins)
    base = set(wins)
    pidcount = {}
    for w in wins:
        p = get_pid(d, w, a_pid)
        if p: pidcount[p] = pidcount.get(p, 0) + 1
    shell_pid = max(pidcount, key=pidcount.get) if pidcount else None
    jp = jarabe_pids()
    print("SHELL %s (baseline %d windows; jarabe pids in /proc: %s)" % (
        shell_pid, len(wins), jp))
    sys.stdout.flush()

    if frame_dir:
        try: os.makedirs(frame_dir)
        except OSError: pass

    t0 = time.time()
    frame_i = 0; last_frame = 0.0
    frames = []
    found = None
    while time.time() - t0 < timeout:
        now = time.time()
        if frame_dir and (now - last_frame) >= 0.30:
            fp = os.path.join(frame_dir, "f_%03d.xwd" % frame_i)
            try:
                subprocess.call(["xwd", "-root", "-display", ":0", "-out", fp],
                    stdout=open(os.devnull, "w"), stderr=subprocess.STDOUT)
                frames.append((now, fp)); frame_i += 1; last_frame = now
            except Exception:
                pass
        if not found:
            wins = []; walk(d, root, 0, wins)
            for w in wins:
                if w in base: continue
                bun = prop(d, w, a_bun)
                if not bun: continue
                if clean(bun[0]) != bundle: continue
                p = get_pid(d, w, a_pid)
                if p is not None and p == shell_pid:
                    continue                  # shell-owned placeholder -> skip
                found = (now, w, p, clean(bun[0]))
                break
        elif now - found[0] > 20.0:
            break                             # keep capturing frames 20s past FOUND
        time.sleep(0.05)

    if found:
        print("FOUND %.3f 0x%08x pid=%s %s" % (found[0], found[1], found[2], found[3]))
    else:
        print("TIMEOUT (no window with bundle=%s and pid!=%s within %.0fs)" % (
            bundle, shell_pid, timeout))
    for (t, fp) in frames:
        print("FRAME %.3f %s" % (t, fp))
    sys.stdout.flush()

main()