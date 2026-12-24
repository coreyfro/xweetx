#!/usr/bin/env python3
"""find_node.py — locate Atspi nodes whose name contains a needle; print
role + screen extents so the caller can click them. Generalised from
workshop/reports/k15-read-evidence-2026-12-16/atspi-find-k15.py (proven on the card).

MUST run as the session user with the session bus (as root Atspi sees an
empty registry — chat-probe lesson).

usage: find_node.py NEEDLE [max_depth]
prints one line per hit:  HIT <x> <y> <w> <h> <role> <name>
  GEOMETRY FIRST, as four bare integers ($2..$5 after the literal HIT): roles
  like "table_cell" (spaces -> underscores) and names with newlines would
  shift positional-field parsing if they came first (A-92 finding: a two-word
  role made every scripted click land on the wrong row). The name is the
  remainder of the line, sanitised to one line.
plus a final census line: CENSUS apps=<n> frames=<n> total=<n>
exit 0 on >=1 hit, 1 on none.
"""
import sys

import gi
gi.require_version("Atspi", "2.0")
from gi.repository import Atspi

NEEDLE_ARGS = [a for a in sys.argv[1:] if not a.startswith("--")]
SHOWING = "--showing" in sys.argv  # only hits whose AT-SPI state says SHOWING
NEEDLE = NEEDLE_ARGS[0] if NEEDLE_ARGS else ""
MAXD = int(NEEDLE_ARGS[1]) if len(NEEDLE_ARGS) > 1 else 25
hits = []
census = {"apps": 0, "frames": 0, "total": 0}


def ext_of(acc):
    try:
        e = acc.get_extents(Atspi.CoordType.SCREEN)
        return (e.x, e.y, e.width, e.height)
    except Exception:
        return None


def walk(acc, depth):
    if depth > MAXD or len(hits) > 60 or census["total"] > 3000:
        return  # A-93: node cap — the polluted AT-SPI tree (hidden-Journal
        # widgets re-register on every xshow map) made full walks take 30-60 s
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
        # A-93: --showing skips nodes inside hidden windows (the jarabe
        # Journal window's rows stay materialised in the AT-SPI tree with
        # stale real coords after an xshow map/unmap — run 10 step 01
        # clicked such a phantom row and timed out). Fail-open on errors.
        show_ok = True
        if SHOWING:
            try:
                show_ok = acc.get_state_set().contains(Atspi.StateType.SHOWING)
            except Exception:
                show_ok = True
        if show_ok:
            e = ext_of(acc)
            if e:
                # geometry first; role space->underscore; name to one line
                nm1 = " ".join(name.split())
                hits.append((e[0], e[1], e[2], e[3], role.replace(" ", "_"), nm1))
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
    print("HIT %d %d %d %d %s %s" % h)
print("CENSUS apps=%d frames=%d total=%d"
      % (census["apps"], census["frames"], census["total"]))
sys.exit(0 if hits else 1)
