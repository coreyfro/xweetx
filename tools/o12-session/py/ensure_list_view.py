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
    d = x11.XOpenDisplay(None)
    xtst.XTestFakeMotionEvent(d, -1, x + w // 2, y + h // 2, 0)
    time.sleep(0.15)
    for _ in range(2):  # double-click: harmless on a radio button
        xtst.XTestFakeButtonEvent(d, 1, 1, 0)
        time.sleep(0.12)
        xtst.XTestFakeButtonEvent(d, 1, 0, 0)
        time.sleep(0.12)
    return True


# 1. already in list view? (a named activity row exists)
if NAME != "-" and find(lambda nm, r, e: rowname(nm) == NAME.lower()
                        and r in ("table cell", "table row", "list item")):
    print("LISTVIEW already")
    print("WAIT %s HIT" % NAME)
    sys.exit(0)

# 2. click the "List view" radio button
tog = find(lambda nm, r, e: nm == "List view" and r == "radio button")
if not tog:
    print("LISTVIEW no-toggle")
    sys.exit(2)
if not click(tog[3]):
    print("LISTVIEW no-extents")
    sys.exit(2)
print("LISTVIEW switched")
time.sleep(1.5)

# 3. wait for the named row
if NAME == "-":
    sys.exit(0)
deadline = time.time() + TIMEOUT
while time.time() < deadline:
    if find(lambda nm, r, e: rowname(nm) == NAME.lower()
            and r in ("table cell", "table row", "list item")):
        print("WAIT %s HIT" % NAME)
        sys.exit(0)
    time.sleep(1.0)
print("WAIT %s TIMEOUT" % NAME)
sys.exit(2)