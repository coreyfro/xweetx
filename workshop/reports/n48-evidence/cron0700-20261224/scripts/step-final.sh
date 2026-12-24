#!/bin/sh
# c0700 FINAL probe (B side, T+~12min): channel state, dispatcher, Calculate proc, screenshot
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "t_now=$(date -u '+%Y-%m-%d %H:%M:%S') UTC (= $(TZ=America/Los_Angeles date '+%H:%M:%S') PST)"
echo '=== B: full channel walk ==='
su -s /bin/sh olpc -c "$RUN python3 /tmp/n48-allchannels3.py" 2>&1
echo '=== B: Calculate room channel detail ==='
su -s /bin/sh olpc -c "$RUN python3 /tmp/n48-members.py 27fd05714b0c391c32506ffd10d643de2494f838" 2>&1
echo '=== B: dispatcher nodes ==='
su -s /bin/sh olpc -c "$RUN python3 - <<'PYEOF'
import dbus, re
bus = dbus.SessionBus()
try:
    d = bus.get_object('org.freedesktop.Telepathy.ChannelDispatcher', '/org/freedesktop/Telepathy/ChannelDispatcher')
    intros = dbus.Interface(d, 'org.freedesktop.DBus.Introspectable').Introspect()
    print('nodes:', re.findall(r'node name=\"([^\"]+)\"', intros))
except Exception as e:
    print('err:', str(e)[:100])
PYEOF" 2>&1 | head -3
echo '=== B: Calculate process? ==='
ps w | grep -i calculate | grep -v grep | head -2
echo '(blank = none)'
echo '=== B: AT-SPI dialog/alert/invite nodes? ==='
su -s /bin/sh olpc -c "$RUN python3 /root/d36-tree.py 12 8000" 2>/dev/null | grep -icE 'dialog|alert|invite|accept' 
echo '(count above; 0 = none)'
