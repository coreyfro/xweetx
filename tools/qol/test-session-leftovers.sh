#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# test-session-leftovers.sh -- does anything stay behind when the session ends? (D110, A-357)
#
# Runs two sessions in a row with the starter named in board/common/rootfs-overlay/etc/default/xweetx-session (or the
# words you give), each with Sugar's real Journal service, and checks: the session's exit code comes through, no Journal
# service is left, and the second session opens the Journal's index without rebuilding it. An old service that lives on
# keeps the index locked; the new one then deletes it and builds it again (the entries themselves are not touched).
# With the old starter this FAILS:  test-session-leftovers.sh dbus-launch --exit-with-session
# Needs Ubuntu 24.04 with sugar-datastore, python3.12, xvfb, dbus-x11. About 25 seconds. Leaves its folder in /tmp.
set -u
EXT=$(cd "$(dirname "$0")/../.." && pwd)
if [ $# -eq 0 ]; then
  . "$EXT/board/common/rootfs-overlay/etc/default/xweetx-session"
  set -- ${SESSION_xweetx% sugar}
fi
T=$(mktemp -d /tmp/session-leftovers.XXXXXX); mkdir -p "$T/home/.sugar/default/logs"
cat > "$T/client.py" <<'P'
import dbus, sys, time
o = dbus.SessionBus().get_object('org.laptop.sugar.DataStore', '/org/laptop/sugar/DataStore')
d = dbus.Interface(o, 'org.laptop.sugar.DataStore')
if sys.argv[1] == 'fill':
    for i in range(12):
        d.create(dbus.Dictionary({'title': 'entry %d' % i, 'activity': 'a.b.C%d' % (i % 4)}, signature='sv'), '', False)
    time.sleep(7)                       # the service writes its index 5 seconds after the last change
print(d.find(dbus.Dictionary({'activity': 'a.b.C1'}, signature='sv'), ['uid'])[1])
P
cat > "$T/session" <<P
#!/bin/sh
python3.12 /usr/bin/datastore-service >/dev/null 2>&1 &
sleep 2.5
python3.12 $T/client.py \$1 > $T/found.\$1
exit 7
P
chmod +x "$T/session"
left() {   # the process numbers of Journal services that belong to this test
  ps -eo pid,args | awk '/[d]atastore-service/ {print $1}' | while read -r p; do
    tr '\0' '\n' < "/proc/$p/environ" 2>/dev/null | grep -qx "HOME=$T/home" && echo "$p"
  done
}
bad=0
ok() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1: $2, wanted $3"; bad=1; fi; }
n=90; while [ -e "/tmp/.X$n-lock" ]; do n=$((n + 1)); done
Xvfb ":$n" >/dev/null 2>&1 & X=$!
sleep 1
echo "starter: $*"
for s in fill look; do
  env HOME="$T/home" SUGAR_PROFILE=default SUGAR_LOGGER_LEVEL=debug DISPLAY=":$n" "$@" "$T/session" $s >/dev/null 2>&1
  ok "$s: the session's exit code comes through" $? 7
  sleep 2                               # as long as xweetx-session waits before the next session
  ok "$s: Journal services left" "$(left | wc -l)" 0
  ok "$s: entries found for one activity" "$(cat "$T/found.$s")" 3
done
ok "times the second session found the index locked" "$(grep -h -c "Failed to open index" "$T/home/.sugar/default/logs/datastore.log")" 0
for p in $(left); do kill "$p"; done
kill $X
echo "logs: $T"
exit $bad
