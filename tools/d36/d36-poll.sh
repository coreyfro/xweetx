#!/bin/sh
# d36-poll.sh [TIMEOUT_S] — D36: poll the DataStore find_ids count inside the
# guest until it reports 200 (index built) or the timeout hits. Runs as root
# in the guest; the count probe runs as the session user with session.env.
# Prints one line per poll: "<epoch> <guest-uptime> COUNT <n> elapsed <s>"
# Exit 0 when COUNT 200 seen, 1 on timeout.
TMO=${1:-300}
i=0
while [ "$i" -lt "$TMO" ]; do
    OUT=$(su olpc -c 'set -a; . /tmp/d35-ev/session.env; set +a; python3 /tmp/d36-tools/d36-count.py count' 2>/dev/null)
    UP=$(cut -d' ' -f1 /proc/uptime 2>/dev/null)
    echo "$(date +%s) $UP ${OUT:-NO-REPLY}"
    case "$OUT" in
        *"COUNT 200"*) exit 0 ;;
    esac
    i=$((i + 5))
    sleep 5
done
exit 1