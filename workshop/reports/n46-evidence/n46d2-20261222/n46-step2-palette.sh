#!/bin/sh
# n46-step2-palette.sh — ONE click on ShareButton centre, wait, dump tree: palette + radios.
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /root/click_xy.py 630 106 1 120" 2>&1
sleep 2
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /root/d36-tree.py 12 8000" > /tmp/n46-tree3.txt 2>/dev/null
grep -nE 'frame\|.*5[0-9][0-9],1[0-9][0-9]|radio button|button\|Private|button\|My Neighborhood' /tmp/n46-tree3.txt | head -20
