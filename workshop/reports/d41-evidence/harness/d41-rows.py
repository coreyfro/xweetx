#!/usr/bin/env python3
"""d41-rows.py — count seeded Journal rows in the live AT-SPI tree (D41).

Fast targeted probe for the "list painted" metric: walks the desktop WITHOUT
extents (the slow part under TCG), counts table cells whose name carries a
D36/D41 seed title, and notes how many frames named 'Journal' exist.

usage: d41-rows.py          (run as the session user, session.env sourced)
stdout one line:
  ROWS <count> <epoch.%03d> <walk_s> journal_frames=<n> nodes=<n> truncated=<0|1>

Exit 2 with 'ROWS FATAL ...' when the accessibility bus/display is absent.
"""
import re
import sys
import time

import gi
gi.require_version('Atspi', '2.0')
from gi.repository import Atspi

SEED_PAT = ('D36 entry ', 'zebraquixotic')   # substring match (run-1 proved
                                             # exactly one titled cell/row)
MAXD = 16
BUDGET = 9000
seen = [0]
count = [0]
jframes = [0]


def walk(a, depth):
    if depth > MAXD or seen[0] >= BUDGET:
        return
    seen[0] += 1
    try:
        role = a.get_role_name()
        nm = a.get_name() or ''
    except Exception:
        return
    if role == 'table cell':
        for pat in SEED_PAT:
            if pat in nm:
                count[0] += 1
                break
    elif role == 'frame' and nm.strip() == 'Journal':
        jframes[0] += 1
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


t0 = time.time()
try:
    Atspi.init()
    desktop = Atspi.get_desktop(0)
except Exception as e:
    print('ROWS FATAL %s %.3f' % (e, t0))
    sys.exit(2)

for i in range(desktop.get_child_count()):
    try:
        app = desktop.get_child_at_index(i)
    except Exception:
        continue
    if app is not None:
        walk(app, 0)

trunc = 1 if seen[0] >= BUDGET else 0
print('ROWS %d %.3f %.1f journal_frames=%d nodes=%d truncated=%d'
      % (count[0], time.time(), time.time() - t0, jframes[0], seen[0], trunc))