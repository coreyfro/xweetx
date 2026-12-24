#!/bin/sh
# c0700 orient: window census + AT-SPI frame structure (runs INSIDE a guest)
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
echo "=== process census ==="
ps w | grep -E 'jarabe|Xorg|alculate|biword|write' | grep -v grep | head -8
echo "=== tree ==="
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /root/d36-tree.py 12 8000" > /tmp/c0700-tree.txt 2>/dev/null
echo "tree lines: $(wc -l < /tmp/c0700-tree.txt)"
grep -nE '\|(application|window|frame)\|' /tmp/c0700-tree.txt | head -25
echo "=== nav hints ==="
grep -inE 'home|neighbor|journal|friend|invite|calculate' /tmp/c0700-tree.txt | head -25
