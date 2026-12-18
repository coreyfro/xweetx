#!/usr/bin/env python3
"""d36-cells.py — print VISIBLE table cells (x y name) under the AT-SPI frame
named "Journal" (fallback: all frames). Fast targeted walk — used to see what
the Journal list is showing after scroll/search actions. Run as session user.
"""
import sys
import time

import gi
gi.require_version('Atspi', '2.0')
from gi.repository import Atspi

Atspi.init()
desktop = Atspi.get_desktop(0)
seen = [0]
out = []


def collect_cells(a, depth):
    if depth > 16 or seen[0] > 8000:
        return
    seen[0] += 1
    try:
        role = a.get_role_name()
    except Exception:
        return
    if role == 'table cell':
        try:
            e = a.get_extents(Atspi.CoordType.SCREEN)
            nm = (a.get_name() or '').replace('\n', ' ')[:70]
            if e.x > -100000 and e.y >= 0 and e.y <= 900 and e.width > 0:
                out.append((e.y, e.x, nm))
        except Exception:
            pass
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
            collect_cells(c, depth + 1)


def frame_name(f):
    try:
        return f.get_name() or ''
    except Exception:
        return ''


targets = []
for i in range(desktop.get_child_count()):
    app = desktop.get_child_at_index(i)
    if app is None:
        continue
    try:
        for j in range(app.get_child_count()):
            ch = app.get_child_at_index(j)
            if ch is None:
                continue
            try:
                if ch.get_role_name() == 'frame':
                    targets.append(ch)
            except Exception:
                pass
    except Exception:
        pass

jframes = [f for f in targets if frame_name(f).lower() == 'journal']
use = jframes if jframes else targets
t0 = time.time()
for f in use:
    collect_cells(f, 0)
out.sort()
for y, x, nm in out:
    print('CELL %d %d %s' % (x, y, nm))
print('CELLS-VISIBLE %d frames-walked %d seconds %.2f'
      % (len(out), len(use), time.time() - t0))