#!/bin/sh
# c0700 B-dispatch probe on SESSION bus + log hunt
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "t_now=$(date -u +%H:%M:%S)"
echo '=== B: session-bus names (telepathy-ish) ==='
su -s /bin/sh olpc -c "$RUN python3 - <<'PYEOF'
import dbus, re
bus = dbus.SessionBus()
names = [n for n in bus.list_names() if 'Telepathy' in n or 'telepathy' in n]
for n in sorted(names): print('NAME', n)
try:
    d = bus.get_object('org.freedesktop.Telepathy.ChannelDispatcher', '/org/freedesktop/Telepathy/ChannelDispatcher')
    intros = dbus.Interface(d, 'org.freedesktop.DBus.Introspectable').Introspect()
    print('DISPATCHER nodes:', re.findall(r'node name=\"([^\"]+)\"', intros))
except Exception as e:
    print('dispatcher err:', e)
PYEOF" 2>&1 | head -12
echo '=== B: log files ==='
ls -la /home/olpc/.sugar/default/logs/ 2>/dev/null | tail -8
find /tmp /var/log /home/olpc -maxdepth 4 -name '*jarabe*' -o -maxdepth 4 -name 'shell.log' -o -maxdepth 4 -name '*.log' -newer /tmp/c0700-baseline.sh 2>/dev/null | grep -vE 'shots|c0700' | head -8
echo '=== B: recent journal lines (invite/dispatch/channel) ==='
journalctl --since '15:30:00' --no-pager 2>/dev/null | grep -iE 'invite|dispatch|muc|channel|presence' | tail -12
