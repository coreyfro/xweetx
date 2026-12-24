#!/bin/sh
# N59(c): walk all Telepathy channels on this guest (proven cron-0700 tool)
# with members, to verify the Calculate room join state. cron-1300.
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
echo "host=$(hostname) t=$(date -u '+%F %H:%M:%S') UTC"
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /tmp/n48-allchannels3.py" 2>&1 | head -40
