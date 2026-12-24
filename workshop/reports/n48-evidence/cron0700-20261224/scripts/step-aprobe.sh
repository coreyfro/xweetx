#!/bin/sh
# c0700 A-probe: members of Calculate room 27fd0571 on A + A-side channel state
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN="set -a; . /tmp/.d67-session.env; set +a;"
echo "t_now=$(date -u +%H:%M:%S)"
su -s /bin/sh olpc -c "$RUN python3 /tmp/n48-members.py 27fd05714b0c391c32506ffd10d643de2494f838" 2>&1 | head -12
