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
    # "lock:    free" or no "held by" line => free. "held by systems" => I can take it.
    if echo "$out" | grep -qiE "lock:\s+(free|none)|not held"; then
        echo "LOCK FREE at $(date -u +%H:%M:%S)UTC"; echo "$out"; exit 0
    fi
    if echo "$out" | grep -qi "held by systems"; then
        echo "LOCK HELD BY SYSTEMS at $(date -u +%H:%M:%S)UTC"; echo "$out"; exit 0
    fi
    if [ "$(date +%s)" -ge "$deadline" ]; then
        echo "STILL HELD AFTER ${MAXMIN}m at $(date -u +%H:%M:%S)UTC"; echo "$out"; exit 1
    fi
    sleep "$INTERVAL"
done