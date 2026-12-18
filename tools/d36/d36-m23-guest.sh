#!/bin/sh
# d36-m23-guest.sh — M2 (scroll to end) + M3 (search) in one guest session.
# M2: Page_Down x12 from the current mid-list position (should reach entry
#     000, the oldest = list end), full cell probe + screenshot epoch.
# M3: click the frame search entry, type zebraquixotic, Return, probe cells
#     (expect 20 rows), screenshot epoch.
# All epochs are guest-side; the host takes screenshots around this call.
T=/tmp/d36-tools
E='set -a; . /tmp/d35-ev/session.env; set +a;'
olpc() { su olpc -c "$E $1"; }

echo "M2-START $(date +%s.%N)"
i=0
while [ $i -lt 12 ]; do
    olpc "python3 $T/xo-xtest.py key Page_Down" >/dev/null 2>&1
    i=$((i + 1))
    sleep 0.4
done
echo "M2-KEYS-DONE $(date +%s.%N)"
sleep 2
echo "M2-PROBE $(date +%s.%N)"
olpc "python3 $T/d36-cells.py"
echo "M2-PROBE-DONE $(date +%s.%N)"

echo "M3-START $(date +%s.%N)"
olpc "python3 $T/xo-xtest.py move 400 30; python3 $T/xo-xtest.py click" >/dev/null 2>&1
sleep 1.5
echo "M3-TYPE $(date +%s.%N)"
olpc "python3 $T/xo-xtest.py type zebraquixotic" >/dev/null 2>&1
echo "M3-TYPED $(date +%s.%N)"
olpc "python3 $T/xo-xtest.py key Return" >/dev/null 2>&1
echo "M3-RETURN $(date +%s.%N)"
sleep 3
echo "M3-PROBE $(date +%s.%N)"
olpc "python3 $T/d36-cells.py"
echo "M3-PROBE-DONE $(date +%s.%N)"
echo "M23-DONE $(date +%s.%N)"