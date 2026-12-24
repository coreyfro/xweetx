#!/bin/sh
# c0700 step retry: hover Bravo glyph, settle, click; dump tree for menu items
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "t0=$(date -u +%H:%M:%S)"
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py move 946 454" >/dev/null 2>&1
sleep 1.5
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py click" 2>&1
sleep 2.5
su -s /bin/sh olpc -c "$RUN python3 /root/d36-tree.py 12 8000" > /tmp/c0700-tree-menu2.txt 2>/dev/null
echo "tree lines: $(wc -l < /tmp/c0700-tree-menu2.txt)"
echo '=== search menu-ish nodes ==='
grep -inE 'friend|invite|menu|Bravo|Alpha' /tmp/c0700-tree-menu2.txt | grep -vE '\|-2147483648' | head -20
