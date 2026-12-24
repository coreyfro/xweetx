#!/bin/sh
# c0700 step: press F3 (zoom_home), then dump tree; runs INSIDE guest A
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /root/xo-xtest.py key F3" 2>&1
sleep 3
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /root/d36-tree.py 12 8000" > /tmp/c0700-tree-home.txt 2>/dev/null
echo "tree lines: $(wc -l < /tmp/c0700-tree-home.txt)"
grep -inE 'calculate|favorite|list view|home' /tmp/c0700-tree-home.txt | head -20
echo '=== frames ==='
grep -nE '\|frame\|' /tmp/c0700-tree-home.txt | head -8
