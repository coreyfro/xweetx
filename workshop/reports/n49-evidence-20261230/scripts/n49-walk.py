#!/usr/bin/env python3
"""n49-walk.py — the N49 join check (N48 UI path, 2026-12-30).

Recursive D-Bus walk over every Telepathy connection on this session bus
(registered AND hidden names), printing every Group(MUC)/Tubes/StreamTube/
DBusTube channel: the MUC room with its members and pending members, and the
tube channels with their properties. Shape: n46-members.py, generalised from
one hard-coded aid to every channel, plus a TargetID substring filter.

Run as olpc inside the session bus context (session_env). Usage:
    n49-walk.py [targetid-substring]
"""
import re
import sys

import dbus

bus = dbus.SessionBus()
SUBSTR = sys.argv[1] if len(sys.argv) > 1 else ""
GRP = "org.freedesktop.Telepathy.Channel.Interface.Group"
CH = "org.freedesktop.Telepathy.Channel"
CT_NAMES = {2: "Group(MUC)", 4: "Tubes", 5: "StreamTube", 6: "DBusTube"}
# This MC build reports ChannelType as the new-style interface string
# (e.g. org.freedesktop.Telepathy.Channel.Type.Tubes) instead of the
# classic integer; map both shapes. (2026-12-30 re-measure run.)
CT_STR = {"org.freedesktop.Telepathy.Channel.Type.Group": 2,
          "org.freedesktop.Telepathy.Channel.Type.Tubes": 4,
          "org.freedesktop.Telepathy.Channel.Type.StreamTube": 5,
          "org.freedesktop.Telepathy.Channel.Type.DBusTube": 6}
seen = set()


def is_conn(name):
    if "ConnectionManager" in name:
        return False
    return (name.startswith("org.freedesktop.Telepathy.Connection.")
            or ".Telepathy.Connection." in name)


def props_of(name, path):
    try:
        tif = dbus.Interface(bus.get_object(name, path),
                             dbus.PROPERTIES_IFACE)
        return {str(k): tif.Get(CH, str(k)) for k in tif.GetAll(CH)}
    except Exception:  # noqa: BLE001 - not a channel node, or unreadable
        return {}


def walk(name, path, depth):
    if depth > 12 or path in seen:
        return
    seen.add(path)
    try:
        xml = dbus.Interface(bus.get_object(name, path),
                             dbus.INTROSPECTABLE_IFACE).Introspect()
    except Exception:  # noqa: BLE001
        return
    p = props_of(name, path)
    ct = p.get("ChannelType")
    try:
        ct = CT_STR.get(str(ct))
        if ct is None:
            ct = int(ct)
    except (TypeError, ValueError):
        ct = None
    tgt = str(p.get("TargetID", ""))
    if ct in (2, 4, 5, 6) and (not SUBSTR or SUBSTR in tgt):
        print("CHANNEL %s%s  type=%s(%s)  TargetID=%r" %
              (name, path, ct, CT_NAMES.get(ct, "?"), tgt))
        if ct == 2:
            g = dbus.Interface(bus.get_object(name, path), GRP)
            for call in ("GetMembers", "GetLocalPendingMembers",
                         "GetRemotePendingMembers", "GetSelfHandle"):
                try:
                    r = getattr(g, call)()
                    r = sorted(str(x) for x in r) \
                        if hasattr(r, "__iter__") else r
                    print("  %s = %s" % (call, r))
                except Exception as e:  # noqa: BLE001
                    print("  %s err: %s" % (call, str(e)[:120]))
        elif ct == 4:
            for ch in p.get("Channels", []):
                ch = str(ch)
                print("  TUBE %s" % ch)
                for k, v in sorted(props_of(name, ch).items()):
                    print("    %s = %r" % (k, v))
        elif ct in (5, 6):
            for k, v in sorted(p.items()):
                print("  %s = %r" % (k, v))
    for kid in re.findall(r'<node name="([^"]+)"', xml):
        walk(name, path.rstrip("/") + "/" + kid, depth + 1)


found_conn = False
for name in sorted(bus.list_names()):
    if not is_conn(name):
        continue
    found_conn = True
    print("CONNECTION %s" % name)
    walk(name, "/", 0)

if not found_conn:
    print("NO TELEPATHY CONNECTIONS ON THIS BUS")