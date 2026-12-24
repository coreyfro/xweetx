#!/bin/sh
# N59 probe 4 v2 (A-247): MC5 + account0 via XML parsing. READ-ONLY. Guest B.
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "host=$(hostname) t_now=$(date -u '+%F %H:%M:%S') UTC"
su -s /bin/sh olpc -c "$RUN python3 - <<'PYEOF'
import dbus
import xml.etree.ElementTree as ET
bus = dbus.SessionBus()

def describe(svc, path, depth=0):
    try:
        o = bus.get_object(svc, path)
        intro = dbus.Interface(o, 'org.freedesktop.DBus.Introspectable').Introspect()
        root = ET.fromstring(intro)
    except Exception as e:
        print('  [' + path + '] ERR ' + str(e)[:90])
        return
    ifaces = [i.get('name') for i in root.findall('interface')]
    kids = [n.get('name') for n in root.findall('node')]
    tp = [i for i in ifaces if 'Telepathy' in i]
    print('  PATH ' + path)
    print('    ifaces: ' + str(tp))
    if kids:
        print('    nodes: ' + str(kids[:12]))
    for i in tp:
        try:
            p = dbus.Interface(o, 'org.freedesktop.DBus.Properties')
            for k, v in p.GetAll(i).items():
                sv = str(v)
                short = i[i.rfind('.') + 1:]
                print('    PROP ' + short + '.' + str(k) + ' = ' + sv[:250])
        except Exception as e:
            print('    GetAll(' + i + ') ERR ' + str(e)[:100])
    if depth < 2:
        for k in kids:
            if not k.startswith('/'):
                describe(svc, path.rstrip('/') + '/' + k, depth + 1)

print('=== MC5 service walk ===')
describe('org.freedesktop.Telepathy.MissionControl5', '/')
print()
print('=== account0 ===')
cn = 'org.freedesktop.Telepathy.Connection.salut.local_xmpp.decca7bf'
describe(cn, '/org/freedesktop/Telepathy/Account/salut/local_xmpp/account0')
print()
print('=== Client.Sugar full introspect (raw XML, first 4000 chars) ===')
try:
    o = bus.get_object('org.freedesktop.Telepathy.Client.Sugar',
                       '/org/freedesktop/Telepathy/Client/Sugar')
    intro = dbus.Interface(o, 'org.freedesktop.DBus.Introspectable').Introspect()
    print(intro[:4000])
except Exception as e:
    print('ERR', str(e)[:160])
PYEOF" 2>&1
echo '=== END ==='
