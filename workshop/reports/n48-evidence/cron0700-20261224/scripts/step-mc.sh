#!/bin/sh
# c0700 B: where is the Calculate channel held? MC5 pending approvals + channel interfaces
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
su -s /bin/sh olpc -c "$RUN python3 - <<'PYEOF'
import dbus
bus = dbus.SessionBus()
# Mission Control 5: pending approvals
for svc in ('org.freedesktop.Telepathy.MissionControl5',):
    try:
        o = bus.get_object(svc, '/org/freedesktop/Telepathy/MissionControl')
        p = dbus.Interface(o, 'org.freedesktop.DBus.Properties')
        iface = 'org.freedesktop.Telepathy.MissionControl'
        for prop in ('PendingApprovals', 'AutoAllowGroups', 'DefaultApprover'):
            try:
                print('MC', prop, '=', p.Get(iface, prop))
            except Exception as e:
                print('MC', prop, 'err:', str(e)[:80])
    except Exception as e:
        print('MC err:', str(e)[:100])
# The MucChannel/5 object: interfaces + key props
ch = '/org/freedesktop/Telepathy/Connection/salut/local_xmpp/decca7bf/MucChannel/5'
try:
    o = bus.get_object('org.freedesktop.Telepathy.Connection.salut.local_xmpp.decca7bf', ch)
    intros = dbus.Interface(o, 'org.freedesktop.DBus.Introspectable').Introspect()
    import re
    ifaces = re.findall(r'interface name=\"([^\"]+)\"', intros)
    print('CH5 interfaces:', ifaces)
    for i in ifaces:
        if 'Channel.Type' in i or i == 'org.freedesktop.Telepathy.Channel':
            try:
                p = dbus.Interface(o, 'org.freedesktop.DBus.Properties')
                for prop in p.GetAll(i):
                    v = p.Get(i, prop)
                    sv = str(v)
                    if len(sv) < 120: print('  ', i.split('.')[-1], prop, '=', sv)
            except Exception as e:
                print('  props err', i, str(e)[:60])
except Exception as e:
    print('CH5 err:', str(e)[:100])
PYEOF" 2>&1 | head -40
