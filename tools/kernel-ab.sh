#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# kernel-ab.sh XO_ADDRESS xo1|xo4 TAG [TAG...]
#
# Unattended kernel A/B testing (WP-11). For each TAG:
#   * the ACTIVE kernel (normally the release): a plain reboot, then the smoke test;
#   * any other kernel: a ONE-SHOT trial (`xo-kernel try TAG`, reboot), check that TAG is really
#     running, `xo-kernel ok` (holds off the trial guard), smoke test, then a plain reboot, which
#     lands back on the active kernel because the firmware has already cleared its one-shot flag.
# BENCH=1 also runs tools/xo-bench.sh (stock-comparable benchmarks, about 2 min) on every kernel that boots,
# BENCH_SETTLE seconds (default 60) after the smoke test; its bench_* keys become rows of the report table.
# A trial kernel that panics reboots by itself after 10 s (XO-1); one that boots but can't be
# reached is rebooted by the trial guard after TRIAL_TIMEOUT (900 s). Either way the XO comes back
# on the active kernel and the trial is recorded as FAILED. Only a hard hang needs a person
# (power off and on, nothing else: the next boot is the active kernel).
# Writes reports/kernel-ab-BOARD-<UTC>.md and the raw key=value files in reports/kernel-ab-raw/.
# Needs: root SSH by key (\sshkeys.pub, rule 9); `reboot` working on the board (XO-1: yes).
set -u
HOST=${1:?usage: kernel-ab.sh XO_ADDRESS xo1|xo4 TAG [TAG...]}
BOARD=${2:?board}; shift 2
[ $# -ge 1 ] || { echo "give at least one TAG" >&2; exit 2; }
case $BOARD in xo1) ARCH=i586 ;; xo4) ARCH=armv7l ;; *) echo "board: xo1 or xo4" >&2; exit 2 ;; esac
BOOT_WAIT=${BOOT_WAIT:-300}       # a good kernel answers SSH within this
RETURN_WAIT=${RETURN_WAIT:-1200}  # a failed trial is back on the active kernel within this (guard 900 s + boot)
HANG_WAIT=${HANG_WAIT:-1800}      # after a hard hang: time for a person to power-cycle
SETTLE=${SETTLE:-30}; POLL=${POLL:-10}
EXT=$(cd "$(dirname "$0")/.." && pwd)
STAMP=$(date -u +%Y%m%dT%H%MZ)
RAW=$EXT/reports/kernel-ab-raw/$BOARD-$STAMP; mkdir -p "$RAW"
REPORT=$EXT/reports/kernel-ab-$BOARD-$STAMP.md
SSHO="-o BatchMode=yes -o ConnectTimeout=8 -o ServerAliveInterval=5 -o ServerAliveCountMax=2"
idcheck='m=$(uname -m); case $m in i?86) m=i586;; esac; [ "$m" = '"$ARCH"' ] || { echo "WRONG MACHINE: $m" >&2; exit 3; }'
xo() { ssh $SSHO "root@$HOST" "$idcheck; $*"; }
log() { echo "$(date -u +%H:%M:%S) $*"; }
running_tag() { xo xo-kernel status | sed -n 's/^running: .* (tag \(.*\))$/\1/p'; }
active_tag()  { xo xo-kernel status | sed -n 's/^active: *\([^ ]*\).*/\1/p'; }

wait_up() {   # wait_up SECONDS -> 0 when SSH answers as the right machine
  end=$(( $(date +%s) + $1 ))
  while [ "$(date +%s)" -lt "$end" ]; do
    xo true 2>/dev/null && return 0
    sleep "$POLL"
  done
  return 1
}
reboot_now() { xo "(sleep 2; reboot) >/dev/null 2>&1 &" ; sleep "$SETTLE"; }

wait_up 30 || { echo "cannot reach the $BOARD at $HOST as root (key in \\sshkeys.pub?)" >&2; exit 1; }
FROM=$(xo xo-kernel status | sed -n 's/^firmware: *booted from //p')
case "$FROM" in *usb*|*USB*|*nand*|*NAND*)
  log "the $BOARD booted from $FROM, not its card: trials would change files the firmware never reads."
  log "Needs the owner: remove the USB stick (or boot the card) and reboot. Stopping."; exit 1 ;;
esac
# Take the XO lock as "systems" for the whole run (it lives on the card, so it holds across the reboots);
# renewed before each trial, released at the end. Refuse if the apps agent holds it.
xo "command -v xo-lock >/dev/null" || { log "this XO has no xo-lock: field-upgrade /usr/sbin/xo-lock first (WP-11)"; exit 1; }
if ! xo "xo-lock take systems kernel-ab $* --ttl 120" >/dev/null; then
  log "the XO is locked: $(xo xo-lock show | head -2 | tr '\n' ' ')"; log "stopping; try again when it's free"; exit 1
fi
trap 'xo "xo-lock release systems" >/dev/null 2>&1 || true' EXIT
ACTIVE=$(active_tag)
log "start: booted from ${FROM:-(not reported)}"
log "start: running $(running_tag), active $ACTIVE; testing: $*"
[ "$(running_tag)" = "$ACTIVE" ] || { log "not running the active kernel: reboot it first"; exit 1; }

for t in "$@"; do
  xo "xo-lock take systems kernel-ab $* --ttl 120" >/dev/null || { log "lost the XO lock: stopping"; break; }
  if [ "$t" != "$ACTIVE" ] && ! xo "test -f /boot/boot/k$t.$BOARD"; then
    log "SKIP $t: no k$t.$BOARD on the card"; echo "result=NOT-ON-CARD" > "$RAW/$t"; continue
  fi
  if [ "$t" = "$ACTIVE" ]; then
    log "== $t (active): plain reboot"
    reboot_now
  else
    log "== $t: one-shot trial"
    xo "xo-kernel try $t >/dev/null" || { echo "result=TRY-FAILED" > "$RAW/$t"; log "   'xo-kernel try $t' failed"; continue; }
    reboot_now
  fi

  if wait_up "$BOOT_WAIT"; then
    r=$(running_tag)
    if [ "$r" = "$t" ]; then
      [ "$t" != "$ACTIVE" ] && xo "xo-kernel ok >/dev/null"
      { echo "result=BOOTED"; ssh $SSHO "root@$HOST" "sh -s -- $ARCH" < "$EXT/tools/xo-smoke.sh"
        # BENCH=1: the stock-comparable benchmarks (tools/xo-bench.sh) as extra rows of the table
        if [ "${BENCH:-0}" = 1 ]; then sleep "${BENCH_SETTLE:-60}"; ssh $SSHO "root@$HOST" 'sh -s' < "$EXT/tools/xo-bench.sh" || true; fi
      } > "$RAW/$t"
      log "   BOOTED $(xo uname -r)"
      # the trial kernel's state is gone once we leave it: keep its network view and its log
      xo 'echo "--- ip addr"; ip addr; echo "--- statistics"; grep -r . /sys/class/net/*/statistics; echo "--- dmesg"; dmesg' \
        > "$RAW/$t.dmesg" 2>/dev/null || true
    else
      # came up, but not on the kernel we asked for: the one-shot flag didn't take, or the trial
      # failed so fast that the XO was already back on the active kernel
      { echo "result=CAME-UP-ON-OTHER"; echo "running_tag=$r"; } > "$RAW/$t"
      log "   came up on k$r instead of k$t"
    fi
  else
    log "   no answer within ${BOOT_WAIT}s; waiting up to ${RETURN_WAIT}s for the automatic return"
    if wait_up "$RETURN_WAIT"; then
      { echo "result=FAILED-AUTO-RECOVERED"; echo "running_tag=$(running_tag)"; } > "$RAW/$t"
      log "   FAILED, back on k$(running_tag) by itself"
      xo "cat /boot/trial-k$t.log" > "$RAW/$t.diag" 2>/dev/null &&
        log "   the trial's own diagnostics: $RAW/$t.diag ($(wc -l < "$RAW/$t.diag") lines)"
    else
      echo
      echo ">>> The $BOARD seems hung on k$t. Power it off and on (no keys needed: the next boot is k$ACTIVE)."
      echo ">>> Waiting up to ${HANG_WAIT}s."
      echo
      if wait_up "$HANG_WAIT"; then
        { echo "result=HUNG-POWER-CYCLED"; echo "running_tag=$(running_tag)"; } > "$RAW/$t"
        log "   HUNG, back on k$(running_tag) after a power cycle"
        xo "cat /boot/trial-k$t.log" > "$RAW/$t.diag" 2>/dev/null &&
          log "   the trial's own diagnostics (if it got that far): $RAW/$t.diag"
      else
        echo "result=HUNG" > "$RAW/$t"; log "   still unreachable; stopping"; break
      fi
    fi
  fi

  # back to the active kernel before the next one
  if [ "$(running_tag)" != "$ACTIVE" ]; then
    log "   rebooting back to k$ACTIVE"
    reboot_now
    wait_up "$BOOT_WAIT" || { log "   did not come back from the return reboot; stopping"; break; }
  fi
done
log "end: running $(running_tag 2>/dev/null || echo '?')"

# Side-by-side report: one row per key, one column per tag
{
  echo "# Kernel A/B on the $BOARD, $STAMP"
  echo
  echo "Host \`$HOST\`, active kernel k$ACTIVE. Raw results: \`reports/kernel-ab-raw/$BOARD-$STAMP/\`."
  echo "Generated by \`tools/kernel-ab.sh\` (one-shot trials; see WP-11)."
  echo
  printf '| check |'; for t in "$@"; do printf ' k%s |' "$t"; done; echo
  printf '|---|'; for t in "$@"; do printf '%s' '---|'; done; echo
  keys=$(for t in "$@"; do cat "$RAW/$t" 2>/dev/null; done | cut -d= -f1 | awk '!seen[$0]++')   # only the per-tag result files, not the *.diag snapshots
  for k in $keys; do
    printf '| %s |' "$k"
    for t in "$@"; do v=$(sed -n "s/^$k=//p" "$RAW/$t" 2>/dev/null | head -1); printf ' %s |' "${v:--}"; done
    echo
  done
} > "$REPORT"
log "report: $REPORT"
