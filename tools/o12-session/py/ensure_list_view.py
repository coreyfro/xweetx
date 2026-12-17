#!/usr/bin/env python3
"""ensure_list_view.py — put the Frame in List view and wait for a named row.

Why: on the v0.1/v0.2 image family the Frame's Favorites ring exposes its
icons as UNNAMED panels in the AT-SPI tree (verified on card c1ddc867,
A-92 session 2026-12-16), so name-driven tools (find_node.py,
k16_launch_one.py) can never target a ring icon. The toolbar's "List view"
radio button switches the Frame to a table of NAMED activity rows, which is
the same human action (one click on the view toggle) and keeps every check
name-driven.

usage: ensure_list_view.py NAME [timeout_s]
  NAME  activity display name to wait for (e.g. Terminal); use "-" to skip
        the wait (just switch the view)
stdout: LISTVIEW switched|already | WAIT name HIT|TIMEOUT
exit 0 when NAME is visible (or NAME == "-"), 2 on timeout/no-toggle.
Run as the session user with DISPLAY set (session.env).
"""
import sys
import time

import gi
gi.require_version("Atspi", "2.0")
from gi.repository import Atspi

NAME = sys.argv[1] if len(sys.argv) > 1 else "-"
TIMEOUT = float(sys.argv[2]) if len(sys.argv) > 2 else 20.0


def rowname(nm):
    """List-view rows carry 'Name\\nCategory tags' — match the first line."""
    lines = nm.splitlines()
    return (lines[0] if lines else "").strip().lower()


def walk(a, depth=0):
    """Yield (acc, name, role, extents-or-None)."""
    if depth > 30:
        return
    try:
        nm = (a.get_name() or "").strip()
        role = a.get_role_name()
        try:
            e = a.get_extents(Atspi.CoordType.SCREEN)
            ext = (e.x, e.y, e.width, e.height)
        except Exception:
            ext = None
        yield a, nm, role, ext
        n = a.get_child_count()
        for i in range(n):
            try:
                c = a.get_child_at_index(i)
                if c is not None:
                    yield from walk(c, depth + 1)
            except Exception:
                continue
    except Exception:
        return


def find(predicate):
    Atspi.init()
    d = Atspi.get_desktop(0)
    for i in range(d.get_child_count()):
        try:
            for acc, nm, role, ext in walk(d.get_child_at_index(i)):
                if predicate(nm, role, ext):
                    return acc, nm, role, ext
        except Exception:
            continue
    return None


def click(ext):
    if not ext:
        return False
    x, y, w, h = ext
    import ctypes
    xtst = ctypes.CDLL("libXtst.so.6")
    x11 = ctypes.CDLL("libX11.so.6")
    x11.XOpenDisplay.restype = ctypes.c_void_p
    xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int,
                                          ctypes.c_int, ctypes.c_int,
                                          ctypes.c_ulong]
    xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
                                          ctypes.c_int, ctypes.c_ulong]
    x11.XFlush.argtypes = [ctypes.c_void_p]
    x11.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]
    d = x11.XOpenDisplay(None)
    xtst.XTestFakeMotionEvent(d, -1, x + w // 2, y + h // 2, 0)
    # D28 dry run, bug 6: Xlib BUFFERS output; with no flush the fake events
    # never reach the server and every click is silently lost (VM dry run:
    # three "List view" clicks, nothing switched, WAIT always TIMEOUTed).
    # xo-xtest.py and click_xy.py flush; this did not.
    x11.XFlush(d)
    time.sleep(0.15)
    # A-93 (run 10): SINGLE click — the old double-click never actually
    # switched the view (WAIT always TIMEOUTed; a single click via
    # click_xy.py switched it instantly, verified live).
    xtst.XTestFakeButtonEvent(d, 1, 1, 0)
    x11.XFlush(d)
    time.sleep(0.12)
    xtst.XTestFakeButtonEvent(d, 1, 0, 0)
    x11.XSync(d, 0)
    return True


def row_match(nm):
    """Row names are 'Name\\nCategory' or 'Name Category' — accept both."""
    n = nm.strip().lower()
    first = (n.splitlines()[0].strip() if n.splitlines() else "")
    return (first == NAME.lower() or n == NAME.lower()
            or n.startswith(NAME.lower() + " "))


# 1. already in list view? (a named activity row exists)
if NAME != "-" and find(lambda nm, r, e: row_match(nm)
                        and r in ("table cell", "table row", "list item")):
    print("LISTVIEW already")
    print("WAIT %s HIT" % NAME)
    sys.exit(0)


def press_key(k):
    """A-95: Sugar global keys via XTEST (no focus/AT-SPI needed)."""
    import subprocess
    try:
        subprocess.run(["python3", "/root/o12-tools/xo-xtest.py", "key", k],
                       capture_output=True, text=True, timeout=30)
    except Exception:
        pass


# 2a. keys first (A-95): F4 = Activity view. Run 11 left the frame on the
# F1 mesh view and the radio hunt failed from there; a global key does not
# care what view we're in.
if NAME != "-":
    press_key("F4")
    time.sleep(2.5)
    if find(lambda nm, r, e: row_match(nm)
            and r in ("table cell", "table row", "list item")):
        print("LISTVIEW F4")
        print("WAIT %s HIT" % NAME)
        sys.exit(0)

# 2b. click the "List view" radio button, verifying the rows appear;
#    re-click up to 3 times (run 10: a blind click reported "switched"
#    while the frame stayed on the Favorites ring — K16 then NOTFOUNDed
#    eight unnamed ring icons).
# D28 dry run, bug 9: right after clean_frame unmaps the covering window the
# AT-SPI tree is transiently mid-rebuild -- the "List view" radio is absent
# for a couple of seconds (VM dry run: the first ensure_list_view said
# "no-toggle"; the identical search seconds later HIT and switched). Retry
# the toggle hunt before giving up; the wait phase below already polls.
tog = None
for _try in range(5):
    tog = find(lambda nm, r, e: nm == "List view" and r == "radio button")
    if tog:
        break
    time.sleep(2.0)
if not tog:
    print("LISTVIEW no-toggle")
    sys.exit(2)
deadline = time.time() + TIMEOUT
attempt = 0
while time.time() < deadline and attempt < 3:
    if not click(tog[3]):
        print("LISTVIEW no-extents")
        sys.exit(2)
    attempt += 1
    time.sleep(1.5)
    if NAME == "-":
        sys.exit(0)
    check_deadline = time.time() + 8
    while time.time() < check_deadline:
        if find(lambda nm, r, e: row_match(nm)
                and r in ("table cell", "table row", "list item")):
            print("LISTVIEW switched")
            print("WAIT %s HIT" % NAME)
            sys.exit(0)
        time.sleep(1.0)
    tog = find(lambda nm, r, e: nm == "List view" and r == "radio button") or tog
print("LISTVIEW switched-unverified")
if NAME == "-":
    sys.exit(0)
print("WAIT %s TIMEOUT" % NAME)
sys.exit(2)