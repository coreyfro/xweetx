#!/usr/bin/env python3
"""atspi-find-stop.py — locate the 'Stop' button on the Read-failed screen."""
import gi
gi.require_version("Atspi", "2.0")
from gi.repository import Atspi


def ext(a):
    try:
        e = a.get_extents(Atspi.CoordType.SCREEN)
        return (e.x, e.y, e.width, e.height)
    except Exception:
        return None


hits = []


def walk(a, d=0):
    if d > 25:
        return
    try:
        r = a.get_role_name()
        n = a.get_name() or ""
    except Exception:
        return
    if "stop" in n.lower() or r in ("push button", "button"):
        hits.append((r, n, ext(a)))
    try:
        cnt = a.get_child_count()
    except Exception:
        cnt = 0
    for i in range(min(cnt, 60)):
        try:
            c = a.get_child_at_index(i)
        except Exception:
            c = None
        if c is not None:
            walk(c, d + 1)


desk = Atspi.get_desktop(0)
for i in range(desk.get_child_count()):
    app = desk.get_child_at_index(i)
    if app is not None:
        walk(app)

print("button-ish nodes:")
for r, n, e in hits:
    print("  %-14s %-20r %s" % (r, n[:20], e))
# propose a click target for anything named stop
for r, n, e in hits:
    if "stop" in n.lower() and e:
        cx, cy = e[0] + e[2] // 2, e[1] + e[3] // 2
        print("CLICK_TARGET %d %d" % (cx, cy))