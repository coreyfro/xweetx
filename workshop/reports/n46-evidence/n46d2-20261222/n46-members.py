#!/usr/bin/env python3
# n46-members.py — GetMembers on the wr1 channels (N46 (d) evidence).
# Recursive D-Bus walk (tp-probe.py shape); runs as olpc in the guest.
import dbus, re, sys

bus = dbus.SessionBus()
AID = "n46_wr1_1797944223"
GRP = "org.freedesktop.Telepathy.Channel.Interface.Group"
seen = set()
hits = []

def walk(name, path, depth):
    if depth > 9 or path in seen:
        return
    seen.add(path)
    try:
        xml = dbus.Interface(bus.get_object(name, path),
                             dbus.INTROSPECTABLE_IFACE).Introspect()
    except Exception:
        return
    try:
        tif = dbus.Interface(bus.get_object(name, path),
                             "org.freedesktop.DBus.Properties")
        tgt = str(tif.Get("org.freedesktop.Telepathy.Channel", "TargetID"))
        if tgt == AID:
            hits.append((name, path))
    except Exception:
        pass
    for kid in re.findall(r'<node name="([^"]+)"', xml):
        walk(name, path.rstrip("/") + "/" + kid, depth + 1)

for name in bus.list_names():
    if ".Telepathy.Connection." in name:
        walk(name, "/", 0)

print(f"WR1-CHANNELS-FOUND={len(hits)}")
for name, path in hits:
    print(f"CHANNEL {name}{path}")
    g = dbus.Interface(bus.get_object(name, path), GRP)
    for call in ("GetMembers", "GetLocalPendingMembers",
                 "GetRemotePendingMembers", "GetSelfHandle"):
        try:
            r = getattr(g, call)()
            r = sorted(str(x) for x in r) if hasattr(r, "__iter__") else r
            print(f"  {call} = {r}")
        except Exception as e:
            print(f"  {call} err: {str(e)[:120]}")
