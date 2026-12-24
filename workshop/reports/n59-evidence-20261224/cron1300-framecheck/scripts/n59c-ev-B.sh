#!/bin/sh
# N59(c) evidence collection on B: post-join dispatcher state + room members.
# Writes verbatim outputs under /tmp/n59c-ev/. cron-1300.
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
mkdir -p /tmp/n59c-ev
{
echo "# B post-join state, $(date -u '+%F %H:%M:%S') UTC"
echo "# (original invite click: 2026-12-24 07:34:39 PST = 15:34:39 UTC;"
echo "#  Join clicked by cron-1300: xo-xtest t=1798148357.933 (= 2026-12-24 21:39:17.933 UTC)"
echo
echo "## DispatchOperations (fixed struct parse) -- do10 expected consumed after Join:"
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 - <<'PYEOF'
import dbus
bus = dbus.SessionBus()
d = bus.get_object('org.freedesktop.Telepathy.ChannelDispatcher',
                   '/org/freedesktop/Telepathy/ChannelDispatcher')
props = dbus.Interface(d, 'org.freedesktop.DBus.Properties')
v = props.Get('org.freedesktop.Telepathy.ChannelDispatcher.Interface.OperationList',
              'DispatchOperations')
ops = list(v)
print('operation count:', len(ops))
for op in ops:
    path = str(op[0])
    d2 = dict((str(k), str(x)) for k, x in op[1])
    print('OP', path)
    for k in sorted(d2):
        if k in ('Channels', 'PossibleHandlers', 'Connection', 'Account'):
            print('  ', k, '=', d2[k][:200])
PYEOF"
echo
echo "## n48-members.py output (Calculate aid):"
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /tmp/n48-members.py 27fd05714b0c391c32506ffd10d643de2494f838"
echo
echo "## Calculate process on B:"
ps w | grep -i calculate | grep -v grep
} > /tmp/n59c-ev/B-postjoin.txt 2>&1
wc -l /tmp/n59c-ev/B-postjoin.txt
head -3 /tmp/n59c-ev/B-postjoin.txt
