#!/bin/sh
# N59 probe 5 (A-247): full traceback of the ApproverChannelFilter getter. READ-ONLY. Guest B.
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "host=$(hostname) t_now=$(date -u '+%F %H:%M:%S') UTC"
su -s /bin/sh olpc -c "$RUN python3 - <<'PYEOF'
import dbus, traceback
bus = dbus.SessionBus()
svc = 'org.freedesktop.Telepathy.Client.Sugar'
path = '/org/freedesktop/Telepathy/Client/Sugar'
o = bus.get_object(svc, path)
p = dbus.Interface(o, 'org.freedesktop.DBus.Properties')
for prop in ('ApproverChannelFilter', 'InitiatorChannels', 'RequestedChannelFilters'):
    print('=== ' + prop + ' ===')
    try:
        v = p.Get('org.freedesktop.Telepathy.Client', prop)
        print('OK:', str(v)[:800])
    except Exception as e:
        print('EXC type:', type(e).__name__)
        print(str(e)[:3000])
    print()
PYEOF" 2>&1
echo '=== END ==='
