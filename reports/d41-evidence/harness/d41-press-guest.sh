#!/bin/sh
# d41-press-guest.sh LABEL — arm the 0.1 s window poller, press F5, print the
# press epochs. Runs in the guest as root (D36 m1-guest lineage; D41 fix:
# guest timestamps via python3 — busybox date has no %N).
#
#   winpoll: d36-winpoll.py 60 0.1 as olpc -> /tmp/d41-winp-LABEL.log
#   press:   xo-xtest.py key F5 as olpc (session.env sourced, set -a)
L=$1
mkdir -m 755 -p /tmp/d41-tools /tmp/d35-ev 2>/dev/null
su olpc -c "set -a; . /tmp/d35-ev/session.env; set +a; nohup python3 /tmp/d41-tools/d36-winpoll.py 60 0.1 >/tmp/d41-winp-$L.log 2>&1 &"
sleep 2
echo "PRE-PRESS $(python3 -c 'import time;print("%.3f"%time.time())') uptime=$(cut -d' ' -f1 /proc/uptime)"
su olpc -c "set -a; . /tmp/d35-ev/session.env; set +a; python3 /tmp/d41-tools/xo-xtest.py key F5"
echo "POST-PRESS $(python3 -c 'import time;print("%.3f"%time.time())') uptime=$(cut -d' ' -f1 /proc/uptime)"