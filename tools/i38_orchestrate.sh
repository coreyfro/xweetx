#!/bin/bash
# i38_orchestrate.sh LABEL [PRE_REBOOT_CARD_CMD] — one Instruction-38 boot cycle, Pi side.
#
#   renew lock -> (optional pre-reboot card cmd, e.g. 'xo-kernel try dm73') ->
#   T0 + reboot -> wait SSH (reboot-cmd->SSH, includes shutdown+firmware) ->
#   first-contact facts (uptime, uname, /dev/mem, bootid) -> ('xo-kernel ok' if a
#   trial was armed) -> launch the card-side i38_boot.sh via nohup (its stderr and
#   pre-exec stdout go to /root/i38_boot-LABEL.nohup.log on the card rootfs,
#   visible even if the drive-side artifact dir never appears) -> wait past the
#   idle window, poll for DONE -> pull artifacts to ~/Build/Apps/artifacts/i38/LABEL/.
#
# Runtime ~18-22 min. The card-side script survives SSH drops (nohup, logs to the
# USB drive). The operator polls this job directly every few minutes.
set -u
set -o pipefail   # architect 2c4f732: pipelines whose result is checked must fail loudly
L=${1:?usage: i38_orchestrate.sh LABEL [PRE_REBOOT_CARD_CMD]}
PRE=${2:-}
CARD=root@192.168.3.152
SSHO="-o BatchMode=yes -o ConnectTimeout=8 -o ServerAliveInterval=10 -o ServerAliveCountMax=3"
OUT=$HOME/Build/Apps/artifacts/i38/$L
mkdir -p "$OUT"
LOG=$OUT/orchestrator.log
log(){ echo "$(date -u '+%H:%M:%S') $*" | tee -a "$LOG"; }

log "=== boot cycle $L start (pre='${PRE}') ==="
ssh $SSHO $CARD 'xo-lock show' 2>&1 | tee -a "$LOG"
if [ -n "$PRE" ]; then log "pre-reboot card cmd: $PRE"; ssh $SSHO $CARD "$PRE" 2>&1 | tee -a "$LOG"; fi
ssh $SSHO $CARD "xo-lock take apps 'Instruction 38 $L'" 2>&1 | tee -a "$LOG"

# Optional filming (A-9: "film all 3 boots"): set FILM_DIR=<dir> (and optionally
# FILM_DUR=<s>, default 280 <= the 300 s bounded-capture cap) to start tools/cam_film.sh
# just before the reboot; wait for its film_start_epoch line so the film anchor and T0
# line up. Best-effort: a camera failure is logged, never blocks the measurement.
if [ -n "${FILM_DIR:-}" ]; then
  mkdir -p "$FILM_DIR"
  FDUR="${FILM_DUR:-280}"
  ( "$(dirname "$0")/cam_film.sh" "$FDUR" "$FILM_DIR/film-$L.avi" > "$OUT/film-$L.log" 2>&1 & )
  FWT=0
  while [ $FWT -lt 15 ] && ! grep -q film_start_epoch "$OUT/film-$L.log" 2>/dev/null; do
    sleep 1; FWT=$((FWT+1))
  done
  log "camera film: $(head -1 "$OUT/film-$L.log" 2>/dev/null) -> $FILM_DIR/film-$L.avi (${FDUR}s)"
fi

T0=$(date +%s.%N); log "T0=$T0 issuing reboot"
ssh $SSHO $CARD 'sync; reboot' >/dev/null 2>&1 || true
sleep 5
UP=0
for i in $(seq 1 60); do sleep 5; if ssh $SSHO $CARD true 2>/dev/null; then UP=1; break; fi; done
if [ $UP != 1 ]; then log "FAIL: SSH not up within 305 s"; exit 1; fi
T1=$(date +%s.%N)
awk -v a="$T0" -v b="$T1" 'BEGIN{printf "== reboot-cmd->SSH: %.1f s\n", b-a}' | tee -a "$LOG"
ssh $SSHO $CARD "echo card-uptime-at-first-contact=\$(cut -d' ' -f1 /proc/uptime); uname -r; ls -la /dev/mem; xo-lock bootid; xo-lock show" 2>&1 | tee -a "$LOG"
ssh $SSHO $CARD "xo-lock take apps 'Instruction 38 $L (post-boot)'" 2>&1 | tee -a "$LOG"
[ -n "$PRE" ] && { log "cancelling trial guard (xo-kernel ok)"; okout=$(ssh $SSHO $CARD 'xo-kernel ok' 2>&1); okrc=$?; printf '%s\n' "$okout" >> "$LOG"; [ $okrc -eq 0 ] || log "WARN: xo-kernel ok FAILED rc=$okrc -- trial guard WILL fire at TRIAL_TIMEOUT"; }

log "launching card-side boot script"
ssh $SSHO $CARD "nohup sh /root/i38_boot.sh $L </dev/null >>/root/i38_boot-$L.nohup.log 2>&1 & echo launched-pid=\$!" 2>&1 | tee -a "$LOG"

sleep 150
log "early sanity check (nohup log):"
ssh $SSHO $CARD "tail -5 /root/i38_boot-$L.nohup.log 2>/dev/null; echo ---; tail -3 /mnt/xosugar-drive/i38/$L/log 2>/dev/null" 2>&1 | tee -a "$LOG"

sleep 750   # stay off the card through the idle window AND captures; later polls
            # land in the launch/bench phase (passive tail only, never X traffic)
DONE=0
for i in $(seq 1 100); do
  # FATAL lives in the DRIVE log (the card script exec-redirects there after mount);
  # the nohup log only carries pre-exec output. Check both + the FAILED marker
  # (RB1 lesson: a hard failure without DONE would otherwise burn the whole
  # 50-min poll budget before the artifacts even get pulled).
  if ssh $SSHO $CARD "grep -q FATAL /root/i38_boot-$L.nohup.log /mnt/xosugar-drive/i38/$L/log 2>/dev/null || test -f /mnt/xosugar-drive/i38/$L/FAILED" 2>/dev/null; then
    log "FAIL: card script reported FATAL — logs follow:"
    ssh $SSHO $CARD "echo '-- nohup log:'; cat /root/i38_boot-$L.nohup.log 2>/dev/null; echo '-- drive log (tail 30):'; tail -30 /mnt/xosugar-drive/i38/$L/log 2>/dev/null" 2>&1 | tee -a "$LOG"
    break
  fi
  if ssh $SSHO $CARD "test -f /mnt/xosugar-drive/i38/$L/DONE" 2>/dev/null; then DONE=1; break; fi
  ssh $SSHO $CARD "tail -2 /mnt/xosugar-drive/i38/$L/log 2>/dev/null; tail -2 /root/i38_boot-$L.nohup.log 2>/dev/null" 2>/dev/null | tee -a "$LOG"
  sleep 30
done
[ $DONE = 1 ] || log "WARN: DONE not seen within the polling budget"

log "pulling artifacts"
if ssh $SSHO $CARD "cd /mnt/xosugar-drive/i38/$L 2>/dev/null && tar cf - ." 2>/dev/null | tar xf - -C "$OUT" 2>/dev/null; then
  log "pull ok"
else
  log "WARN: artifact pull failed (see above)"
fi
grep -E "start->home|RESULT|5a=|5b=|calc rc|== DONE|FAILED|TIMEOUT|reboot-cmd|kernel:|EE count|SHELL REGISTERED|session bus|SUGAR_VERSION" "$OUT/log" "$LOG" 2>/dev/null | tee -a "$OUT/summary.txt"
log "artifacts: $(ls "$OUT" | tr '\n' ' ')"
log "=== boot cycle $L end ==="