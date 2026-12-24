#!/bin/sh
# c0700 B-probe: members of Calculate room + dispatch ops + Calculate process
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "t_now=$(date -u +%H:%M:%S)"
echo '=== B: Calculate process? ==='
ps w | grep -i calculate | grep -v grep | head -3
echo '=== B: MucChannel/5 properties (aid 27fd0571...) ==='
su -s /bin/sh olpc -c "$RUN python3 /tmp/n48-members.py 27fd05714b0c391c32506ffd10d643de2494f838" 2>&1 | head -15
echo '=== B: pending dispatch operations ==='
su -s /bin/sh olpc -c "$RUN python3 - <<'PYEOF'
import dbus
bus = dbus.SystemBus()
try:
    obj = bus.get_object('org.freedesktop.Telepathy.ConnectionManager', '/org/freedesktop/Telepathy/ConnectionManager/salut/local_xmpp/decca7bf')
    props = dbus.Interface(obj, 'org.freedesktop.DBus.Properties')
    print('connection ok')
except Exception as e:
    print('conn err:', e)
# Channel Dispatcher pending ops
try:
    d = bus.get_object('org.freedesktop.Telepathy.ChannelDispatcher', '/org/freedesktop/Telepathy/ChannelDispatcher')
    intros = dbus.Interface(d, 'org.freedesktop.DBus.Introspectable').Introspect()
    import re
    print('dispatcher nodes:', re.findall(r'node name=\"([^\"]+)\"', intros)[:10])
except Exception as e:
    print('dispatcher err:', e)
PYEOF" 2>&1 | head -8
