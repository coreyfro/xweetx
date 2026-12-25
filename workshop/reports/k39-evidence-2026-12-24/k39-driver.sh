#!/bin/bash
# k39-driver.sh — K39: release-image numbers on .152 (our card only), three cold boots,
# 10 minutes untouched at Home before each SUGAR_IDLE=1 bench run. Lock taken with reason.
set -u
XO=root@192.168.3.152
SSH="ssh -o ConnectTimeout=8 -o BatchMode=yes -o StrictHostKeyChecking=accept-new"
OUT=/home/skorpin/.hermes/cache/scratch/k39
REPO=/home/skorpin/Build/Personal/xweetx
mkdir -p "$OUT"
LOG=$OUT/driver.log
exec >> "$LOG" 2>&1
echo "=== K39 driver start $(date -u +%H:%M:%S)UTC ==="

# identity gate re-check (K39: our card only)
gate=$($SSH $XO 'uname -m; uname -r; grep -c BEETX /etc/os-release' 2>/dev/null)
echo "identity gate: $gate"
case "$gate" in
  i586*6.18.70*BEETX*|i586*6.18.70*[12]*) echo "GATE PASS";;
  *) echo "GATE FAIL — aborting"; exit 1;;
esac

# take the lock (K38 syntax; ttl 90 covers the ~50 min session)
$SSH $XO 'xo-lock take systems "cron-2100 K39 release-image bench, 3 cold boots + idle" --ttl 90' \
  && echo "LOCK TAKEN" || { echo "LOCK-TAKE-FAILED — aborting"; exit 1; }

for RUN in 1 2 3; do
  echo "=== RUN $RUN start $(date -u +%H:%M:%S)UTC ==="
  bootid_before=$($SSH $XO 'cat /proc/sys/kernel/random/boot_id' 2>/dev/null)
  # reboot (nohup so the SSH drop cannot kill it); confirm a new bootid comes back
  $SSH $XO 'nohup sh -c "sleep 1; reboot" >/dev/null 2>&1 &' >/dev/null 2>&1
  sleep 25
  up=0
  for i in $(seq 1 72); do
    if $SSH $XO 'true' 2>/dev/null; then up=1; break; fi
    sleep 5
  done
  if [ "$up" != 1 ]; then echo "RUN $RUN: SSH never came back after reboot — skipping"; continue; fi
  bootid_after=$($SSH $XO 'cat /proc/sys/kernel/random/boot_id' 2>/dev/null)
  echo "RUN $RUN: SSH up after ~$((25 + i*5))s; bootid ${bootid_before:0:8} -> ${bootid_after:0:8}"
  # wait for the Sugar session (this image's session process is `python3 -m jarabe.main`;
  # there is NO process named sugar-session here — pgrep -af sugar returns empty)
  home=0
  for i in $(seq 1 60); do
    if $SSH $XO 'ps 2>/dev/null | grep -q "[j]arabe.main"' 2>/dev/null; then home=1; break; fi
    sleep 5
  done
  if [ "$home" != 1 ]; then echo "RUN $RUN: jarabe.main never appeared — skipping"; continue; fi
  echo "RUN $RUN: jarabe.main up (Home paints seconds later); 600 s untouched idle window starts $(date -u +%H:%M:%S)UTC (no SSH until it ends)"
  sleep 600
  echo "RUN $RUN: idle window done $(date -u +%H:%M:%S)UTC; bench start"
  $SSH $XO 'SUGAR_IDLE=1 sh -s' < "$REPO/tools/xo-bench.sh" > "$OUT/k39-run$RUN.txt" 2> "$OUT/k39-run$RUN.err"
  echo "RUN $RUN: bench done rc=$? -> k39-run$RUN.txt"
done

$SSH $XO 'xo-lock release systems' >/dev/null 2>&1 && echo "LOCK RELEASED" || echo "lock release: (already free / rebooted)"
echo "=== K39 driver done $(date -u +%H:%M:%S)UTC ==="