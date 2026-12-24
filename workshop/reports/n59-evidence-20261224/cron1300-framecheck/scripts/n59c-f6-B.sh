#!/bin/sh
# N59(c) A-248 step 1 on B: press F6 (Frame), dump the AT-SPI tree. cron-1300.
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
echo "t_before=$(date -u '+%H:%M:%S') UTC"
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /root/xo-xtest.py key F6"
sleep 3
echo "t_after=$(date -u '+%H:%M:%S') UTC"
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /root/d36-tree.py 14 6000" > /tmp/n59c-tree-b-frame.txt 2>&1
wc -l /tmp/n59c-tree-b-frame.txt
head -5 /tmp/n59c-tree-b-frame.txt
