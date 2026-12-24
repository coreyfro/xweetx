#!/bin/sh
# c0700 step: F1 -> Neighborhood on A; dump tree; find buddy icons + invite menu items
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "t0=$(date -u +%H:%M:%S)"
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py key F1" 2>&1
sleep 3
su -s /bin/sh olpc -c "$RUN python3 /root/d36-tree.py 12 8000" > /tmp/c0700-tree-nbhd.txt 2>/dev/null
echo "tree lines: $(wc -l < /tmp/c0700-tree-nbhd.txt)"
echo '=== frames ==='
grep -nE '\|frame\|' /tmp/c0700-tree-nbhd.txt | head -8
echo '=== person glyphs / buddy icons (small panels w/ icons) ==='
grep -nE 'icon\|\||button\|\||Neighborhood' /tmp/c0700-tree-nbhd.txt | grep -vE '^-2147483648' | head -25
