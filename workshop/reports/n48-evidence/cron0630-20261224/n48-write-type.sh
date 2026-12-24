#!/bin/sh
# cron-0630: A-245 item 1 shared-editing demo — click into Write's drawing
# area (6,114,1253,680 per AT-SPI) and type a unique marker. args: MARKER
MARKER="$1"
[ -n "$MARKER" ] || { echo "usage: script MARKER"; exit 2; }
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
RUN='set -a; . /tmp/.d67-session.env; set +a; '
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py move 640 400"
sleep 0.5
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py click 1"
sleep 0.8
su -s /bin/sh olpc -c "$RUN python3 /root/xo-xtest.py type '$MARKER'"
echo TYPED-$MARKER
date '+%H:%M:%S PST'
