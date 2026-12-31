#!/bin/sh
# on-152-up.sh -- the moment .152 answers (A-430 §3, A-429 §7, A-426 §2).
#
# One script, commands ready, in the architect's order:
#   1. its log FIRST (read-only, survives flaps and the next reboot)
#   2. install-d112.sh (the watcher version in main; it re-runs owner-check)
# It does NOT do K70 §4: that is interactive and a live run's job.
#
# Called by the ping watcher (~/xo-logs/ping-watch-152-v2.sh) on each up-edge
# while no guard file exists, or by hand:  sh tools/d112/on-152-up.sh
#
# Exit codes: 0 installed (guard set) · 1 no SSH (retry later) · 2 identity
# gate failed (wrong machine -- leave alone) · 3 log captured but install
# deferred (lock held by another session) · 4 install failed (lock kept).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
XO=root@192.168.3.152
SSH="ssh -o ConnectTimeout=6 -o BatchMode=yes -o StrictHostKeyChecking=accept-new"
TS=$(date +%Y%m%d-%H%M%S)
OUT=$HOME/xo-logs/152-return-$TS
GUARD=$HOME/xo-logs/152-on-up-done
LOCKNAME="cron-$(date +%H%M)-d112k70"

say() { printf '%s\n' "$*"; }
mkdir -p "$OUT"
say "== on-152-up $TS -> $OUT =="

# --- 0. SSH must answer (ping alone is not enough; dropbear has to be up) ---
ok=no
for i in 1 2 3; do
    if $SSH "$XO" true >/dev/null 2>&1; then ok=yes; break; fi
    say "ssh probe $i: no answer"
    sleep 10
done
[ "$ok" = yes ] || { say "ON-152-UP: no SSH after 3 tries -- retry later"; exit 1; }

# --- 1. identity gate (rule 8): is this the bench XO-1 and not a stray lease? ---
if ! $SSH "$XO" 'test "$(uname -m)" = i586 && test -x /usr/sbin/xo-kernel && ip -4 -o addr | grep -q " 192\.168\.3\.152/"'; then
    say "ON-152-UP: IDENTITY GATE FAILED -- this is not the bench XO-1; leaving it alone"
    exit 2
fi
say "identity gate: ok"

# --- 2. LOG FIRST (A-426 §2: before anything else; A-429 §5: datastore.log too) ---
$SSH "$XO" dmesg                          > "$OUT/dmesg.log"        2>&1
$SSH "$XO" 'cat /var/log/messages'        > "$OUT/messages.log"     2>&1
$SSH "$XO" 'cat /var/log/usb-net-watch.log 2>/dev/null || true' > "$OUT/usb-net-watch.log" 2>&1
$SSH "$XO" 'ls -la /home/olpc/.sugar/default/logs/ 2>/dev/null'  > "$OUT/sugar-logs-listing.txt" 2>&1
$SSH "$XO" 'cat /home/olpc/.sugar/default/logs/datastore.log 2>/dev/null || true' > "$OUT/datastore.log" 2>&1
$SSH "$XO" 'uptime; cat /proc/cmdline; cat /proc/sys/kernel/random/boot_id' > "$OUT/boot-info.txt" 2>&1
$SSH "$XO" /usr/sbin/xo-lock show         > "$OUT/xo-lock-before.txt" 2>&1
# A-426 §2: every line on usb, asix, eth and -110 (goes into the status):
grep -iE "usb|asix|eth|-110" "$OUT/dmesg.log" > "$OUT/dmesg-net-lines.txt" 2>/dev/null
say "logs saved: $(ls "$OUT" | tr '\n' ' ')"

# --- 3. lock (card-change rule): this session must hold it to install ---
holder=$($SSH "$XO" /usr/sbin/xo-lock holder 2>/dev/null)
case "$holder" in cron-*k70) LOCKNAME=$holder ;; esac    # our own, from before
if [ -n "$holder" ] && [ "$holder" != "$LOCKNAME" ]; then
    say "ON-152-UP: lock held by '$holder' -- install DEFERRED (log is saved; retry later)"
    exit 3
fi
if ! $SSH "$XO" "/usr/sbin/xo-lock take $LOCKNAME D112-install-then-K70 --ttl 240"; then
    say "ON-152-UP: could not take the lock -- install DEFERRED"
    exit 3
fi
say "lock: taken as $LOCKNAME (240 min)"

# --- 4. install the watcher version in main (owner-check gate inside) ---
if ! sh "$REPO/tools/d112/install-d112.sh" 2>&1 | tee "$OUT/install.log"; then
    say "ON-152-UP: INSTALL FAILED -- lock kept, no guard; a run must look at $OUT/install.log"
    exit 4
fi
# install-d112.sh pipes through tee above; check its own verdict in the log
grep -q "installed. It is dormant" "$OUT/install.log" || {
    say "ON-152-UP: INSTALL VERDICT MISSING in install.log -- lock kept, no guard"
    exit 4
}

# --- 5. done: guard so the watcher stops retrying ---
date '+%F %T' > "$GUARD"
say "ON-152-UP: COMPLETE -- log saved, watcher installed, guard set."
# the work is done, so the lock goes too: on 12-31 it stayed, and the next run took it for somebody else's (A-439)
$SSH "$XO" "/usr/sbin/xo-lock release $LOCKNAME"
say "Next: K70 §4, with a lock of its own."
exit 0