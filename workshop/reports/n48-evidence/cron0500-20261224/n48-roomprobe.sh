#!/bin/sh
# cron-0500 v2: probe Telepathy room state AS OLPC (session bus). args: AIDs...
JPID=$(ps w | awk '/jarabe\.main/ && !/awk/ {print $1; exit}')
echo "jarabe pid: $JPID"
tr '\0' '\n' < /proc/$JPID/environ | grep -E '^(DBUS_SESSION_BUS_ADDRESS|DISPLAY|XAUTHORITY|HOME|USER|PATH)=' > /tmp/n48-probe-env.txt
chmod 644 /tmp/n48-probe-env.txt
chmod 644 /tmp/n48-members.py 2>/dev/null
for AID in "$@"; do
  echo "--- AID $AID ---"
  su olpc -c "set -a; . /tmp/n48-probe-env.txt; set +a; python3 /tmp/n48-members.py $AID" 2>&1 | head -14
done