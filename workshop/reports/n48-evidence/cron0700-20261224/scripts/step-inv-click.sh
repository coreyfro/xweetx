#!/bin/sh
# c0700 KEY STEP: click "Invite to Calculate Activity" (1069,571) on A
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "t_click=$(date -u +%H:%M:%S.%N | cut -c1-12)"
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py move 1069 571; sleep 0.6; python3 /root/xo-xtest.py click" 2>&1
sleep 4
echo '=== A aftermath: tree search for dialog/invite ==='
su -s /bin/sh olpc -c "$RUN python3 /root/d36-tree.py 12 8000" > /tmp/c0700-tree-postinv.txt 2>/dev/null
grep -inE 'dialog|alert|invite|accept|join|Bravo' /tmp/c0700-tree-postinv.txt | grep -vE '\|-2147483648' | head -12
echo '=== A jarabe log tail (invite-related) ==='
tail -40 /home/olpc/.sugar/default/logs/jarabe.log 2>/dev/null | grep -iE 'invite|error|warn|buddy|presence' | tail -8
echo "t_done=$(date -u +%H:%M:%S)"
