#!/usr/bin/env python3
# atspi-states.py — dump roles/names/extents/STATES for interactive widgets (N46 (d) diagnosis).
import sys
import gi
gi.require_version('Atspi', '2.0')
from gi.repository import Atspi

STATES = ['SENSITIVE', 'ENABLED', 'SHOWING', 'VISIBLE', 'FOCUSABLE', 'FOCUSED',
          'CHECKED', 'ACTIVE', 'SELECTED', 'INSULATOR']

def ext(a):
    try:
        e = a.get_extents(Atspi.CoordType.SCREEN)
        return '%d,%d,%d,%d' % (e.x, e.y, e.width, e.height)
    except Exception:
        return '-'

def states(a):
    try:
        ss = a.get_state_set()
        out = []
        for s in STATES:
            st = getattr(Atspi.StateType, s, None)
            if st is not None and ss.contains(st):
                out.append(s)
        return ','.join(out)
    except Exception:
        return 'ERR'

INTEREST = ('button', 'menu button', 'push button', 'toggle button', 'radio button',
            'label', 'tool bar', 'frame', 'filler', 'panel')

def walk(a, depth, budget):
    if depth > 12 or budget[0] > 9000:
        return
    budget[0] += 1
    try:
        role = a.get_role_name()
        nm = (a.get_name() or '').replace('\n', ' / ')[:60]
    except Exception:
        return
    if role in INTEREST:
        print('%d|%s|%s|%s|%s' % (depth, role, nm, ext(a), states(a)))
        sys.stdout.flush()
    try:
        n = a.get_child_count()
    except Exception:
        n = 0
    for i in range(n):
        try:
            c = a.get_child_at_index(i)
            if c is not None:
                walk(c, depth + 1, budget)
        except Exception:
            pass

desktop = Atspi.get_desktop(0)
for i in range(desktop.get_child_count()):
    try:
        app = desktop.get_child_at_index(i)
        nm = app.get_name() or '?'
    except Exception:
        continue
    if nm in ('metacity',):
        continue
    print('## APP %s' % nm)
    walk(app, 0, [0])
