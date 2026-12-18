#!/usr/bin/env python3
"""d36-tree.py — dump the AT-SPI tree of the live session (D36 discovery).

Run as the session user with session.env sourced. Prints one line per
accessible: DEPTH|ROLE|NAME(first line)|x,y,w,h. Depth-limited (default 12)
with a node budget (default 4000) so TCG-speed walks finish.
usage: d36-tree.py [max_depth] [budget]
"""
import sys

import gi
gi.require_version('Atspi', '2.0')
from gi.repository import Atspi

MAXD = int(sys.argv[1]) if len(sys.argv) > 1 else 12
BUDGET = int(sys.argv[2]) if len(sys.argv) > 2 else 4000
seen = [0]


def ext(a):
    try:
        e = a.get_extents(Atspi.CoordType.SCREEN)
        return '%d,%d,%d,%d' % (e.x, e.y, e.width, e.height)
    except Exception:
        return '-'


def walk(a, depth):
    if depth > MAXD or seen[0] >= BUDGET:
        return
    seen[0] += 1
    try:
        nm = (a.get_name() or '').replace('\n', ' / ')[:80]
        role = a.get_role_name()
    except Exception:
        return
    print('%d|%s|%s|%s' % (depth, role, nm, ext(a)))
    sys.stdout.flush()
    try:
        n = a.get_child_count()
    except Exception:
        n = 0
    for i in range(n):
        try:
            c = a.get_child_at_index(i)
        except Exception:
            continue
        if c is not None:
            walk(c, depth + 1)


Atspi.init()
desktop = Atspi.get_desktop(0)
print('# nodes budget=%d' % BUDGET)
for i in range(desktop.get_child_count()):
    app = desktop.get_child_at_index(i)
    if app is not None:
        walk(app, 0)
print('# total nodes: %d' % seen[0])