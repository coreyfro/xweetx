#!/usr/bin/env python3
# atspi.py — N70 guest-side AT-SPI driver (fixed-QEMU arm, 2026-12-26, A-292 §6).
# Recreates what the lost /tmp/atspi-dump.py did, plus name-based clicking.
# usage:
#   atspi.py dump [MAXDEPTH]              — tree: role|name|(x,y,w,h)
#   atspi.py find NAME [--role R]         — print matching nodes
#   atspi.py click NAME [--role R] [--index N] — click the Nth match (center)
# Run with the session env: DISPLAY=:0 and DBUS_SESSION_BUS_ADDRESS from
# jarabe's /proc/<pid>/environ (the bus changes on every session restart).
#
# VM-UI-TESTING LESSONS (CRON-1200, endorsed by A-298 §5; affect every VM test):
# (a) Xlib BUFFERS X requests — an XTEST click with no XSync/XCloseDisplay never
#     reaches the server (the process exits, the buffered press is lost). This was
#     the root cause of every earlier "click failed". Any click tool MUST flush.
# (b) A LIVE AT-SPI client connection BLOCKS XTEST synthetic clicks session-wide —
#     a concurrent AT-SPI poller makes the click land on nothing. Fire clicks and
#     measure with NO AT-SPI client connected; run this tool's processes to exit
#     before any XTEST click.
# (c) A long-lived AT-SPI poller does NOT see tree changes (stale view — it found
#     nothing for a section that was open). Every find/dump must be a FRESH process.
# (d) The open-time method that works: baseline the frame via QEMU-monitor
#     screendump (pixel-stable, verify b1==b2), fire the guest click with NO
#     AT-SPI connected, loop screendumps until the frame changes, then
#     open = first-changed-wall − guest-press-wall (smarty /tmp/opentime.py +
#     guest /tmp/clicktimew.py; the QEMU monitor socket is $VM/run/mon.sock).
# (e) CRON-1330 addition: VISION-MODEL COORDINATES ARE UNRELIABLE for the small
#     top-right header buttons (Ok was estimated ~260 px off its real position);
#     use AT-SPI extents / do_action for small header buttons, vision coords are
#     fine for large tiles, icons and list rows.
# (f) CRON-1330 addition: a CP section whose view raises in __init__ leaves the CP
#     STUCK (title switched over the unswitched grid, _section_view=None, Cancel/Ok
#     raise NoneType) — recover with a guest restart; and "0 crash lines after two
#     clicks" proves NOTHING while clicks are not arriving (A-298 §3) — confirm a
#     section opened only with a picture showing its content.
import sys, ctypes, time, os, glob
import gi
gi.require_version("Atspi", "2.0")
from gi.repository import Atspi

def session_env():
    """Re-read DISPLAY/DBUS_SESSION_BUS_ADDRESS/XAUTHORITY from jarabe's
    /proc environ each call — the session bus changes on every session
    restart, so never hardcode it (N70 lesson)."""
    if os.environ.get("DBUS_SESSION_BUS_ADDRESS"):
        return True
    for proc in glob.glob("/proc/[0-9]*"):
        try:
            cmd = open(proc + "/cmdline", "rb").read()
        except Exception:
            continue
        if b"jarabe.main" not in cmd:
            continue
        try:
            data = open(proc + "/environ", "rb").read()
        except Exception:
            continue
        env = {}
        for kv in data.split(b"\0"):
            if b"=" not in kv:
                continue
            k, v = kv.split(b"=", 1)
            if k in (b"DBUS_SESSION_BUS_ADDRESS", b"DISPLAY", b"XAUTHORITY"):
                env[k.decode()] = v.decode("utf-8", "surrogateescape")
        if "DBUS_SESSION_BUS_ADDRESS" in env:
            os.environ.update(env)
            os.environ["DISPLAY"] = env.get("DISPLAY", ":0")
            return True
    return False

def role(a):
    try:
        return a.get_role_name()
    except Exception:
        return "?"

def name(a):
    try:
        return a.get_name() or ""
    except Exception:
        return ""

def ext(a):
    """Return (x, y, w, h) or None. This image's gi Atspi has no ExtentType;
    it uses CoordType and returns Atspi.Rect (probed 2026-12-26)."""
    try:
        r = a.get_extents(Atspi.CoordType.SCREEN)
        return (int(r.x), int(r.y), int(r.width), int(r.height))
    except Exception:
        pass
    try:
        p = a.get_position(Atspi.CoordType.SCREEN)
        s = a.get_size()  # Point with .x=width .y=height (probed)
        return (int(p.x), int(p.y), int(s.x), int(s.y))
    except Exception:
        return None

def walk(a, depth, maxdepth, out):
    out.append("  " * depth + "%s|%s|%s" % (role(a), name(a), ext(a)))
    if depth >= maxdepth:
        return
    try:
        cnt = a.get_child_count()
    except Exception:
        cnt = 0
    for i in range(cnt):
        try:
            c = a.get_child_at_index(i)
        except Exception:
            c = None
        if c is not None:
            walk(c, depth + 1, maxdepth, out)

def collect(a, target, rolef, hits):
    n, r = name(a).lower(), role(a)
    if target in n and (rolef is None or rolef in r):
        hits.append(a)
    try:
        cnt = a.get_child_count()
    except Exception:
        cnt = 0
    for i in range(cnt):
        try:
            c = a.get_child_at_index(i)
        except Exception:
            c = None
        if c is not None:
            collect(c, target, rolef, hits)

def xtest_click(cx, cy):
    x11 = ctypes.CDLL("libX11.so.6")
    x11.XOpenDisplay.restype = ctypes.c_void_p
    xtst = ctypes.CDLL("libXtst.so.6")
    xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int,
        ctypes.c_int, ctypes.c_int, ctypes.c_ulong]
    xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
        ctypes.c_int, ctypes.c_ulong]
    d = x11.XOpenDisplay(b":0")
    if not d:
        print("NO-DISPLAY")
        return 1
    xtst.XTestFakeMotionEvent(d, -1, cx, cy, 0)
    time.sleep(0.25)
    xtst.XTestFakeButtonEvent(d, 1, 1, 0)
    time.sleep(0.06)
    xtst.XTestFakeButtonEvent(d, 1, 0, 0)
    return 0

def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "dump"
    session_env()
    try:
        Atspi.init()
    except Exception:
        pass
    try:
        desk = Atspi.get_desktop(0)
    except Exception as e:
        print("NO-REGISTRY:", e)
        return 1
    if cmd == "dump":
        maxd = int(sys.argv[2]) if len(sys.argv) > 2 else 12
        out = []
        for i in range(desk.get_child_count()):
            walk(desk.get_child_at_index(i), 0, maxd, out)
        print("\n".join(out))
        return 0
    if cmd in ("click", "find", "act", "val"):
        target = sys.argv[2].lower() if len(sys.argv) > 2 and sys.argv[2] != "-" else ""
        rolef = None
        idx = 0
        action = 0
        setval = None
        args = sys.argv[3:]
        i = 0
        while i < len(args):
            if args[i] == "--role" and i + 1 < len(args):
                rolef = args[i + 1].lower(); i += 2
            elif args[i] == "--index" and i + 1 < len(args):
                idx = int(args[i + 1]); i += 2
            elif args[i] == "--action" and i + 1 < len(args):
                action = args[i + 1]; i += 2
            elif args[i] == "--set" and i + 1 < len(args):
                setval = float(args[i + 1]); i += 2
            else:
                i += 1
        hits = []
        for i in range(desk.get_child_count()):
            collect(desk.get_child_at_index(i), target, rolef, hits)
        if not hits:
            print("NO-MATCH")
            return 1
        if len(hits) <= idx:
            print("NO-INDEX have=%d" % len(hits))
            return 1
        a = hits[idx]
        e = ext(a)
        print("MATCH %s|%s|%s (of %d)" % (role(a), name(a), e, len(hits)))
        if cmd == "act":
            try:
                n = a.get_n_actions()
            except Exception:
                n = 0
            if not n:
                print("NO-ACTIONS role=%s" % role(a))
                return 1
            try:
                act_idx = int(action)
            except ValueError:
                act_idx = 0
            if act_idx >= n:
                act_idx = 0
            r = a.do_action(act_idx)
            print("ACTED action=%s -> %s" % (act_idx, r))
            return 0 if r else 1
        if cmd == "val":
            try:
                print("value: min=%s max=%s cur=%s" % (
                    a.get_minimum_value(), a.get_maximum_value(),
                    a.get_current_value()))
            except Exception as ex:
                print("NO-VALUE-IFACE:", ex)
            if setval is not None:
                try:
                    a.set_current_value(setval)
                    print("SET to %s -> now %s" % (setval, a.get_current_value()))
                except Exception as ex:
                    print("SET-EXC:", ex)
            return 0
        if cmd == "click":
            if not e:
                print("NO-EXTENTS")
                return 1
            rc = xtest_click(e[0] + e[2] // 2, e[1] + e[3] // 2)
            if rc == 0:
                print("CLICKED %d %d" % (e[0] + e[2] // 2, e[1] + e[3] // 2))
            return rc
    print("usage: atspi.py dump|find|click ...")
    return 2

sys.exit(main())