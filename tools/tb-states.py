#!/usr/bin/env python3
"""tb-states.py — AT-SPI state audit of every button-like widget in TurtleBlocks.

Prints SENSITIVE/SHOWING/VISIBLE/ENABLED/FOCUSABLE/CHECKED plus screen
extents for every button, radio button, toggle button and menu item under
TB's frame. The question it answers (cron-1030, Finding F1): were the
toolbar buttons actually sensitive and showing when the injected XTEST
clicks at their reported centers did nothing?

Usage (on the card, TB window open):
    DISPLAY=:0 python3 tb-states.py

Stdlib + PyGObject/Atspi only; copy over with an SSH pipe (no scp on the
card's dropbear).
"""
import gi
gi.require_version('Atspi', '2.0')
from gi.repository import Atspi

def states(acc):
    try:
        ss = acc.get_state_set()
    except Exception as ex:
        return f'<state-err:{ex}>'
    out = []
    for st in (Atspi.StateType.SENSITIVE, Atspi.StateType.SHOWING,
               Atspi.StateType.VISIBLE, Atspi.StateType.ENABLED,
               Atspi.StateType.FOCUSABLE, Atspi.StateType.CHECKED):
        try:
            if ss.contains(st):
                out.append(str(st).split('.')[-1])
        except Exception:
            pass
    return ','.join(out) if out else 'NONE'

def ext(acc):
    try:
        e = acc.get_extents(Atspi.CoordType.SCREEN)
        return f"@({e.x},{e.y} {e.width}x{e.height})"
    except Exception:
        return '?'

def walk(acc, depth):
    try:
        role = acc.get_role_name()
        name = acc.get_name()
    except Exception:
        return
    if role in ('button', 'radio button', 'toggle button', 'menu item'):
        print(f'[{role}] {name!r} {ext(acc)} states={states(acc)}', flush=True)
    try:
        n = acc.get_child_count()
    except Exception:
        return
    for i in range(n):
        try:
            ch = acc.get_child_at_index(i)
        except Exception:
            continue
        if ch is not None:
            walk(ch, depth + 1)

desktop = Atspi.get_desktop(0)
for i in range(desktop.get_child_count()):
    app = desktop.get_child_at_index(i)
    try:
        if app.get_name() != 'sugar-activity3':
            continue
    except Exception:
        continue
    for j in range(app.get_child_count()):
        fr = app.get_child_at_index(j)
        try:
            if fr.get_name() != 'TurtleBlocks Activity':
                continue
        except Exception:
            continue
        walk(fr, 0)