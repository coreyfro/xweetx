#!/usr/bin/env python3
"""k16_launch_one.py — K16's timed human-style launch, one activity.

Finds the activity's icon in the current Frame View by display name (Atspi),
double-clicks its centre (XTEST), and times click -> activity window appearing
(X11 poll for a window carrying _SUGAR_ACTIVITY_ID that is not the launcher),
the same window criterion as tools/xwaitwin.py (proven). Prints one CSV line.

MUST run as the session user with DISPLAY=:0 (Atspi/X as root do not see the
session's UI). usage: k16_launch_one.py NAME [timeout_s]
  NAME  the activity's display name as it appears in the View (e.g. Terminal)
stdout: K16,name,click_epoch,window_epoch,elapsed_s,bundle,aid | K16,NAME,,,,TIMEOUT
exit 0 when the window appeared, 2 on timeout/find-fail.
"""
import ctypes
import os
import sys
import time

import gi
gi.require_version("Atspi", "2.0")
from gi.repository import Atspi

NAME = sys.argv[1] if len(sys.argv) > 1 else ""
TIMEOUT = float(sys.argv[2]) if len(sys.argv) > 2 else 150.0
if not NAME:
    print("usage: k16_launch_one.py NAME [timeout_s]", file=sys.stderr)
    sys.exit(2)

# ---------- X side: window polling (xwaitwin.py pattern) ----------
x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XDefaultRootWindow.restype = ctypes.c_void_p
x11.XQueryTree.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
    ctypes.POINTER(ctypes.c_void_p), ctypes.POINTER(ctypes.c_void_p),
    ctypes.POINTER(ctypes.POINTER(ctypes.c_ulong)), ctypes.POINTER(ctypes.c_uint)]
x11.XInternAtom.restype = ctypes.c_ulong
x11.XGetWindowProperty.argtypes = [ctypes.c_void_p, ctypes.c_ulong,
    ctypes.c_ulong, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_int,
    ctypes.c_ulong,  # req_type — A-93: was MISSING (11 args vs 12 params);
                     # the shifted out-params SEGFAULTED the driver on every
                     # launch (run 8: k16-launch-one.err = 9x Segmentation
                     # fault). Mirrors xwaitwin.py's proven 12-arg call.
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.c_void_p)]


def windows(d, root):
    """Flat list of (win, parent) via recursive QueryTree (metacity reparents)."""
    out = []

    def rec(w):
        out.append(w)
        rr = ctypes.c_void_p()
        pr = ctypes.c_void_p()
        children = ctypes.POINTER(ctypes.c_ulong)()
        n = ctypes.c_uint()
        if x11.XQueryTree(d, w, ctypes.byref(rr), ctypes.byref(pr),
                          ctypes.byref(children), ctypes.byref(n)):
            for i in range(n.value):
                rec(children[i])
            x11.XFree(children)
    rec(root)
    return out


def prop_str(d, w, atom):
    ret_type = ctypes.c_int()
    ret_format = ctypes.c_int()
    nrem = ctypes.c_ulong()
    byrem = ctypes.c_ulong()
    data = ctypes.c_void_p()
    if x11.XGetWindowProperty(d, w, atom, 0, 4096, 0, 0, ctypes.byref(ret_type),
                              ctypes.byref(ret_format), ctypes.byref(nrem),
                              ctypes.byref(byrem), ctypes.byref(data)):
        return ""
    if not data or ret_type.value == 0 or nrem.value == 0:
        if data:
            x11.XFree(data)
        return ""
    if ret_format.value != 8:
        x11.XFree(data)
        return ""
    s = ctypes.string_at(data, nrem.value).decode("utf-8", "replace")
    x11.XFree(data)
    return s.replace("\0", "").strip()


d = x11.XOpenDisplay(None)
if not d:
    print("K16,%s,,,,NODISPLAY" % NAME)
    sys.exit(2)
root = x11.XDefaultRootWindow(d)
aid_atom = x11.XInternAtom(d, b"_SUGAR_ACTIVITY_ID", 0)
wtype_atom = x11.XInternAtom(d, b"_SUGAR_WINDOW_TYPE", 0)


def find_activity_window(exclude=()):
    """A-93: windows already open BEFORE the click must be excluded — the
    hidden Journal window carries _SUGAR_ACTIVITY_ID (wtype != launcher),
    so without a baseline diff every launch 'matched' it instantly and
    reported a bogus ~0.6 s (run 9: all nine rows carried
    bundle=org.laptop.JournalActivity). xwaitwin.py diffs against a
    baseline; this driver must too."""
    for w in windows(d, root):
        if w in exclude:
            continue
        aid = prop_str(d, w, aid_atom)
        if not aid:
            continue
        wt = prop_str(d, w, wtype_atom)
        if wt == "launcher":
            continue
        bundle = ""
        # _SUGAR_ACTIVITY_ID carries the bundle id; some builds split props
        bid = prop_str(d, w, x11.XInternAtom(d, b"_SUGAR_BUNDLE_ID", 0))
        bundle = bid or aid
        return w, aid, bundle
    return None


# baseline snapshot BEFORE any click (windows present now are not launches)
_baseline = set()
for _w in windows(d, root):
    _aid = prop_str(d, _w, aid_atom)
    if not _aid:
        continue
    if prop_str(d, _w, wtype_atom) == "launcher":
        continue
    _baseline.add(_w)


# ---------- Atspi side: find the icon by name ----------
def find_icon(acc, depth):
    if depth > 25:
        return None
    try:
        name = acc.get_name() or ""
        role = acc.get_role_name()
    except Exception:
        return None
    if name.splitlines() and name.splitlines()[0].strip().lower() == NAME.lower() and role in (
            "page tab", "push button", "icon", "label", "panel",
            "table cell", "table row", "list item"):
            # table cell/row/list item: the Frame's List view rows — on this
            # image family the Favorites ring's icons are UNNAMED in AT-SPI,
            # so steps switch to List view first (ensure_list_view.py)
        try:
            e = acc.get_extents(Atspi.CoordType.SCREEN)
            if e.width > 5 and e.height > 5:
                return (e.x + e.width // 2, e.y + e.height // 2)
        except Exception:
            pass
    try:
        n = acc.get_child_count()
    except Exception:
        return None
    for i in range(n):
        try:
            r = find_icon(acc.get_child_at_index(i), depth + 1)
        except Exception:
            continue
        if r:
            return r
    return None


Atspi.init()
desk = Atspi.get_desktop(0)
xy = None
for i in range(desk.get_child_count()):
    try:
        xy = find_icon(desk.get_child_at_index(i), 0)
    except Exception:
        continue
    if xy:
        break
if not xy:
    print("K16,%s,,,,NOTFOUND" % NAME)
    sys.exit(2)

# ---------- click, then time to window ----------
xtst = ctypes.CDLL("libXtst.so.6")
xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int,
                                      ctypes.c_int, ctypes.c_int, ctypes.c_ulong]
xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
                                      ctypes.c_int, ctypes.c_ulong]
xtst.XTestFakeMotionEvent(d, -1, xy[0], xy[1], 0)
x11.XSync(d, 0)
time.sleep(0.15)
t0 = time.time()
# D28 dry run, bug 11: K10's "rows/icons open on dclick" predates the flush
# fix; on the v02zy image family a SINGLE click already activates the row
# (verified live: one click -> exactly one window + exactly one zygote
# child), so the second press launched a SECOND instance -- every View
# launch measured two activities. K16_CLICKS keeps the K10-proven default
# for the O12/V1 session callers; k8-mem.sh passes K16_CLICKS=1.
NCLICKS = int(os.environ.get("K16_CLICKS", "2"))
for _ in range(NCLICKS):  # human-style click(s), K10: rows/icons open on click
    xtst.XTestFakeButtonEvent(d, 1, 1, 0)
    time.sleep(0.12)
    xtst.XTestFakeButtonEvent(d, 1, 0, 0)
    time.sleep(0.12)
x11.XSync(d, 0)

deadline = t0 + TIMEOUT
while time.time() < deadline:
    r = find_activity_window(_baseline)
    if r:
        t1 = time.time()
        print("K16,%s,%.3f,%.3f,%.3f,%s,%s"
              % (NAME, t0, t1, t1 - t0, r[2], r[1]))
        sys.exit(0)
    time.sleep(0.5)
print("K16,%s,,,,TIMEOUT" % NAME)
sys.exit(2)
