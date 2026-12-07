#!/bin/bash
# wait-for-lock.sh — read-only lock waiter (rule 10: wait and retry, never force).
# Polls `xo-lock show` on .152 every 60s. Exits 0 when the lock is free or held by 'systems'
# (i.e. I can take it); exits 1 if still held by another agent after MAXMIN minutes.
# Does NOT take the lock — acquisition is deliberate, by the agent, with a reason.
MAXMIN=${1:-60}
INTERVAL=60
deadline=$(( $(date +%s) + MAXMIN*60 ))
while true; do
    out=$(ssh -o ConnectTimeout=8 -o BatchMode=yes root@192.168.3.152 'xo-lock show' 2>&1)
    # Held by SOMEONE: a "held by" line exists. Held by systems => I can take it. Otherwise keep waiting.
    if echo "$out" | grep -qi "held by systems"; then
        echo "LOCK HELD BY SYSTEMS at $(date -u +%H:%M:%S)UTC"; echo "$out"; exit 0
    fi
    if ! echo "$out" | grep -qi "held by"; then
        # No "held by" line => free (robust to whatever the free-format string is).
        echo "LOCK FREE at $(date -u +%H:%M:%S)UTC"; echo "$out"; exit 0
    fi
    if [ "$(date +%s)" -ge "$deadline" ]; then
        echo "STILL HELD AFTER ${MAXMIN}m at $(date -u +%H:%M:%S)UTC"; echo "$out"; exit 1
    fi
    sleep "$INTERVAL"
done