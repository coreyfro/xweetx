#!/bin/sh
# gwrap.sh -- run a command as olpc inside the D74 guest with the live
# session environment sourced (DISPLAY + session bus). Usage:
#   sh /root/o12-tools/gwrap.sh <command...>
exec su - olpc -s /bin/sh -c "set -a; . /tmp/.d74-session.env; set +a; $*"