#!/bin/sh
# d36-scroll-guest.sh — M2: focus the Journal list, jump to the end with End
# (fallback Page_Down x N), probe visible cells after each step. Runs in the
# guest as root; prints epochs so the host can bound the timings.
T=/tmp/d36-tools
E='set -a; . /tmp/d35-ev/session.env; set +a;'
olpc() { su olpc -c "$E $1"; }

echo "T0-FOCUS $(date +%s.%N)"
olpc "python3 $T/xo-xtest.py move 480 90; python3 $T/xo-xtest.py click"
sleep 2
echo "T1-KEY-END $(date +%s.%N)"
olpc "python3 $T/xo-xtest.py key End"
sleep 4
echo "T2-PROBE-AFTER-END $(date +%s.%N)"
olpc "python3 $T/d36-cells.py" | tail -6
echo "T3-PAGE-DOWNS $(date +%s.%N)"
i=0
while [ $i -lt 16 ]; do
    olpc "python3 $T/xo-xtest.py key Page_Down"
    i=$((i + 1))
    sleep 0.5
done
echo "T4-PROBE-AFTER-PAGEDOWN $(date +%s.%N)"
olpc "python3 $T/d36-cells.py" | tail -6
echo "SCROLL-DONE $(date +%s.%N)"