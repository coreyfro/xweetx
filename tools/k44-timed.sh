#!/bin/bash
# k44-timed.sh — K44 §5: N timed restarts of the real XO-1, time-to-Home on the card's clock.
#
#   k44-timed.sh N TAG OUT.tsv
#
# Per restart (A-319 + A-338 §5): owner-check (exit 0 or abort), record boot_id, reboot,
# wait for the NEW kernel's dropbear, run tools/xwaitframe.py over an SSH pipe (it watches
# for the jarabe frame window and prints /proc/uptime at map — the card's own clock, no
# Pi-card skew), then 30 s later capture memory at Home + mmc-error count + boot_id.
# A FRAME with uptime > 300 s means the OLD system answered: keep trying.
# Wall clock (reboot command -> FRAME line, Pi clock) is recorded beside it: the reboot
# command to kernel-start gap (shutdown + firmware) is in there, as it was in the old
# camera films. One row per restart, tab separated. Log beside OUT (OUT.log).
set -u
HERE=$(cd "$(dirname "$0")" && pwd); REPO=$HERE/..
N=${1:-3}; TAG=${2:-before}; OUT=${3:-$HOME/k44/timed-$TAG.tsv}
XO=${XO:-root@192.168.3.152}
LOG=$OUT.log
xo() { ssh -o ConnectTimeout=5 -o BatchMode=yes -o ServerAliveInterval=5 -o ServerAliveCountMax=3 "$XO" "$@" 2>/dev/null; }
log() { echo "[$(date -u +%FT%TZ)] $*" | tee -a "$LOG"; }
say() { echo "$@" >> "$OUT"; }

xo true || { log "STOP: .152 does not answer"; exit 1; }
xo '[ -x /usr/sbin/xo-kernel ]' || { log "STOP: not our system"; exit 1; }
printf 'tag\trestart\tuptime_at_frame_s\twallclock_reboot_to_frame_s\tmem_available_kb\tmem_free_kb\tuptime_at_mem_s\tmmc_errors\tboot_id\n' >> "$OUT"

for i in $(seq 1 "$N"); do
  out=$(xo "python3 - --tell 'Hermes (K44 $TAG) restarts this XO now ($i of $N). Log in again in about 3 minutes.'" < "$REPO/tools/owner-check.py"); rc=$?
  log "restart $i of $N owner-check rc=$rc: $out"
  [ $rc -eq 0 ] || { log "STOP: owner-check failed, not restarting"; exit 1; }
  old=$(xo "cat /proc/sys/kernel/random/boot_id")
  T0=$(date +%s.%N)
  xo "sync; (sleep 2; reboot) >/dev/null 2>&1 </dev/null &" || { log "STOP: reboot command failed"; exit 1; }
  log "restart $i of $N: reboot issued (old boot ${old:0:8})"
  sleep 12
  line=
  for a in $(seq 1 60); do
    line=$(xo "python /dev/stdin 300" < "$HERE/xwaitframe.py"); rc=$?
    if [ $rc -eq 0 ]; then
      up=$(echo "$line" | awk '{print $2}')
      awk "BEGIN{exit !($up > 300)}" && { log "old system answered (uptime $up): keep trying"; line=; sleep 2; continue; }
      break
    fi
    [ $rc -eq 2 ] && { log "restart $i: detector TIMEOUT (no frame in 300 s)"; break; }
    sleep 2
  done
  [ -n "$line" ] || { say "$TAG\t$i\tFAIL\t-\t-\t-\t-\t-\t-"; log "restart $i: FAILED, row written, next"; sleep 15; continue; }
  T1=$(date +%s.%N)
  up=$(echo "$line" | awk '{print $2}'); win=$(echo "$line" | awk '{print $4}')
  wall=$(awk "BEGIN{printf \"%.1f\", $T1 - $T0}")
  log "restart $i of $N: FRAME win $win uptime ${up}s wallclock ${wall}s"
  sleep 30
  mem=$(xo "grep -E '^MemAvailable' /proc/meminfo | awk '{print \$2}'; grep -E '^MemFree' /proc/meminfo | awk '{print \$2}'; cut -d' ' -f1 /proc/uptime; cat /proc/sys/kernel/random/boot_id; dmesg | grep -ci 'mmc.*error'")
  ma=$(echo "$mem" | sed -n 1p); mf=$(echo "$mem" | sed -n 2p); um=$(echo "$mem" | sed -n 3p); bid=$(echo "$mem" | sed -n 4p); mm=$(echo "$mem" | sed -n 5p)
  [ "$bid" = "$old" ] && { log "restart $i: boot_id UNCHANGED — measurement suspect"; }
  say "$TAG\t$i\t$up\t$wall\t$ma\t$mf\t$um\t$mm\t$bid"
  log "restart $i of $N done: memory available ${ma} kB, free ${mf} kB, mmc errors ${mm}"
  sleep 15
done
log "all $N restarts done: $OUT"