#!/usr/bin/env python
# sl_measure.py - sugar-launch 5a/5b measurement for OUR stacks, running ON THE CARD
# (host-side, python2.7 + libX11, like xwaitwin.py/i38_measure.py). Deployed + tested on
# boot 1 of the A-2/A-9 re-measure before any number is counted.
#
# usage: sl_measure.py BUNDLE TIMEOUT TREE [DBUS_ADDR] [SUGAR_VERSION] [SV_BUNDLE_VER]
#   BUNDLE   e.g. org.laptop.Calculate
#   TIMEOUT  seconds to wait for both 5a and 5b
#   TREE     xo-sugar-chroot mount point, e.g. /mnt/xosugar-modern (launch happens here)
#   DBUS_ADDR  session bus address (from the sugar-session /proc/PID/environ); if omitted,
#            read from the running sugar-session on this card
#   SUGAR_VERSION / SV_BUNDLE_VER: SUGAR_VERSION defaults to the tree's; bundle version is
#            auto-read from the bundle's activity/activity.info (m2-sl.sh v4 lesson: Paint
#            telemetry KeyErrors without the SUGAR_* vars, so all three are injected).
#
# Definitions (A-1/A-9, documented for auditability):
#   5a = t0 (just before the launch command) -> FIRST window carrying
#        _SUGAR_BUNDLE_ID == BUNDLE that was not in the pre-launch baseline
#        (placeholder windows count -- matches stock1311 practice)
#   5b = -> first window with _SUGAR_ACTIVITY_ID (not _SUGAR_WINDOW_TYPE=launcher)
#        AND XIsViewable() true, outside the pre-launch baseline
#
# Launch mechanism (the fix vs the first draft): the first draft ran `su olpc` NATIVE, which
# cannot reach the chroot's bundles/libs. This uses the PROVEN m2-sl.sh v4 chroot pattern:
# chroot into the tree, setuid to olpc, inject DISPLAY/DBUS/SUGAR_* and execve
# /usr/bin/sugar-launch inside the tree. X scanning stays host-side (:0 is shared).
# Prints: T0/T5A/T5B epoch lines + deltas; PARTIAL/TIMEOUT otherwise. Exit 0 only when BOTH
# found. Exit 2 on partial/timeout. Exit 1 on a hard failure (no X, no tree, no shell bus).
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
x11.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
x11.XGetWindowProperty.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_ulong,
    ctypes.c_ulong, ctypes.c_ulong, ctypes.c_int, ctypes.c_ulong,
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.POINTER(ctypes.c_ubyte))]
x11.XFree.argtypes = [ctypes.c_void_p]
# Viewability: there is NO XIsViewable in Xlib (the first draft's bogus symbol -- caught
# locally before deploy). Use XGetWindowAttributes.map_state, the field i38_measure.py
# proved out in Instruction 38. Xlib order (i386), sizeof = 92; map_state is what we read.
class XWindowAttributes(ctypes.Structure):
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
        ("do_not_propagate_mask", ctypes.c_int),
        ("override_redirect", ctypes.c_int),
        ("screen", ctypes.c_void_p),
    ]
x11.XGetWindowAttributes.argtypes = [ctypes.c_void_p, ctypes.c_ulong,
    ctypes.POINTER(XWindowAttributes)]
x11.XGetWindowAttributes.restype = ctypes.c_int
_KIDS = ctypes.POINTER(ctypes.c_void_p)
_UB = ctypes.POINTER(ctypes.c_ubyte)
# Ignore X errors (a window destroyed mid-scan must not abort the run) -- the pattern
# i38_measure.py proved out; the first sl draft omitted it.
_XErrProc = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p)
def _ignore_xerr(_d, _e):
    return 0
_xerr_cb = _XErrProc(_ignore_xerr)

def prop(d, wid, atom):
    t = ctypes.c_ulong(); f = ctypes.c_int(); n = ctypes.c_ulong(); ba = ctypes.c_ulong()
    p = _UB()
    # XO's Xorg can return nonzero even when actual_type_return says "none"; rely on the type.
    x11.XGetWindowProperty(d, wid, atom, 0, 4096, 0, 0,
            ctypes.byref(t), ctypes.byref(f), ctypes.byref(n),
            ctypes.byref(ba), ctypes.byref(p))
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

def mstate(d, w):
    # i38_measure.py's proven viewability probe: map_state 2 = IsViewable.
    attrs = XWindowAttributes()
    if x11.XGetWindowAttributes(d, w, ctypes.byref(attrs)) == 0:
        return None
    return attrs.map_state   # 0 unmapped, 1 visible, 2 viewable

def read_passwd_uid(tree, name="olpc"):
    try:
        with open(os.path.join(tree, "etc", "passwd")) as f:
            for line in f:
                if line.startswith(name + ":"):
                    p = line.split(":")
                    return int(p[2]), int(p[3])
    except Exception:
        pass
    return 1000, 1000

def find_dbus(tree):
    # The sugar-session/jarabe process carries DBUS_SESSION_BUS_ADDRESS in its environ.
    for p in os.listdir("/proc"):
        if not p.isdigit():
            continue
        try:
            with open("/proc/%s/cmdline" % p, "rb") as f:
                cmd = f.read().replace(b"\0", b" ").decode("utf-8", "replace")
            if "sugar-session" not in cmd and "jarabe.main" not in cmd:
                continue
            with open("/proc/%s/environ" % p, "rb") as f:
                env = f.read().split(b"\0")
            for e in env:
                if e.startswith(b"DBUS_SESSION_BUS_ADDRESS="):
                    return e.split(b"=", 1)[1].decode()
        except Exception:
            continue
    return ""

def bundle_version(tree, bundle):
    # m2-sl.sh: read activity_version from the bundle's activity/activity.info in the tree.
    # Activities live under /home/olpc/Activities (stock) OR usr/share/sugar/activities
    # (modern/Buildroot -- verified on the card 2026-12-11: Calculate=47, Oficina/Paint=72).
    import glob
    infos = []
    infos += glob.glob(os.path.join(tree, "home", "olpc", "Activities", "*", "activity", "activity.info"))
    infos += glob.glob(os.path.join(tree, "usr", "share", "sugar", "activities", "*", "activity", "activity.info"))
    for info in infos:
        try:
            txt = open(info).read()
            if ("bundle_id = %s" % bundle) in txt or ("bundle_id=\"%s\"" % bundle) in txt \
               or ("bundle_id='%s'" % bundle) in txt:
                for line in txt.splitlines():
                    if line.strip().startswith("activity_version"):
                        return line.split("=", 1)[1].strip().strip('"').strip("'")
        except Exception:
            continue
    return "0"

def main():
    if len(sys.argv) < 4:
        print("usage: sl_measure.py BUNDLE TIMEOUT TREE [DBUS_ADDR] [SUGAR_VERSION] [SV_BUNDLE_VER]")
        sys.exit(1)
    bundle = sys.argv[1]; timeout = float(sys.argv[2]); tree = sys.argv[3]
    dbus_addr = sys.argv[4] if len(sys.argv) > 4 and sys.argv[4] else ""
    sv = sys.argv[5] if len(sys.argv) > 5 and sys.argv[5] else ""
    sbv = sys.argv[6] if len(sys.argv) > 6 and sys.argv[6] else ""

    if not os.path.isdir(tree):
        print("FAIL: tree %s not present (is the drive mounted / xo-sugar-chroot started?)" % tree); sys.exit(1)
    if not dbus_addr:
        dbus_addr = find_dbus(tree)
    if not dbus_addr:
        print("FAIL: no DBUS_SESSION_BUS_ADDRESS found (sugar-session not running?)"); sys.exit(1)
    if not sv:
        sv = "unknown"
    if not sbv:
        sbv = bundle_version(tree, bundle)
    uid, gid = read_passwd_uid(tree)
    # interpreter inside the tree (modern tree is python3; stock trees python2)
    py = None
    for cand in ("/usr/bin/python3", "/usr/bin/python"):
        if os.path.exists(tree + cand):
            py = cand; break
    if not py:
        print("FAIL: no python interpreter in tree %s" % tree); sys.exit(1)
    print("LAUNCH tree=%s py=%s uid=%d dbus=%.40s sv=%s sbv=%s" % (tree, py, uid, dbus_addr, sv, sbv))
    sys.stdout.flush()

    d = x11.XOpenDisplay(b":0")
    if not d:
        print("FAIL: XOpenDisplay(:0) NULL"); sys.exit(1)
    x11.XSetErrorHandler(_xerr_cb)
    root = x11.XDefaultRootWindow(d)
    a_act = x11.XInternAtom(d, b"_SUGAR_ACTIVITY_ID", 0)
    a_bun = x11.XInternAtom(d, b"_SUGAR_BUNDLE_ID", 0)
    a_wt  = x11.XInternAtom(d, b"_SUGAR_WINDOW_TYPE", 0)

    def scan():
        wins = []; walk(d, root, 0, wins)
        bun, act = set(), set()
        for w in wins:
            if clean(prop(d, w, a_bun)) == bundle: bun.add(w)
            if prop(d, w, a_act) and clean(prop(d, w, a_wt)) != "launcher": act.add(w)
        return bun, act
    base_b, base_a = scan()

    # Proven m2-sl.sh v4 chroot launch: setuid to olpc, inject env, execve sugar-launch IN the tree.
    launch_py = (
        "import os,sys\n"
        "os.setgid(%d); os.setuid(%d)\n"
        "os.chdir('/')\n"
        "env = dict(os.environ)\n"
        "env['DISPLAY']=':0'\n"
        "env['DBUS_SESSION_BUS_ADDRESS']=sys.argv[1]\n"
        "env['HOME']='/home/olpc'; env['USER']='olpc'\n"
        "env['SUGAR_VERSION']=sys.argv[3]; env['SUGAR_BUNDLE_ID']=sys.argv[2]\n"
        "env['SUGAR_BUNDLE_VERSION']=sys.argv[4]\n"
        "os.execve('/usr/bin/sugar-launch', ['sugar-launch', sys.argv[2]], env)\n"
        % (gid, uid))
    t0 = time.time()
    proc = subprocess.Popen(["chroot", tree, py, "-c", launch_py,
                             dbus_addr, bundle, sv, sbv],
                            stdout=open("/dev/null", "w"), stderr=open("/dev/null", "w"),
                            stdin=open("/dev/null", "r"))
    print("T0 %.3f pid=%d" % (t0, proc.pid)); sys.stdout.flush()

    t5a = t5b = None
    while time.time() - t0 < timeout:
        wins = []; walk(d, root, 0, wins)
        for w in wins:
            if t5a is None and w not in base_b and clean(prop(d, w, a_bun)) == bundle:
                t5a = time.time()
                print("T5A %.3f %x" % (t5a, w)); sys.stdout.flush()
            if t5b is None and w not in base_a and prop(d, w, a_act) \
               and clean(prop(d, w, a_wt)) != "launcher" and mstate(d, w) == 2:
                t5b = time.time()
                print("T5B %.3f %x" % (t5b, w)); sys.stdout.flush()
        if t5a and t5b:
            print("RESULT %s 5a=%.3f 5b=%.3f" % (bundle, t5a - t0, t5b - t0)); sys.exit(0)
        time.sleep(0.15)
    print("RESULT %s PARTIAL 5a=%s 5b=%s TIMEOUT after %.0fs"
          % (bundle, ("%.3f" % (t5a - t0)) if t5a else "none",
             ("%.3f" % (t5b - t0)) if t5b else "none", timeout))
    sys.exit(2)

main()