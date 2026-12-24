#!/usr/bin/env python3
# chat-probe.py — K1/Q3 bounded Chat check (A-58, 2026-12-14).
# Walks the ENTIRE AT-SPI desktop (every app, every frame, every descendant),
# prints every node INLINE (role-err/count-err/ext-err printed, never skipped —
# a silent skip hid evidence in earlier hunts), and flags:
#   HIT    : role/name/desc suggests the Chat bottom Gtk.Entry or the
#            "Off-line / Share, or invite someone." alert
#   OFFSCR : extents outside the 1200x900 screen or the INT_MIN sentinel
#            (-2147483648), i.e. placed off-screen by a wrong _chat_height
# Usage (on the card, Chat window open):
#   su olpc -c "DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=<jarabe.main's addr> python3 /tmp/chat-probe.py"
# PITFALLS (learned 2026-12-14 K1 run, workshop/reports/k1-q3-bounded-chat-check-2026-12-14.md):
#   - Run it as the SESSION USER (olpc) with the session bus. As root, with DISPLAY=:0,
#     Atspi.get_desktop(0) sees an EMPTY registry (3 unnamed [invalid] apps) — worthless.
#   - A probe file pushed as root needs chmod 644 or olpc gets Permission denied.
#   - The DBUS address: tr '\0' '\n' < /proc/$(pgrep -f jarabe.main)/environ | grep DBUS_SESSION
# Stdlib + PyGObject/Atspi only (both present on the card); copy via SSH pipe (no scp on dropbear).
import re
import gi
gi.require_version('Atspi', '2.0')
from gi.repository import Atspi

SCREEN_W, SCREEN_H = 1200, 900
HIT_RE = re.compile(r'off-?line|share, or invite|invite someone|entry|chat', re.I)
ENTRY_ROLES = {'entry', 'text', 'password text', 'dialog', 'alert', 'internal frame', 'panel'}

hits = []
offscreen = []

def ext_of(acc):
    try:
        e = acc.get_extents(Atspi.CoordType.SCREEN)
        return e.x, e.y, e.width, e.height, ''
    except Exception as ex:
        return None, None, None, None, '<ext-err:%s>' % ex

def walk(acc, depth, path):
    try:
        role = acc.get_role_name()
    except Exception as ex:
        print('  ' * min(depth, 14) + '<role-err:%s>' % ex, flush=True)
        return
    try:
        name = acc.get_name()
    except Exception:
        name = '?'
    try:
        desc = acc.get_description() or ''
    except Exception:
        desc = ''
    x, y, w, h, eerr = ext_of(acc)
    ext = ('@(%s,%s %sx%s)' % (x, y, w, h)) if x is not None else eerr
    states = ''
    try:
        ss = acc.get_state_set()
        flags = []
        for st in (Atspi.StateType.SHOWING, Atspi.StateType.VISIBLE,
                   Atspi.StateType.SENSITIVE, Atspi.StateType.ENABLED):
            if ss.contains(st):
                flags.append(st.value_nick)
        states = ' [' + ','.join(flags) + ']' if flags else ''
    except Exception:
        pass
    line = '  ' * min(depth, 14) + '[%s] %r %s%s' % (role, name, ext, states)
    if desc:
        line += ' desc=%r' % desc[:80]
    print(line, flush=True)
    blob = '%s %s %s' % (role, name, desc)
    if role in ENTRY_ROLES or HIT_RE.search(blob):
        hits.append(line.strip())
    if x is not None and (x < 0 or y < 0 or x + w > SCREEN_W or y + h > SCREEN_H
                          or abs(x) > 100000 or abs(y) > 100000):
        offscreen.append(line.strip())
    try:
        n = acc.get_child_count()
    except Exception as ex:
        print('  ' * min(depth, 14) + '<count-err:%s>' % ex, flush=True)
        return
    for i in range(n):
        try:
            ch = acc.get_child_at_index(i)
        except Exception as ex:
            print('  ' * min(depth + 1, 14) + '<child-err:%s>' % ex, flush=True)
            continue
        if ch is not None:
            walk(ch, depth + 1, path + '/' + str(i))

desktop = Atspi.get_desktop(0)
print('=== FULL DESKTOP WALK (chat-probe) ===', flush=True)
for i in range(desktop.get_child_count()):
    app = desktop.get_child_at_index(i)
    try:
        an = app.get_name()
    except Exception:
        an = '?'
    print('--- app[%d] %r ---' % (i, an), flush=True)
    if app is not None:
        walk(app, 0, str(i))
print('=== HITS (entry/alert/chat-name candidates) ===', flush=True)
for hline in hits:
    print(hline, flush=True)
if not hits:
    print('(none)', flush=True)
print('=== OFF-SCREEN / SENTINEL EXTENTS ===', flush=True)
for oline in offscreen:
    print(oline, flush=True)
if not offscreen:
    print('(none)', flush=True)
print('=== END ===', flush=True)