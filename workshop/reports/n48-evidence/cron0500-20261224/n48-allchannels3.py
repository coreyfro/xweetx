#!/usr/bin/env python3
# cron-0500 v3: list ALL Telepathy channels; each property guarded separately
import dbus, re, sys
bus = dbus.SessionBus()
tpnames = [n for n in bus.list_names() if ".Telepathy.Connection." in n]
print("DIAG telepathy-conn-names=%d" % len(tpnames))
seen = set()
def prop(tif, p):
    try: return str(tif.Get("org.freedesktop.Telepathy.Channel", p))
    except Exception: return "?"
def walk(name, path, depth):
    if depth > 9 or path in seen: return
    seen.add(path)
    try:
        xml = dbus.Interface(bus.get_object(name, path), dbus.INTROSPECTABLE_IFACE).Introspect()
    except Exception: return
    try:
        tif = dbus.Interface(bus.get_object(name, path), "org.freedesktop.DBus.Properties")
        print("CH %s TargetID=%s Type=%s Obj=%s" % (path, prop(tif, "TargetID"), prop(tif, "ChannelType"), prop(tif, "ObjectType")))
    except Exception: pass
    for kid in re.findall(r'<node name="([^"]+)"', xml):
        walk(name, path.rstrip("/") + "/" + kid, depth + 1)
for name in tpnames:
    walk(name, "/", 0)