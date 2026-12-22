#!/bin/sh
# n46-step3-share.sh — click My Neighborhood radio centre, wait, verify label flip + channel.
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /root/click_xy.py 763 268 1 120" 2>&1
sleep 4
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /root/d36-tree.py 12 8000" > /tmp/n46-tree4.txt 2>/dev/null
echo '--- toolbar button labels after share ---'
grep -nE 'button\|Private|button\|My Neighborhood' /tmp/n46-tree4.txt
echo '--- channels for wr2 ---'
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /root/tp-probe.py" 2>/dev/null | grep -B2 -A1 'wr2' | head -20
