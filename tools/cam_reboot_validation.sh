#!/bin/bash
# cam_reboot_validation.sh — filmed warm-reboot validation runner (Instruction 40,
# item 5). Films a bounded 5-fps recording of a warm reboot of the card's resting
# setup, concurrently probes network/sshd recovery from the Pi (TCP-22, ICMP,
# full SSH — every probe logged to probe.log, key moments flagged), then
# collects the software-side timing evidence (persistent syslog, dmesg,
# uptime/boot_id, Xorg log, Sugar per-session log dirs). All timestamps are
# Pi-clock UTC; the card's clocks were verified in sync (2026-12-12 04:32 UTC,
# both machines showed the same second).
#
# PRIVACY: the recording is bounded (<=300 s via cam_film.sh), artifacts-only,
# no audio, and covers the run window only (WARMUP s of pre-trigger baseline +
# DUR s). Frames never enter the repo.
#
# Usage: cam_reboot_validation.sh [duration_s]   (default 180)
# Env:   XO=${XO:-root@192.168.3.152}  WARMUP=${WARMUP:-8}  SSH_POLL_MAX=${SSH_POLL_MAX:-240}
set -u
REPO="$(cd "$(dirname "$0")/.." && pwd)"
CAMDIR="${CAMDIR:-$HOME/Build/Apps/artifacts/cam}"
SCRATCH="${SCRATCH_DIR:-$HOME/.hermes/cache/scratch/item5-$(date -u +%Y%m%dT%H%M%SZ)}"
DUR="${1:-180}"
WARMUP="${WARMUP:-8}"
XO="${XO:-root@192.168.3.152}"
IPO="${XO#*@}"
SSH_POLL_MAX="${SSH_POLL_MAX:-240}"
mkdir -p "$SCRATCH"
LOG="$SCRATCH/run.log"
PROBE="$SCRATCH/probe.log"
exec >"$LOG" 2>&1
ts() { date -u +%FT%T.%3NZ; }
epoch() { date -u +%s.%3N; }
xosh() { ssh -n -o ConnectTimeout=5 -o BatchMode=yes "$XO" "$@"; }

echo "=== item5 filmed reboot validation — $(ts) ==="
echo "duration=${DUR}s warmup=${WARMUP}s target=$XO scratch=$SCRATCH"

echo "--- pre-state ($(ts)) ---"
xosh 'echo XO_DATE=$(date -u +%FT%TZ); echo BOOT_START=$(uptime -s); echo BOOT_ID=$(cat /proc/sys/kernel/random/boot_id); echo UPTIME_S=$(cut -d" " -f1 /proc/uptime)' | tee "$SCRATCH/pre-state.txt"

echo "--- starting film ($(ts)) ---"
FILM="$CAMDIR/film-item5-$(date -u +%Y%m%dT%H%M%SZ).avi"
nohup bash "$REPO/tools/cam_film.sh" "$DUR" "$FILM" >"$SCRATCH/film.out" 2>&1 &
FILM_PID=$!
sleep "$WARMUP"   # pre-trigger baseline: resting wizard, same-session reference

T0=$(epoch); T0H=$(ts)
echo "T0_H=$T0H T0_EPOCH=$T0"
ssh -n -o ConnectTimeout=5 "$XO" reboot >/dev/null 2>&1 &
RPID=$!
wait "$RPID"; RRC=$?
echo "reboot_command_returned=$(ts) rc=$RRC"

echo "--- network/sshd recovery probes (max ${SSH_POLL_MAX}s; every probe in probe.log) ---"
echo "# iso offset_s tcp ping ssh_attempt" >"$PROBE"
SAW_DOWN=0; SSH_UP_E=""; SSH_UP_H=""
TCP_DOWN_E=""; TCP_UP_AFTER_E=""; TCP_UP_AFTER_H=""
PING_DOWN_E=""; PING_UP_AFTER_E=""; PING_UP_AFTER_H=""
LIM=$(( $(epoch | cut -d. -f1) + SSH_POLL_MAX ))
IT=0
while :; do
  NOW=$(epoch); [ "${NOW%%.*}" -ge "$LIM" ] && { echo "probe_timeout_after=${SSH_POLL_MAX}s"; break; }
  OFF=$(awk -v a="$NOW" -v b="$T0" 'BEGIN{printf "%.2f", a-b}')
  if timeout 1 bash -c "exec 3<>/dev/tcp/$IPO/22" 2>/dev/null; then t=UP; else t=DOWN; fi
  if [ "$t" = DOWN ]; then
    SAW_DOWN=1
    [ -z "$TCP_DOWN_E" ] && { TCP_DOWN_E=$NOW; echo "tcp_first_down at $(ts) offset=${OFF}s"; }
  else
    if [ -n "$TCP_DOWN_E" ] && [ -z "$TCP_UP_AFTER_E" ]; then
      TCP_UP_AFTER_E=$NOW; TCP_UP_AFTER_H=$(ts)
      echo "tcp_up_after_down at $(ts) offset=${OFF}s"
    fi
  fi
  if ping -c1 -W1 "$IPO" >/dev/null 2>&1; then p=UP; else p=DOWN; fi
  if [ "$p" = DOWN ]; then
    [ -z "$PING_DOWN_E" ] && { PING_DOWN_E=$NOW; echo "ping_first_down at $(ts) offset=${OFF}s"; }
  else
    if [ -n "$PING_DOWN_E" ] && [ -z "$PING_UP_AFTER_E" ]; then
      PING_UP_AFTER_E=$NOW; PING_UP_AFTER_H=$(ts)
      echo "ping_up_after_down at $(ts) offset=${OFF}s"
    fi
  fi
  # full-SSH confirmation: only after the network was seen down (a dying sshd of
  # the old boot can answer for a moment after T0); hard 4 s cap so one hung
  # attempt cannot stall the loop and mask transitions (run 1 lesson).
  s=SKIP
  if [ -z "$SSH_UP_E" ] && [ "$SAW_DOWN" = 1 ] && [ "${NOW%%.*}" -ge $(( ${T0%%.*} + 5 )) ]; then
    s=FAIL
    if timeout 4 ssh -n -o BatchMode=yes -o ConnectTimeout=2 "$XO" true 2>/dev/null; then
      s=OK; SSH_UP_E=$NOW; SSH_UP_H=$(ts)
      echo "ssh_login_ok at $SSH_UP_H offset=${OFF}s"
    fi
  fi
  echo "$(ts) off=$OFF tcp=$t ping=$p ssh=$s" >>"$PROBE"
  IT=$((IT+1))
  [ -n "$SSH_UP_E" ] && break
  sleep 0.25
done
echo "probe_summary: iters=$IT tcp_first_down=${TCP_DOWN_E:-NEVER} tcp_up_after_down=${TCP_UP_AFTER_H:-NEVER}(${TCP_UP_AFTER_E:-}) ping_first_down=${PING_DOWN_E:-NEVER} ping_up_after_down=${PING_UP_AFTER_H:-NEVER}(${PING_UP_AFTER_E:-}) ssh_ok=${SSH_UP_H:-NEVER}(${SSH_UP_E:-})"

echo "--- waiting for film ($(ts)) ---"
wait "$FILM_PID"; FRC=$?
echo "film_done rc=$FRC path=$FILM"
ls -la "$FILM" 2>/dev/null
echo "--- film.out ---"; cat "$SCRATCH/film.out"

sleep 3
echo "--- post-boot state + software logs ($(ts)) ---"
xosh 'echo XO_DATE=$(date -u +%FT%TZ); echo BOOT_START=$(uptime -s); echo BOOT_ID=$(cat /proc/sys/kernel/random/boot_id); echo UPTIME_S=$(cut -d" " -f1 /proc/uptime); echo "--- procs ---"; ps w | grep -E "sugar|Xorg|syslogd|dropbear" | grep -v grep' >"$SCRATCH/xo-post.txt" 2>&1
xosh 'dmesg' >"$SCRATCH/dmesg.txt" 2>&1
xosh 'echo LINES=$(wc -l < /var/lib/xo-log/messages 2>/dev/null); tail -n 900 /var/lib/xo-log/messages 2>/dev/null || echo NO_PERSISTENT_SYSLOG' >"$SCRATCH/syslog-tail.txt" 2>&1
# Xorg: the card's log is /var/log/Xorg.0.0.log (doubled display number); generic
# paths kept as fallback.
xosh 'for f in /var/log/Xorg.0.0.log /var/log/Xorg.0.log /root/.local/share/xorg/Xorg.0.log /home/olpc/.local/share/xorg/Xorg.0.log; do [ -f "$f" ] && { echo "=== $f ==="; stat -c "path=%n size=%s mtime_epoch=%Y" "$f" 2>/dev/null; cat "$f"; }; done' >"$SCRATCH/xo-xorg.txt" 2>&1
# Sugar: per-session dirs are named by session-start epoch; collect each one's
# logs plus dir mtimes (dir creation = session start).
xosh 'echo "=== sugar logs tree ==="; ls -laR /home/olpc/.sugar/default/logs/ 2>/dev/null; for d in /home/olpc/.sugar/default/logs/*/; do echo "=== DIR $d ==="; stat -c "mtime_epoch=%Y" "$d" 2>/dev/null; for f in "$d"*.log; do [ -f "$f" ] && { echo "--- $f ---"; stat -c "size=%s mtime_epoch=%Y" "$f"; tail -n 60 "$f"; }; done; done; echo "=== top-level sugar logs ==="; for f in /home/olpc/.sugar/default/logs/*.log; do [ -f "$f" ] && { echo "--- $f ---"; stat -c "size=%s mtime_epoch=%Y" "$f"; tail -n 40 "$f"; }; done' >"$SCRATCH/xo-sugar.txt" 2>&1
# Sanity: X alive; root-window capture size (pixel data stays on the card)
xosh 'command -v xwd >/dev/null && DISPLAY=:0 xwd -root -silent | wc -c' >"$SCRATCH/xwd-size.txt" 2>&1

echo "=== RUN COMPLETE $(ts) ==="
echo "summary: T0=$T0H ($T0) tcp_up_after_down=${TCP_UP_AFTER_H:-NEVER} ping_up_after_down=${PING_UP_AFTER_H:-NEVER} ssh_ok=${SSH_UP_H:-NEVER} film=$FILM rc=$FRC scratch=$SCRATCH"
