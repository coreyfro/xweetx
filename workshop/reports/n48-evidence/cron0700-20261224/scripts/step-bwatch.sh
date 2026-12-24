#!/bin/sh
# c0700 B-watch: tree + channels + logs after A's invite click
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "t_now=$(date -u +%H:%M:%S)"
echo '=== B tree: dialog/alert/invite nodes ==='
su -s /bin/sh olpc -c "$RUN python3 /root/d36-tree.py 12 8000" > /tmp/c0700-tree-b.txt 2>/dev/null
grep -inE 'dialog|alert|invite|accept|join|Alpha' /tmp/c0700-tree-b.txt | grep -vE '\|-2147483648' | head -15
echo "tree lines: $(wc -l < /tmp/c0700-tree-b.txt)"
echo '=== B full channel walk ==='
su -s /bin/sh olpc -c "$RUN python3 /tmp/n48-allchannels3.py" 2>&1 | tail -20
echo '=== B jarabe log tail ==='
for L in /home/olpc/.sugar/default/logs/jarabe.log /var/log/jarabe.log /root/.sugar/default/logs/jarabe.log; do [ -f "$L" ] && echo "-- $L" && tail -25 "$L" | grep -iE 'invite|dispatch|channel|presence|error' | tail -10; done
