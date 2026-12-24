#!/bin/sh
# n46-step1-expand.sh — click frame button (109,34), wait, dump tree top region.
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /root/click_xy.py 109 34 1 120" 2>&1
sleep 2
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /root/d36-tree.py 12 8000" > /tmp/n46-tree2.txt 2>/dev/null
grep -nE 'tool bar\|\|75,69|button\|Private|button\|My Neighborhood' /tmp/n46-tree2.txt
