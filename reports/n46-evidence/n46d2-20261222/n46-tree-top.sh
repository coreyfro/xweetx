#!/bin/sh
# n46-tree-top.sh — dump AT-SPI tree, show nodes in the top 140 px (toolbar region).
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /root/d36-tree.py 12 8000" > /tmp/n46-tree.txt 2>/dev/null
wc -l /tmp/n46-tree.txt
awk -F'|' '{ n=split($4, a, ","); if (n==4 && a[2]+0 < 140) print }' /tmp/n46-tree.txt | head -30
