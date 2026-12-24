#!/bin/sh
# N59 probe 6 (A-247): ApproverChannelFilter under the CORRECT interface
# (org.freedesktop.Telepathy.Client.Approver, per telepathyclient.py source). READ-ONLY. Guest B.
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "host=$(hostname) t_now=$(date -u '+%F %H:%M:%S') UTC"
su -s /bin/sh olpc -c "$RUN python3 - <<'PYEOF'
import dbus
bus = dbus.SessionBus()
o = bus.get_object('org.freedesktop.Telepathy.Client.Sugar',
                   '/org/freedesktop/Telepathy/Client/Sugar')
p = dbus.Interface(o, 'org.freedesktop.DBus.Properties')
print('=== ApproverChannelFilter (interface org.freedesktop.Telepathy.Client.Approver) ===')
try:
    v = p.Get('org.freedesktop.Telepathy.Client.Approver', 'ApproverChannelFilter')
    print('OK:')
    for f in v:
        print('  FILTER:', dict(f))
except Exception as e:
    print('ERR:', str(e)[:400])
print()
print('=== HandlerChannelFilter (interface org.freedesktop.Telepathy.Client.Handler) ===')
try:
    v = p.Get('org.freedesktop.Telepathy.Client.Handler', 'HandlerChannelFilter')
    print('OK:')
    for f in v:
        print('  FILTER:', dict(f))
except Exception as e:
    print('ERR:', str(e)[:400])
print()
print('=== GetAll on Client.Approver ===')
try:
    for k, v in p.GetAll('org.freedesktop.Telepathy.Client.Approver').items():
        print(' ', k, '=', str(v)[:400])
except Exception as e:
    print('ERR:', str(e)[:300])
PYEOF" 2>&1
echo '=== END ==='
