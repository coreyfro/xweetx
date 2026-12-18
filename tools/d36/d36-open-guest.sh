#!/bin/sh
# d36-open-guest.sh — M1: press F5 (open Journal) with a 0.1s-resolution X
# window poll running. Runs in the guest as root. Prints the press epochs and
# the winpoll log at the end. Assumes tools staged + session.env live.
T=/tmp/d36-tools
EV=/tmp/d36-ev
mkdir -p "$EV" 2>/dev/null
chmod 755 "$EV" 2>/dev/null
# baseline AT-SPI census is collected by the caller (host) separately.
su olpc -c 'nohup python3 /tmp/d36-tools/d36-winpoll.py 75 0.1 >/tmp/d36-ev/winp.log 2>&1 &' 
sleep 3
echo "PRE-PRESS $(date +%s.%N) uptime=$(cut -d' ' -f1 /proc/uptime)"
su olpc -c 'set -a; . /tmp/d35-ev/session.env; set +a; python3 /tmp/d36-tools/xo-xtest.py key F5'
echo "POST-PRESS $(date +%s.%N) uptime=$(cut -d' ' -f1 /proc/uptime)"
sleep 22
echo "--- winpoll log ---"
cat "$EV/winp.log"