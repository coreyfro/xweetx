#!/bin/sh
# c0700 pre-test baseline: full Telepathy channel walk (runs INSIDE a guest)
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /tmp/n48-allchannels3.py" 2>&1 | tail -30
