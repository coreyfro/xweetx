#!/usr/bin/env python3
"""find_node.py — locate Atspi nodes whose name contains a needle; print
role + screen extents so the caller can click them. Generalised from
reports/k15-read-evidence-2026-12-16/atspi-find-k15.py (proven on the card).

MUST run as the session user with the session bus (as root Atspi sees an
empty registry — chat-probe lesson).

usage: find_node.py NEEDLE [max_depth]
prints one line per hit:  HIT <role> <x> <y> <w> <h> <name>
plus a final census line: CENSUS apps=<n> frames=<n> total=<n>
exit 0 on >=1 hit, 1 on none.
"""
import sys

import gi
gi.require_version("Atspi", "2.0")
from gi.repository import Atspi

NEEDLE = sys.argv[1] if len(sys.argv) > 1 else ""
MAXD = int(sys.argv[2]) if len(sys.argv) > 2 else 25
hits = []
census = {"apps": 0, "frames": 0, "total": 0}


def ext_of(acc):
    try:
        e = acc.get_extents(Atspi.CoordType.SCREEN)
        return (e.x, e.y, e.width, e.height)
    except Exception:
        return None


def walk(acc, depth):
    if depth > MAXD or len(hits) > 60:
        return
    census["total"] += 1
    try:
        role = acc.get_role_name()
    except Exception:
        role = "?"
    if role == "application":
        census["apps"] += 1
    elif role == "frame":
        census["frames"] += 1
    try:
        name = acc.get_name() or ""
    except Exception:
        name = ""
    if NEEDLE.lower() in name.lower():
        e = ext_of(acc)
        if e:
            hits.append((role, e[0], e[1], e[2], e[3], name))
    try:
        n = acc.get_child_count()
    except Exception:
        n = 0
    for i in range(n):
        try:
            walk(acc.get_child_at_index(i), depth + 1)
        except Exception:
            continue


Atspi.init()
desktop = Atspi.get_desktop(0)
for i in range(desktop.get_child_count()):
    try:
        walk(desktop.get_child_at_index(i), 0)
    except Exception:
        continue

for h in hits:
    print("HIT %s %d %d %d %d %s" % h)
print("CENSUS apps=%d frames=%d total=%d"
      % (census["apps"], census["frames"], census["total"]))
sys.exit(0 if hits else 1)
