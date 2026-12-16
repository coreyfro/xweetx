#!/usr/bin/env python3
"""atspi-k15-tree.py — find the 'K15 test PDF' entry and print its ancestor
chain (with extents) + siblings, so we can pick the real double-click target
(the entry container/icon), not just the thin title cell.
Run as olpc with DISPLAY + session bus (chat-probe lessons).
"""
import gi
gi.require_version("Atspi", "2.0")
from gi.repository import Atspi

NEEDLE = "k15"


def ext(acc):
    try:
        e = acc.get_extents(Atspi.CoordType.SCREEN)
        return (e.x, e.y, e.width, e.height)
    except Exception:
        return None


def nm(acc):
    try:
        return acc.get_name() or ""
    except Exception:
        return ""


def role(acc):
    try:
        return acc.get_role_name()
    except Exception:
        return "?"


# Walk, carrying the ancestor stack. Record the stack at the K15 hit.
found = []


def walk(acc, stack):
    if len(found) >= 3:
        return
    r = role(acc)
    name = nm(acc)
    cur = stack + [(acc, r, name, ext(acc))]
    if NEEDLE in name.lower():
        found.append(cur)
        return
    try:
        n = acc.get_child_count()
    except Exception:
        n = 0
    for i in range(min(n, 80)):
        try:
            ch = acc.get_child_at_index(i)
        except Exception:
            ch = None
        if ch is not None:
            walk(ch, cur)


desktop = Atspi.get_desktop(0)
for i in range(desktop.get_child_count()):
    app = desktop.get_child_at_index(i)
    if app is None:
        continue
    walk(app, [])

print("matches:", len(found))
for mi, chain in enumerate(found):
    print("\n=== MATCH %d ancestor chain ===" % mi)
    for depth, (acc, r, name, e) in enumerate(chain):
        print("  d=%d %-14s %-22r %s" % (depth, r, name[:22], e))
    # siblings of the deepest node (the entry row/container candidates)
    leaf = chain[-1][0]
    parent = chain[-2][0] if len(chain) >= 2 else None
    if parent is not None:
        print("  --- siblings under parent %s %r %s ---"
              % (role(parent), nm(parent)[:20], ext(parent)))
        try:
            pn = parent.get_child_count()
        except Exception:
            pn = 0
        for i in range(min(pn, 40)):
            try:
                sib = parent.get_child_at_index(i)
            except Exception:
                sib = None
            if sib is not None:
                mark = " <== K15" if sib == leaf else ""
                print("    sib[%d] %-14s %-20r %s%s"
                      % (i, role(sib), nm(sib)[:20], ext(sib), mark))