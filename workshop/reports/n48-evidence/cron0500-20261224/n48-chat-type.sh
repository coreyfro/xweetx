#!/bin/sh
# cron-0500: type a message into A's Chat entry and send it (XTEST via session env)
MSG="$1"
[ -n "$MSG" ] || { echo "usage: script MSG"; exit 2; }
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN='set -a; . /tmp/.d67-session.env; set +a; '
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py move 640 755"
sleep 0.6
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py click 1"
sleep 0.6
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py type '$MSG'"
sleep 0.6
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py key Return"
echo SENT
sleep 2.5