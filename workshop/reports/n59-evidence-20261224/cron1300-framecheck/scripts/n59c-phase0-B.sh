#!/bin/sh
# N59(c) phase 0 (cron-1300): READ-ONLY — is the pending invitation state
# from cron-0700 still alive on B after the power-cut window?
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
echo "host=$(hostname) t_now=$(date -u '+%F %H:%M:%S') UTC"
echo "=== processes ==="
ps w | grep -E 'jarabe|Xorg|alculate' | grep -v grep | head -6
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 - <<'PYEOF'
import dbus
bus = dbus.SessionBus()
print('=== ChannelDispatcher.DispatchOperations ===')
try:
    d = bus.get_object('org.freedesktop.Telepathy.ChannelDispatcher',
                       '/org/freedesktop/Telepathy/ChannelDispatcher')
    props = dbus.Interface(d, 'org.freedesktop.DBus.Properties')
    v = props.Get('org.freedesktop.Telepathy.ChannelDispatcher.Interface.OperationList',
                  'DispatchOperations')
    ops = [str(x) for x in v]
    print('operations:', ops)
    for op in ops:
        o = bus.get_object('org.freedesktop.Telepathy', op)
        p2 = dbus.Interface(o, 'org.freedesktop.DBus.Properties')
        try:
            ch = [str(x) for x in p2.Get('org.freedesktop.Telepathy.DispatchOperation', 'Channels')]
            print(op.split('/')[-1], 'Channels:', ch)
        except Exception as e:
            print(op, 'props err:', e)
except Exception as e:
    print('dispatcher err:', e)
print('=== MucChannel/5 state ===')
try:
    c = bus.get_object('org.freedesktop.Telepathy',
                       '/org/freedesktop/Telepathy/Connection/salut/local_xmpp/decca7bf/MucChannel/5')
    p = dbus.Interface(c, 'org.freedesktop.DBus.Properties')
    for k in ('Requested','InitiatorID','InitiatorHandle','LocalPendingMembers','RemotePendingMembers','Members','HasChatInterfaces'):
        try:
            print(k, '=', str(p.Get('org.freedesktop.Telepathy.Channel', k))[:120])
        except Exception as e:
            print(k, 'err:', str(e)[:80])
except Exception as e:
    print('MucChannel/5 err:', str(e)[:120])
PYEOF"
