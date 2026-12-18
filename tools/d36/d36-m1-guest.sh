#!/bin/sh
# d36-m1-guest.sh LABEL — winpoll(40s) + F5 press + 20s settle; prints press
# epochs and the winpoll log. Runs in the guest as root.
L=$1
su olpc -c "set -a; . /tmp/d35-ev/session.env; set +a; nohup python3 /tmp/d36-tools/d36-winpoll.py 40 0.1 >/tmp/d36-winp-$L.log 2>&1 &"
sleep 3
echo PRE-PRESS $(date +%s.%N) uptime=$(cut -d' ' -f1 /proc/uptime)
su olpc -c "set -a; . /tmp/d35-ev/session.env; set +a; python3 /tmp/d36-tools/xo-xtest.py key F5"
echo POST-PRESS $(date +%s.%N) uptime=$(cut -d' ' -f1 /proc/uptime)
sleep 20
echo ---winp---
cat /tmp/d36-winp-$L.log