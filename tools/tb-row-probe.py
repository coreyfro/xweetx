#!/usr/bin/env python3
"""tb-row-probe.py — dump the FULL AT-SPI tree of the TurtleBlocks window.

Prints every descendant of TB's frame with role, name, screen extents and
description, printing errors INLINE instead of skipping (a silent skip is how
the cron-1030 F1 hunt lost its first two probes: the chooser widget never
appears in a tree that drops error nodes).

Context: cron-1030 run, 2026-12-14 (workshop/reports/cron1030-turtleblocks-chat-
2026-12-14.md) — TurtleBlocks toolbar buttons un-actuable by XTEST at the
reported AT-SPI extents (Finding F1); the rendered toolbar did not match the
AT-SPI extents, so the tree dump with per-node extents is the evidence path.

Usage (on the card, TB window open):
    DISPLAY=:0 python3 tb-row-probe.py

Matches application 'sugar-activity3', frame 'TurtleBlocks Activity'.
Stdlib + PyGObject/Atspi only (both present on the card); copy over with an
SSH pipe — the card's dropbear has no scp.
"""
import gi
gi.require_version('Atspi', '2.0')
from gi.repository import Atspi

def ext(acc):
    try:
        c = acc.get_component_iface() if hasattr(acc, 'get_component_iface') else None
        e = acc.get_extents(Atspi.CoordType.SCREEN)
        return f"@({e.x},{e.y} {e.width}x{e.height})"
    except Exception as ex:
        return f"<ext-err:{ex}>"

def walk(acc, depth):
    try:
        role = acc.get_role_name()
    except Exception as ex:
        print('  ' * depth + f'<role-err:{ex}>')
        return
    try:
        name = acc.get_name()
    except Exception:
        name = '?'
    try:
        tip = acc.get_description() or ''
    except Exception:
        tip = ''
    line = '  ' * depth + f'[{role}] {name!r} {ext(acc)}'
    if tip:
        line += f' desc={tip[:60]!r}'
    print(line, flush=True)
    try:
        n = acc.get_child_count()
    except Exception as ex:
        print('  ' * depth + f'<count-err:{ex}>')
        return
    for i in range(n):
        try:
            ch = acc.get_child_at_index(i)
        except Exception as ex:
            print('  ' * (depth+1) + f'<child-err:{ex}>')
            continue
        if ch is not None:
            walk(ch, depth + 1)

desktop = Atspi.get_desktop(0)
for i in range(desktop.get_child_count()):
    app = desktop.get_child_at_index(i)
    try:
        an = app.get_name()
    except Exception:
        continue
    if an != 'sugar-activity3':
        continue
    for j in range(app.get_child_count()):
        fr = app.get_child_at_index(j)
        try:
            fn = fr.get_name()
        except Exception:
            continue
        if fn != 'TurtleBlocks Activity':
            continue
        print(f'=== {an}/{fn} full tree ===', flush=True)
        walk(fr, 0)