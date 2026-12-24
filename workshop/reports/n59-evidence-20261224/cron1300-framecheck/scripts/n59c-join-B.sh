#!/bin/sh
# N59(c) A-248 step 2 continued: click JOIN in the invite dialog on B
# (Join row panel 431,122,158,31 -> center 510,137), wait for Calculate
# to launch and join, then dump tree. cron-1300.
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "t_join=$(date -u '+%H:%M:%S') UTC epoch=$(date -u +%s.%N | cut -c1-16)"
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py move 510 137"
sleep 0.8
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py click 1"
echo "-- clicked Join; waiting 6s for Calculate launch + join"
sleep 6
echo "t_tree=$(date -u '+%H:%M:%S') UTC"
su -s /bin/sh olpc -c "$RUN python3 /root/d36-tree.py 14 6000" > /tmp/n59c-tree-b-afterjoin.txt 2>&1
wc -l /tmp/n59c-tree-b-afterjoin.txt
echo "-- calculate process on B:"
ps w | grep -i calculate | grep -v grep | head -3
