#!/bin/bash
# zygote-relaunch.sh — is the forked-child deadlock intermittent?
# Runs on SMARTY against a live D100 VM (port 2270) with the zygote already
# up. Launches Write N times through the SAME zygote; reports MAPPED/TIMEOUT
# per launch. A mix of results = race (lock inheritance); all-TIMEOUT =
# deterministic in this environment. Read-only w.r.t. committed artifacts.
set -u
cd "$HOME/d100-vm" || exit 1
PORT=2270
N=${1:-3}
vt() { ssh -o BatchMode=yes -o StrictHostKeyChecking=no \
        -o UserKnownHostsFile=known_hosts -o ConnectTimeout=8 \
        -p "$PORT" root@127.0.0.1 "$@"; }

vt "cat > /tmp/d100/rr.sh" < "$HOME/Build/Personal/xweetx/tools/d100/rr.sh" || exit 1
vt "chmod 755 /tmp/d100/rr.sh; chown olpc /tmp/d100/rr.sh" || exit 1

ZP=$(vt 'for p in /proc/[0-9]*; do
    tr "\0" " " < $p/cmdline 2>/dev/null | grep -q zygote-d100 && { echo ${p#/proc/}; break; }
done' 2>/dev/null | tail -1)
[ -n "$ZP" ] || { echo "no zygote running"; exit 1; }
echo "ZYGOTE pid=$ZP $(vt "grep -E '^(Threads|State)' /proc/$ZP/status" | tr '\n' ' ')"

for i in $(seq 1 "$N"); do
    vt "su -s /bin/sh olpc -c 'sh /tmp/d100/rr.sh $i'" >/dev/null 2>&1
    R=""
    for w in $(seq 1 32); do
        R=$(vt "grep -E '^(MAPPED|TIMEOUT)' /tmp/d100/xlt-rr$i.out 2>/dev/null" | head -1)
        [ -n "$R" ] && break
        sleep 3
    done
    CP=$(vt "sed -n 's/.*child pid \([0-9]*\).*/\1/p' /tmp/d100/launch-rr$i.log 2>/dev/null | head -1")
    echo "RR$i: ${R:-<none>}  child=${CP:-?}"
    [ -n "$CP" ] && vt "kill -TERM $CP 2>/dev/null"
    sleep 3
done
