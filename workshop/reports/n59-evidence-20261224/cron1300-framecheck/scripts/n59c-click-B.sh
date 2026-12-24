#!/bin/sh
# N59(c) A-248 step 2 on B: click the Frame-tray Calculate invite button
# (AT-SPI node 429,0,53,54 -> center 455,27), then dump the tree to see
# what appeared (Join dialog/menu). cron-1300.
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "t_click=$(date -u '+%H:%M:%S') UTC epoch=$(date -u +%s.%N | cut -c1-16)"
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py move 455 27"
sleep 0.8
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py click 1"
sleep 2.0
echo "t_tree=$(date -u '+%H:%M:%S') UTC"
su -s /bin/sh olpc -c "$RUN python3 /root/d36-tree.py 14 6000" > /tmp/n59c-tree-b-afterclick.txt 2>&1
wc -l /tmp/n59c-tree-b-afterclick.txt
