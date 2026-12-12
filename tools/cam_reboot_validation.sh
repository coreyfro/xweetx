#!/bin/bash
# cam_reboot_validation.sh — filmed warm-reboot validation runner (Instruction 40,
# item 5). Films a bounded 5-fps recording of a warm reboot of the card's resting
# setup, concurrently probes network/sshd recovery from the Pi (TCP-22, ICMP,
# full SSH — transitions logged, fine-grained), then collects the software-side
# timing evidence (persistent syslog, dmesg, uptime/boot_id, Xorg and Sugar
# logs). All timestamps are Pi-clock UTC; the card's clocks were verified in
# sync (2026-12-12 04:32 UTC, both machines showed the same second).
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
nohup "$REPO/tools/cam_film.sh" "$DUR" "$FILM" >"$SCRATCH/film.out" 2>&1 &
FILM_PID=$!
sleep "$WARMUP"   # pre-trigger baseline: resting wizard, same-session reference

T0=$(epoch); T0H=$(ts)
echo "T0_H=$T0H T0_EPOCH=$T0"
ssh -n -o ConnectTimeout=5 "$XO" reboot >/dev/null 2>&1 &
RPID=$!
wait "$RPID"; RRC=$?
echo "reboot_command_returned=$(ts) rc=$RRC"

echo "--- network/sshd recovery probes (max ${SSH_POLL_MAX}s; transitions only) ---"
LAST_TCP=""; LAST_PING=""; SSH_UP_E=""; SSH_UP_H=""; TCP_UP_E=""; TCP_UP_H=""; PING_UP_E=""; PING_UP_H=""
LIM=$(( $(epoch | cut -d. -f1) + SSH_POLL_MAX ))
while :; do
  NOW=$(epoch); [ "${NOW%%.*}" -ge "$LIM" ] && { echo "probe_timeout_after=${SSH_POLL_MAX}s"; break; }
  if timeout 1 bash -c "exec 3<>/dev/tcp/$IPO/22" 2>/dev/null; then t=UP; else t=DOWN; fi
  if [ "$t" != "$LAST_TCP" ]; then
    echo "tcp_$t at $(ts) epoch=$NOW"
    if [ "$t" = UP ]; then TCP_UP_E=$NOW; TCP_UP_H=$(ts); else LAST_TCP=""; fi
    LAST_TCP=$t
  fi
  if ping -c1 -W1 "$IPO" >/dev/null 2>&1; then p=UP; else p=DOWN; fi
  if [ "$p" != "$LAST_PING" ]; then
    echo "ping_$p at $(ts) epoch=$NOW"
    if [ "$p" = UP ]; then PING_UP_E=$NOW; PING_UP_H=$(ts); fi
    LAST_PING=$p
  fi
  # full-SSH confirmation: only meaningful once TCP has been seen down-then-up
  # (the dying sshd of the old boot can answer for a moment after T0)
  if [ -z "$SSH_UP_E" ] && [ -n "$TCP_UP_E" ] && [ "${NOW%%.*}" -ge $(( ${T0%%.*} + 8 )) ]; then
    if ssh -n -o BatchMode=yes -o ConnectTimeout=2 "$XO" true 2>/dev/null; then
      SSH_UP_E=$(epoch); SSH_UP_H=$(ts); echo "ssh_login_ok at $SSH_UP_H epoch=$SSH_UP_E"; break
    fi
  fi
  sleep 0.25
done
echo "probe_summary: ping_up=${PING_UP_H:-NEVER}(${PING_UP_E:-}) tcp_up=${TCP_UP_H:-NEVER}(${TCP_UP_E:-}) ssh_ok=${SSH_UP_H:-NEVER}(${SSH_UP_E:-})"

echo "--- waiting for film ($(ts)) ---"
wait "$FILM_PID"; FRC=$?
echo "film_done rc=$FRC path=$FILM"
ls -la "$FILM" 2>/dev/null
echo "--- film.out ---"; cat "$SCRATCH/film.out"

sleep 3
echo "--- post-boot state + software logs ($(ts)) ---"
xosh 'echo XO_DATE=$(date -u +%FT%TZ); echo BOOT_START=$(uptime -s); echo BOOT_ID=$(cat /proc/sys/kernel/random/boot_id); echo UPTIME_S=$(cut -d" " -f1 /proc/uptime); echo "--- procs ---"; ps w | grep -E "sugar|Xorg|syslogd|sshd|dropbear" | grep -v grep' >"$SCRATCH/xo-post.txt" 2>&1
xosh 'dmesg' >"$SCRATCH/dmesg.txt" 2>&1
xosh 'tail -n 500 /var/lib/xo-log/messages 2>/dev/null || echo NO_PERSISTENT_SYSLOG' >"$SCRATCH/syslog-tail.txt" 2>&1
xosh 'for f in /home/olpc/.local/share/xorg/Xorg.0.log /var/log/Xorg.0.log /root/.local/share/xorg/Xorg.0.log; do [ -f "$f" ] && { echo "=== $f ==="; cat "$f"; }; done; echo "=== sugar logs dir ==="; ls -la /home/olpc/.sugar/default/logs/ 2>/dev/null; for f in /home/olpc/.sugar/default/logs/*.log; do [ -f "$f" ] && { echo "--- $f ---"; tail -n 80 "$f"; }; done' >"$SCRATCH/xo-xorg-sugar.txt" 2>&1
# Sanity: X alive and how big a root window capture is (pixel data stays on the card)
xosh 'command -v xwd >/dev/null && DISPLAY=:0 xwd -root -silent | wc -c' >"$SCRATCH/xwd-size.txt" 2>&1

echo "=== RUN COMPLETE $(ts) ==="
echo "summary: T0=$T0H ($T0) ping_up=${PING_UP_H:-NEVER} tcp_up=${TCP_UP_H:-NEVER} ssh_ok=${SSH_UP_H:-NEVER} film=$FILM rc=$FRC scratch=$SCRATCH"
