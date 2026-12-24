#!/bin/sh
# c0700 FINAL probe (A side): full channel walk + Calculate room detail
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "t_now=$(date -u '+%Y-%m-%d %H:%M:%S') UTC"
echo '=== A: full channel walk ==='
su -s /bin/sh olpc -c "$RUN python3 /tmp/n48-allchannels3.py" 2>&1
echo '=== A: Calculate room detail (27fd0571) ==='
su -s /bin/sh olpc -c "$RUN python3 /tmp/n48-members.py 27fd05714b0c391c32506ffd10d643de2494f838" 2>&1
echo '=== A: Calculate process ==='
ps w | grep -i calculate | grep -v grep | head -2
