#!/usr/bin/env python3
"""atspi-find-k15.py — locate the 'K15 test PDF' Journal row on :0.

Chat-probe lessons applied: run as the SESSION USER (olpc) with the session bus
(as root, Atspi sees an empty registry). Prints every node whose name contains
'k15' (case-insensitive) with role + screen extents, plus an app/frame census
so a miss is diagnosable.
"""
import sys

import gi
gi.require_version("Atspi", "2.0")
from gi.repository import Atspi

NEEDLE = "k15"
hits = []
census = []


def ext_of(acc):
    try:
        e = acc.get_extents(Atspi.CoordType.SCREEN)
        return (e.x, e.y, e.width, e.height)
    except Exception:
        return None


def walk(acc, depth):
    if depth > 25 or len(hits) > 40:
        return
    try:
        role = acc.get_role_name()
    except Exception:
        role = "?"
    try:
        name = acc.get_name() or ""
    except Exception:
        name = ""
    if NEEDLE in name.lower():
        hits.append((role, name, ext_of(acc)))
    if role in ("frame", "window", "dialog") and depth <= 6:
        census.append((depth, role, name[:40], ext_of(acc)))
    try:
        n = acc.get_child_count()
    except Exception:
        n = 0
    for i in range(min(n, 60)):
        try:
            ch = acc.get_child_at_index(i)
        except Exception:
            ch = None
        if ch is not None:
            walk(ch, depth + 1)


desktop = Atspi.get_desktop(0)
print("desktop children (apps):", desktop.get_child_count())
for i in range(desktop.get_child_count()):
    app = desktop.get_child_at_index(i)
    if app is None:
        continue
    try:
        aname = app.get_name()
    except Exception:
        aname = "?"
    print("APP[%d]: %r" % (i, aname))
    walk(app, 0)

print("FRAMES/WINDOWS:")
for c in census:
    print("  d=%d %s %r %s" % c)
print("HITS (name contains %r):" % NEEDLE)
if not hits:
    print("  NONE — the row is not in the accessible tree")
for h in hits:
    print("  role=%s name=%r extents=%s" % h)
sys.exit(0 if hits else 2)