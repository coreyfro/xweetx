#!/usr/bin/env python3
"""d56-atspi.py — D56: AT-SPI tree queries for the vxo guest (session user).

Subcommands (prefixed lines, guest-clock epochs; run with session.env sourced):
  tree [--budget N] [--maxd D]
      Condensed full-desktop dump, no extents (the slow part under TCG):
      "NODE <depth> <role> <name!r> <desc!r>" per node, then
      "TREE-DONE <epoch> <nodes> <truncated>".
  find NAME [NAME ...]
      Nodes whose accessible name matches a target (case-insensitive exact
      first, substring fallback). Extents are queried ONLY on matches:
      "FIND <target> | <role> | <name> | <desc60> | x,y,w,h | <epoch>"
      then "FIND-DONE <epoch> <nodes> <matches> <per-target counts>".
  probe TITLE [ALTNAME ...]
      Locate frames whose name matches TITLE (or any ALT), walk the first
      match's subtree and report, with encounter epochs:
        "PROBE-BEGIN <epoch>"
        "FRAME-MATCH <name> | app=<application name>"
        or "FRAME-NOMATCH" + one "FRAMES-CANDIDATE <app> | <name>" per frame
           seen at any depth (diagnostic for the driver to retry by name)
        "TOOLBAR <epoch> <name> <nchildren> <depth>"   (every tool bar node)
        "STOPBTN <epoch> <name> <desc> | x,y,w,h"      (push button w/ stop)
        "ALERT <epoch> <role> <name> <desc>"           (alert/dialog nodes)
        "PROBE-DONE <epoch> <nodes> <toolbars> <stopbtns> <alerts> <trunc>"
      The FIRST TOOLBAR line's epoch is the "toolbar reachable in AT-SPI"
      moment (encounter time during the walk — an upper bound on the true
      appearance time, bounded by the poll interval; VM harness convention,
      same as D41's rows-walks).
  hasframe TITLE [ALTNAME ...]
      "HASFRAME <n> <epoch>" (+ one "HASFRAME-NAME <name>" per match).

Exit 2 + "<CMD> FATAL ..." when Atspi / the accessibility bus is absent.
Node budgets keep every call bounded under TCG.
"""
import sys
import time

import gi
gi.require_version('Atspi', '2.0')
from gi.repository import Atspi

MAXD = 18
BUDGET = 6000
SEEN = [0]
TRUNC = [0]


def ep():
    return '%.3f' % time.time()


def safe(a, meth, *args):
    try:
        return meth(*args)
    except Exception:
        return None


def norm(s):
    """lower + strip space/-/_ — for comparing ACT keys ('TurtleBlocks')
    against real frame names ('Turtle Blocks Activity')."""
    return (s or '').lower().replace(' ', '').replace('-', '').replace('_', '')


def clip(s, n=60):
    if s is None:
        return ''
    s = str(s).replace('\n', ' ').replace('\t', ' ').replace('|', '/')
    return s[:n]


def extents_of(a):
    # PROVEN PATTERN (tools/o12-session/py/find_node.py, card+VM):
    # get_extents returns an object with .x/.y/.width/.height — NOT a tuple.
    try:
        e = a.get_extents(Atspi.CoordType.SCREEN)
        return '%d,%d,%d,%d' % (e.x, e.y, e.width, e.height)
    except Exception:
        return '?,?,?,?'


def children(a):
    n = safe(a, a.get_child_count) or 0
    out = []
    for i in range(n):
        c = safe(a, a.get_child_at_index, i)
        if c is not None:
            out.append(c)
    return out


def walk(a, depth, visitor):
    """Depth-first; visitor(a, role, name, desc, depth) -> False to prune."""
    if SEEN[0] >= BUDGET:
        TRUNC[0] = 1
        return
    SEEN[0] += 1
    if depth > MAXD:
        TRUNC[0] = 1
        return
    role = safe(a, a.get_role_name) or '?'
    name = safe(a, a.get_name) or ''
    desc = safe(a, a.get_description) or ''
    if visitor(a, role, name, desc, depth) is False:
        return
    for c in children(a):
        walk(c, depth + 1, visitor)


def init():
    try:
        Atspi.init()
        desktop = Atspi.get_desktop(0)
    except Exception as e:
        print('%s FATAL atspi: %r' % (CMD, e))
        sys.exit(2)
    return desktop


cmds = sys.argv[1:]
if not cmds:
    print('ATSPI FATAL usage: tree|find|probe|hasframe ...')
    sys.exit(2)
CMD = cmds[0]


def apps(desktop):
    for i in range(safe(desktop, desktop.get_child_count) or 0):
        a = safe(desktop, desktop.get_child_at_index, i)
        if a is not None:
            yield a


if CMD == 'tree':
    args = cmds[1:]
    if '--budget' in args:
        BUDGET = int(args[args.index('--budget') + 1])
    if '--maxd' in args:
        MAXD = int(args[args.index('--maxd') + 1])
    desktop = init()

    def v(a, role, name, desc, depth):
        print('NODE %d %s %r %r' % (depth, role, clip(name, 40), clip(desc, 40)))
        return True

    for app in apps(desktop):
        walk(app, 0, v)
    print('TREE-DONE %s %d %d' % (ep(), SEEN[0], TRUNC[0]))

elif CMD == 'find':
    targets = cmds[1:]
    if not targets:
        print('find FATAL need at least one NAME')
        sys.exit(2)
    desktop = init()
    tl = [t.lower() for t in targets]
    matches = {t: 0 for t in targets}

    def v(a, role, name, desc, depth):
        nl = (name or '').lower()
        if not nl:
            return True
        for t, tlow in zip(targets, tl):
            if nl == tlow or tlow in nl:
                matches[t] += 1
                print('FIND %s | %s | %s | %s | %s | %s'
                      % (t, role, clip(name, 40), clip(desc, 40),
                         extents_of(a), ep()))
        return True

    for app in apps(desktop):
        walk(app, 0, v)
    print('FIND-DONE %s %d %d %s' % (ep(), SEEN[0], sum(matches.values()),
                                      ' '.join('%s=%d' % kv for kv in matches.items())))

elif CMD == 'probe':
    titles = cmds[1:]
    if not titles:
        print('probe FATAL need TITLE')
        sys.exit(2)
    desktop = init()
    print('PROBE-BEGIN %s' % ep())
    tl = [norm(t) for t in titles]
    found = []

    def frame_visitor(a, role, name, desc, depth):
        if role == 'frame':
            found.append((a, name or '', depth))
        return True

    # shallow pass first (frames normally sit at app level)
    for app in apps(desktop):
        for c in children(app):
            role = safe(c, c.get_role_name) or ''
            name = safe(c, c.get_name) or ''
            if role == 'frame':
                found.append((c, name, 1))
    if not found:
        for app in apps(desktop):
            walk(app, 0, frame_visitor)

    match = None
    for a, name, depth in found:
        nl = norm(name)
        for t, tlow in zip(titles, tl):
            if nl == tlow or tlow in nl:
                match = (a, name, t)
                break
        if match:
            break
    if not match:
        print('FRAME-NOMATCH')
        for a, name, depth in found[:20]:
            appname = ''
            print('FRAMES-CANDIDATE %s | %s' % (clip(name, 40), ''))
        print('PROBE-DONE %s %d 0 0 0 %d' % (ep(), SEEN[0], TRUNC[0]))
        sys.exit(0)
    ma, mname, mtarget = match
    print('FRAME-MATCH %s | target=%s' % (clip(mname, 40), mtarget))

    ntb = [0]
    nsb = [0]
    na = [0]
    nbtn = [0]

    def pv(a, role, name, desc, depth):
        if role == 'tool bar':
            ntb[0] += 1
            print('TOOLBAR %s %s %s %d' % (ep(), clip(name, 30),
                                           safe(a, a.get_child_count) or 0, depth))
        elif role in ('button', 'push button', 'toggle button', 'radio button'):
            # NB: 'button' FIRST-CLASS — this stack's get_role_name() returns
            # 'button' for plain tool buttons (the Stop button is
            # "button 'Stop'", tree dump 2026-12-19); filtering only on
            # 'push button' hid it AND every other toolbar button, so both
            # the name match and the position fallback saw just the 4
            # view-toggle buttons (deg/rad, sci/eng, …) instead of Stop.
            blob = ((name or '') + ' ' + (desc or '')).lower()
            if 'stop' in blob:
                nsb[0] += 1
                print('STOPBTN %s %s %s | %s' % (ep(), clip(name, 30),
                                                 clip(desc, 30), extents_of(a)))
            # inventory EVERY button: GTK tooltips do not reliably reach ATK
            # name/description, so the driver also identifies Stop by position
            # (rightmost toolbar button — the toolkit inserts it at -1).
            if nbtn[0] < 60:
                nbtn[0] += 1
                print('TB-BTN %s %s %s %s | %s' % (ep(), role, clip(name, 20),
                                                   clip(desc, 20), extents_of(a)))
        elif role in ('alert', 'dialog', 'message dialog', 'popup'):
            na[0] += 1
            print('ALERT %s %s %s %s' % (ep(), role, clip(name, 30), clip(desc, 40)))
        return True

    walk(ma, 0, pv)
    print('PROBE-DONE %s %d %d %d %d %d' % (ep(), SEEN[0], ntb[0],
                                             nsb[0], na[0], TRUNC[0]))

elif CMD == 'hasframe':
    titles = cmds[1:]
    if not titles:
        print('hasframe FATAL need TITLE')
        sys.exit(2)
    desktop = init()
    # NORMALISE both sides (module-level norm): callers pass ACT keys like
    # 'TurtleBlocks' while frame names read 'Turtle Blocks Activity' —
    # plain substring matching would miss those (calibrate-run lesson).
    tl = [norm(t) for t in titles]
    n = 0
    for app in apps(desktop):
        for c in children(app):
            role = safe(c, c.get_role_name) or ''
            name = safe(c, c.get_name) or ''
            if role != 'frame':
                continue
            nl = norm(name)
            for t, tlow in zip(titles, tl):
                if nl == tlow or tlow in nl:
                    n += 1
                    print('HASFRAME-NAME %s' % clip(name, 40))
                    break
    print('HASFRAME %d %s' % (n, ep()))

elif CMD == 'extents':
    args = cmds[1:]
    if '--budget' in args:
        BUDGET = int(args[args.index('--budget') + 1])
    SHOWING = '--showing' in args   # A-93: skip nodes inside hidden windows
    desktop = init()

    def v(a, role, name, desc, depth):
        if SHOWING:
            try:
                if not a.get_state_set().contains(Atspi.StateType.SHOWING):
                    return True
            except Exception:
                pass   # fail-open on errors (find_node.py pattern)
        print('EXT %d %s %s %s' % (depth, role, extents_of(a),
                                   clip(name, 30).replace(' ', '_')))
        return True

    for app in apps(desktop):
        walk(app, 0, v)
    print('EXTENTS-DONE %s %d %d' % (ep(), SEEN[0], TRUNC[0]))

elif CMD == 'frames':
    # SHALLOW on purpose: Sugar frames are direct children of the application
    # objects (depth 1); a full walk costs many D-Bus round-trips under TCG.
    desktop = init()
    n = 0
    for app in apps(desktop):
        aname = safe(app, app.get_name) or ''
        for c in children(app):
            role = safe(c, c.get_role_name) or ''
            if role == 'frame':
                n += 1
                name = safe(c, c.get_name) or ''
                print('FRAME %s | app=%s' % (clip(name, 40) or '<unnamed>', aname))
    print('FRAMES-DONE %s %d' % (ep(), n))

else:
    print('%s FATAL unknown subcommand' % CMD)
    sys.exit(2)