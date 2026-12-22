#!/bin/sh
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /root/d36-tree.py 12 8000"
