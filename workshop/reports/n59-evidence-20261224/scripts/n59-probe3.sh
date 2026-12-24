#!/bin/sh
# N59 probe 3 (A-247): Client.Sugar object at the RIGHT path + dispatch evidence in logs.
# READ-ONLY. Run INSIDE guest B.
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "host=$(hostname) t_now=$(date -u '+%F %H:%M:%S') UTC"
su -s /bin/sh olpc -c "$RUN python3 - <<'PYEOF'
import dbus, re
bus = dbus.SessionBus()
svc = 'org.freedesktop.Telepathy.Client.Sugar'
path = '/org/freedesktop/Telepathy/Client/Sugar'
print('=== N59(b): Client object at', path, '===')
try:
    o = bus.get_object(svc, path)
    intro = dbus.Interface(o, 'org.freedesktop.DBus.Introspectable').Introspect()
    ifaces = re.findall(r'interface name=.([^\"]+).', intro.replace(chr(34), chr(39)))
    print('interfaces:', ifaces)
    methods = re.findall(r'method name=.([^\"]+).', intro.replace(chr(34), chr(39)))
    print('methods:', methods)
    props = dbus.Interface(o, 'org.freedesktop.DBus.Properties')
    for iface, prop in (('org.freedesktop.Telepathy.Client', 'Interfaces'),
                        ('org.freedesktop.Telepathy.Client', 'ApproverChannelFilter'),
                        ('org.freedesktop.Telepathy.Client', 'InitiatorChannels'),
                        ('org.freedesktop.Telepathy.Client', 'RequestedChannelFilters')):
        try:
            print(prop, '=', str(props.Get(iface, prop))[:1200])
        except Exception as e:
            print(prop, 'ERR:', str(e)[:140])
except Exception as e:
    print('client object ERR:', str(e)[:200])
print()
print('=== do10 state re-check (any new props?) ===')
try:
    d = bus.get_object('org.freedesktop.Telepathy.ChannelDispatcher',
                       '/org/freedesktop/Telepathy/DispatchOperation/do10')
    p = dbus.Interface(d, 'org.freedesktop.DBus.Properties')
    for k, v in p.GetAll('org.freedesktop.Telepathy.ChannelDispatchOperation').items():
        sv = str(v)
        if k == 'Channels':
            print('Channels =', re.findall(r'MucChannel/(\\d+)', sv), '(count', sv.count('ObjectPath'), ')')
        else:
            print(k, '=', sv[:200])
except Exception as e:
    print('do10 ERR:', str(e)[:160])
PYEOF" 2>&1
echo '=== jarabe shell.log: dispatch/invite lines since 15:30 UTC ==='
grep -inE 'dispatch|invite|approv' /home/olpc/.sugar/default/logs/shell.log 2>/dev/null | tail -15
echo '=== journal since invite time ==='
journalctl --since '2026-12-24 15:30:00' --no-pager 2>/dev/null | grep -iE 'dispatch|invite|mission|telepathy|salut' | tail -15
echo '=== END ==='
