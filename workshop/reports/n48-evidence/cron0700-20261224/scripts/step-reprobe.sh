#!/bin/sh
# c0700 re-probe (T+~3min after invite): members both sides, dispatcher, Calculate on B
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "t_now=$(date -u +%H:%M:%S)"
echo '=== B: Calculate room channel state ==='
su -s /bin/sh olpc -c "$RUN python3 /tmp/n48-members.py 27fd05714b0c391c32506ffd10d643de2494f838" 2>&1 | head -10
echo '=== B: dispatcher nodes ==='
su -s /bin/sh olpc -c "$RUN python3 - <<'PYEOF'
import dbus, re
bus = dbus.SessionBus()
try:
    d = bus.get_object('org.freedesktop.Telepathy.ChannelDispatcher', '/org/freedesktop/Telepathy/ChannelDispatcher')
    intros = dbus.Interface(d, 'org.freedesktop.DBus.Introspectable').Introspect()
    print('nodes:', re.findall(r'node name=\"([^\"]+)\"', intros))
except Exception as e:
    print('err:', e)
PYEOF" 2>&1 | head -4
echo '=== B: Calculate process? ==='
ps w | grep -i calculate | grep -v grep | head -2
echo '(none if blank)'
