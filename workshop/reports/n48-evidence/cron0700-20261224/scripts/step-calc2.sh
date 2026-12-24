#!/bin/sh
# c0700 step retry: move to Calculate icon cell center, then plain click (button 1 at current pos)
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "t0=$(date -u +%H:%M:%S)"
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py move 84 88; sleep 0.5; python3 /root/xo-xtest.py click" 2>&1
sleep 12
echo "=== process census ==="
ps w | grep -iE 'calculate|jarabe.main|Xorg' | grep -v grep | head -6
echo "=== frames ==="
su -s /bin/sh olpc -c "$RUN python3 /root/d36-tree.py 4 4000" 2>/dev/null | grep -E '\|frame\|' | head -10
