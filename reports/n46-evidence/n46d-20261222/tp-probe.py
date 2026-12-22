#!/usr/bin/env python3
# tp-probe.py — walk Telepathy D-Bus objects, print channel state (N46 (d) evidence).
import dbus
bus = dbus.SessionBus()
names = [n for n in bus.list_names() if ('Telepathy' in n or 'mission' in n.lower() or 'mc5' in n.lower())]
seen = set()
def walk(name, path, depth):
    if depth > 9 or path in seen:
        return
    seen.add(path)
    try:
        iface = dbus.Interface(bus.get_object(name, path), dbus.INTROSPECTABLE_IFACE)
        xml = iface.Introspect()
    except Exception:
        return
    d = dbus.lowlevel.Message()  # cheap parse via introspection below
    import re
    nodes = re.findall(r'<node name="([^"]+)"', xml)
    ifs = re.findall(r'interface name="org.freedesktop.Telepathy.Channel"', xml)
    if ifs:
        props = {}
        for prop in ('ChannelType', 'TargetID', 'InitiatorID', 'Requested',
                     'Members', 'RemotePendingMembers', 'LocalPendingMembers'):
            try:
                p = dbus.Interface(bus.get_object(name, path),
                                   'org.freedesktop.DBus.Properties')
                props[prop] = p.Get('org.freedesktop.Telepathy.Channel', prop)
            except Exception as e:
                props[prop] = 'err:%s' % str(e)[:40]
        print('CHANNEL %s' % path)
        for k, v in props.items():
            print('  %s = %s' % (k, v))
    for nd in nodes:
        walk(name, path.rstrip('/') + '/' + nd, depth + 1)
import sys
for n in names:
    print('WALK %s' % n, file=sys.stderr)
    walk(n, '/org/freedesktop/Telepathy', 0)
    walk(n, '/', 1)
print('PROBE-DONE names=%d' % len(names))
