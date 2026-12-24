#!/bin/sh
# N59 probe 2 (A-247): deeper read-only walk — Client.Sugar objects, do10 props,
# MC5 interfaces, owning PIDs. Run INSIDE a guest.
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "host=$(hostname) t_now=$(date -u '+%F %H:%M:%S') UTC"
su -s /bin/sh olpc -c "$RUN python3 - <<'PYEOF'
import dbus, re
bus = dbus.SessionBus()
db = dbus.Interface(bus.get_object('org.freedesktop.DBus', '/org/freedesktop/DBus'),
                    'org.freedesktop.DBus')

def owner_pid(svc):
    try:
        return int(db.GetConnectionUnixProcessID(svc))
    except Exception as e:
        return 'err:' + str(e)[:60]

def walk(svc, path, depth=0, maxdepth=4):
    if depth > maxdepth: return
    try:
        o = bus.get_object(svc, path)
        intro = dbus.Interface(o, 'org.freedesktop.DBus.Introspectable').Introspect()
    except Exception as e:
        print(f'  [{path}] ERR {str(e)[:90]}'); return
    ifaces = re.findall(r'interface name=\"([^\"]+)\"', intro)
    kids = re.findall(r'node name=\"([^\"]+)\"', intro)
    tp = [i for i in ifaces if 'Telepathy' in i]
    print(f'  PATH {path}: tp-ifaces={tp} nodes={kids[:8]}')
    for i in tp:
        if i.endswith('.Properties') or i == 'org.freedesktop.DBus.Properties': continue
        try:
            p = dbus.Interface(o, 'org.freedesktop.DBus.Properties')
            for k, v in p.GetAll(i).items():
                sv = str(v)
                last = i[i.rfind(chr(46)) + 1:]
                print('    PROP ' + last + '.' + str(k) + ' = ' + sv[:300])
        except Exception as e:
            print(f'    GetAll({i}) ERR {str(e)[:90]}')
    for k in kids:
        walk(svc, path.rstrip('/') + '/' + k, depth + 1, maxdepth)

print('=== Client.Sugar: full object walk ===')
svc = 'org.freedesktop.Telepathy.Client.Sugar'
print('owner pid:', owner_pid(svc))
walk(svc, '/')
print()
print('=== DispatchOperation do10 ===')
dsvc = 'org.freedesktop.Telepathy.ChannelDispatcher'
try:
    o = bus.get_object(dsvc, '/org/freedesktop/Telepathy/DispatchOperation/do10')
    intro = dbus.Interface(o, 'org.freedesktop.DBus.Introspectable').Introspect()
    print('do10 interfaces:', re.findall(r'interface name=\"([^\"]+)\"', intro))
    print('do10 methods:', re.findall(r'method name=\"([^\"]+)\"', intro))
    p = dbus.Interface(o, 'org.freedesktop.DBus.Properties')
    for i in re.findall(r'interface name=\"([^\"]+)\"', intro):
        if i.startswith('org.freedesktop.DBus'): continue
        try:
            for k, v in p.GetAll(i).items():
                print(f'  PROP {k} = {str(v)[:400]}')
        except Exception as e:
            print(f'  GetAll({i}) ERR {str(e)[:90]}')
except Exception as e:
    print('do10 ERR:', str(e)[:160])
print()
print('=== MissionControl5 walk ===')
msvc = 'org.freedesktop.Telepathy.MissionControl5'
print('owner pid:', owner_pid(msvc))
walk(msvc, '/org/freedesktop/Telepathy/MissionControl', 0, 1)
print()
print('=== precondition: MucChannel/5 still pending? ===')
try:
    cn = 'org.freedesktop.Telepathy.Connection.salut.local_xmpp.decca7bf'
    chpath = '/org/freedesktop/Telepathy/Connection/salut/local_xmpp/decca7bf/MucChannel/5'
    o = bus.get_object(cn, chpath)
    intro = dbus.Interface(o, 'org.freedesktop.DBus.Introspectable').Introspect()
    print('CH5 interfaces:', re.findall(r'interface name=\"([^\"]+)\"', intro))
    p = dbus.Interface(o, 'org.freedesktop.DBus.Properties')
    for i in re.findall(r'interface name=\"([^\"]+)\"', intro):
        if i.startswith('org.freedesktop.DBus') or not i.startswith('org.freedesktop.Telepathy'):
            continue
        try:
            for k, v in p.GetAll(i).items():
                sv = str(v)
                if len(sv) < 200:
                    last = i[i.rfind(chr(46)) + 1:]
                    print('  CH5 ' + last + '.' + str(k) + ' = ' + sv)
        except Exception as e:
            print(f'  CH5 GetAll({i}) ERR {str(e)[:80]}')
except Exception as e:
    print('CH5 ERR:', str(e)[:160])
print()
print('=== process census (telepathy-ish) ===')
import subprocess
out = subprocess.run(['ps', 'w'], capture_output=True, text=True).stdout
for ln in out.splitlines():
    if re.search(r'mission|telepathy|salut|jarabe|dbus', ln, re.I):
        print('  PS', ln.strip()[:150])
PYEOF" 2>&1
