#!/bin/sh
# N59(a)+(b) per A-247 — READ-ONLY probes on a guest (B, or A for contrast).
# (a) DispatchOperations property of the Telepathy ChannelDispatcher (not child nodes)
# (b) org.freedesktop.Telepathy.Client.Sugar: Interfaces + ApproverChannelFilter
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "host=$(hostname) t_now=$(date -u '+%F %H:%M:%S') UTC"
su -s /bin/sh olpc -c "$RUN python3 - <<'PYEOF'
import dbus, re
bus = dbus.SessionBus()
print('=== N59(a): ChannelDispatcher ===')
try:
    d = bus.get_object('org.freedesktop.Telepathy.ChannelDispatcher',
                       '/org/freedesktop/Telepathy/ChannelDispatcher')
    intro = dbus.Interface(d, 'org.freedesktop.DBus.Introspectable').Introspect()
    print('child nodes:', re.findall(r'node name=\"([^\"]+)\"', intro))
    print('interfaces on object:', re.findall(r'interface name=\"([^\"]+)\"', intro))
    props = dbus.Interface(d, 'org.freedesktop.DBus.Properties')
    for iface in ('org.freedesktop.Telepathy.ChannelDispatcher.Interface.OperationList',
                  'org.freedesktop.Telepathy.ChannelDispatcher'):
        try:
            v = props.Get(iface, 'DispatchOperations')
            print(f'{iface}.DispatchOperations =', str(v)[:2000])
        except Exception as e:
            print(f'{iface}.DispatchOperations ERR:', str(e)[:140])
        try:
            for k, val in props.GetAll(iface).items():
                print(f'  ALLPROP {iface}.{k} =', str(val)[:600])
        except Exception as e:
            print(f'  GetAll({iface}) ERR:', str(e)[:140])
except Exception as e:
    print('dispatcher object ERR:', str(e)[:200])
print()
print('=== N59(b): Client.Sugar ===')
svc = 'org.freedesktop.Telepathy.Client.Sugar'
allnames = bus.list_names()
print('service on bus:', svc in allnames)
print('telepathy-ish names:')
for n in sorted(x for x in allnames if 'elepathy' in x or 'ugar' in x):
    print('  NAME', n)
if svc in allnames:
    c = bus.get_object(svc, '/org/freedesktop/Telepathy/Client')
    ci = dbus.Interface(c, 'org.freedesktop.DBus.Introspectable').Introspect()
    print('client interfaces:', re.findall(r'interface name=\"([^\"]+)\"', ci))
    cp = dbus.Interface(c, 'org.freedesktop.DBus.Properties')
    for iface, prop in (('org.freedesktop.Telepathy.Client', 'Interfaces'),
                        ('org.freedesktop.Telepathy.Client', 'ApproverChannelFilter'),
                        ('org.freedesktop.Telepathy.Client', 'InitiatorChannels'),
                        ('org.freedesktop.Telepathy.Client', 'RequestedChannelFilters')):
        try:
            print(f'{iface}.{prop} =', str(cp.Get(iface, prop))[:1500])
        except Exception as e:
            print(f'{iface}.{prop} ERR:', str(e)[:140])
print()
print('=== precondition: pending MucChannel for aid 27fd0571... ===')
try:
    conns = [n for n in allnames if n.startswith('org.freedesktop.Telepathy.Connection.salut')]
    def walk(svc, path, depth=0):
        if depth > 5: return
        o = bus.get_object(svc, path)
        intro = dbus.Interface(o, 'org.freedesktop.DBus.Introspectable').Introspect()
        kids = re.findall(r'node name=\"([^\"]+)\"', intro)
        hits = [k for k in kids if 'Muc' in k or 'Channel' in k]
        if hits:
            print('CONN', svc.split('.')[-1], path, '->', hits)
        for k in kids:
            if k in ('MucChannel',) or k.isdigit() or 'Channel' in k:
                walk(svc, path.rstrip('/') + '/' + k, depth + 1)
    for cn in conns:
        # the service name mirrors the object path: org.freedesktop... -> /org/freedesktop...
        walk(cn, '/' + cn.replace('.', '/'))
except Exception as e:
    print('channel walk ERR:', str(e)[:160])
PYEOF" 2>&1
