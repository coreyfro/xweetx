#!/bin/sh
# c0700 step: click Bravo's person icon (946,454) on A; dump menu tree
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "t0=$(date -u +%H:%M:%S)"
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py move 946 454; sleep 0.5; python3 /root/xo-xtest.py click" 2>&1
sleep 2
su -s /bin/sh olpc -c "$RUN python3 /root/d36-tree.py 12 8000" > /tmp/c0700-tree-menu.txt 2>/dev/null
echo "tree lines: $(wc -l < /tmp/c0700-tree-menu.txt)"
echo '=== menu items (label buttons/menu items w/ geometry) ==='
grep -nE '\|(menu item|button|label|menu)\|' /tmp/c0700-tree-menu.txt | grep -vE '\|-2147483648' | head -30
