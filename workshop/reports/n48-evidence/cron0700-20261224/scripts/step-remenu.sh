#!/bin/sh
# c0700 doc-shot: reopen Bravo menu on A, screenshot, verify label, Escape-close
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "t0=$(date -u '+%H:%M:%S')"
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py move 946 454" >/dev/null 2>&1
sleep 1.5
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py click" 2>&1
sleep 2
su -s /bin/sh olpc -c "$RUN python3 /root/d36-tree.py 12 6000" > /tmp/c0700-tree-menu3.txt 2>/dev/null
echo '--- menu labels now ---'
grep -nE '\|(label|accelerator label)\|(Bravo|Remove friend|Invite[^|]*)\|' /tmp/c0700-tree-menu3.txt | head -5
