#!/bin/sh
# i38_boot.sh LABEL — Instruction 38 per-boot lean measurement, runs ON THE CARD.
#
# Sequence (architect directive 2026-12-11, Instruction 38 items 2-3; 5a/5b method
# switched per A-9 re-measure):
#   WAIT FOR THE USB DRIVE MOUNT -> kernel//dev/mem/GEODE checks -> S90 keeper
#   stop + single-Sugar-stack confirm (/proc scan; strays killed and recorded)
#   -> XO_SUGAR_TREE=modern start with a window-tree start->home proxy (1 Hz
#   polls, no GetImage) -> single confirm shot -> 10 untouched minutes ->
#   meminfo/RSS/vmstat/zram/swaps/dmesg captures -> Calculate then Paint via
#   sugar-launch INSIDE the chroot (tools/sl_measure.py, A-1 method; shell-
#   registration probe first), programmatic stop (tools/sl_stop.py), F3 home
#   between -> bench last (end of cycle, home-idle).
#
# All workshop/logs/artifacts land in /mnt/xosugar-drive/i38/LABEL/ (USB drive, never /tmp).
# Usage: nohup sh /root/i38_boot.sh LABEL </dev/null >>/root/i38_boot-LABEL.nohup.log 2>&1 &
set -u
L=${1:?usage: i38_boot.sh LABEL}
DM=/mnt/xosugar-drive
D=$DM/i38/$L

# THE DRIVE MUST BE MOUNTED FIRST — and nothing else will mount it early: the
# only mounter in the whole flow is xo-sugar-chroot's mount_drive(), which runs
# AFTER this script's own setup (start -> do_mount). On the 2026-12-11 07:25
# boot the old script created its artifact tree on the rootfs ~10 s before
# chroot's mount_drive covered it; on the 08:19 redo a passive wait-for-mount
# FATAL'd after 240 s because nothing would ever mount it. So mount it HERE,
# the same way (LABEL=XOSUGAR, noatime), before any mkdir. chroot's mount_drive
# is idempotent (mounted || ...) and becomes a no-op.
i=0
while ! grep -q " $DM " /proc/mounts 2>/dev/null; do
  DEV=$(blkid -L XOSUGAR 2>/dev/null | head -1 | cut -d: -f1)
  [ -z "$DEV" ] && DEV=$(blkid 2>/dev/null | grep 'LABEL="XOSUGAR"' | head -1 | cut -d: -f1)
  [ -z "$DEV" ] && DEV=$(blkid -t TYPE=ext4 -o device 2>/dev/null | grep "^/dev/sd" | head -1)
  if [ -n "$DEV" ] && [ -b "$DEV" ]; then
    mount -o noatime "$DEV" "$DM" 2>/dev/null && break
  fi
  i=$((i+1))
  if [ $i -gt 90 ]; then echo "FATAL: could not mount XOSUGAR drive (last DEV='$DEV', i=$i)" >&2; exit 1; fi
  sleep 2
done
grep -q " $DM " /proc/mounts || { echo "FATAL: $DM not mounted after mount attempts" >&2; exit 1; }
# Archive any STALE artifact dir from a previous run BEFORE starting: a leftover
# DONE marker would make the orchestrator's poll see a false completion, and
# appended files (log, xo-sugar-start.log) would mix two boots together. (Boot 1
# redo found attempt 2's stale files this way; the 900 s first-poll delay masked
# the stale DONE, but an early-crash script would have been falsely "done".)
if [ -d "$D" ]; then
  mkdir -p "$DM/i38/archive" && mv "$D" "$DM/i38/archive/$L-$(date -u +%Y%m%d%H%M%S)" \
    && echo "== archived stale $D -> $DM/i38/archive/"
fi
mkdir -p "$D" || { echo "FATAL: cannot mkdir $D" >&2; exit 1; }
exec >>"$D/log" 2>&1

echo "== i38_boot $L start $(date -u '+%FT %T') UTC uptime=$(cut -d' ' -f1 /proc/uptime)s"
echo "== kernel: $(uname -r)"
echo "== lock bootid: $(xo-lock bootid 2>/dev/null)"
echo "== /dev/mem:"; ls -la /dev/mem 2>&1
echo "== drive mount: $(grep " $DM " /proc/mounts | head -1)"
XLOG=$(ls /var/log/Xorg.0.*log 2>/dev/null | head -1)
echo "== Xorg log: $XLOG"
if [ -n "$XLOG" ]; then
  echo "-- GEODE lines:"; grep -a -m2 "GEODE" "$XLOG" | head -2
  # Xorg fatal lines are "(EE)" -- the old '\[EE\]' pattern matched nothing (broken
  # metric since 38; RB1's geode-without-devmem crash was invisible to it).
  echo "-- EE count: $(grep -ac '(EE)' "$XLOG")"
fi

# ---- one Sugar stack only (38 item 2) ----
stackscan() {
  for p in /proc/[0-9]*; do
    c=$(tr '\0' ' ' < "$p/cmdline" 2>/dev/null)
    case "$c" in
      *sugar-session*|*metacity*|*jarabe*|*xweetx*)
        echo "  pid=${p#/proc/} uid=$(awk '/^Uid:/{print $2}' "$p/status" 2>/dev/null) cmd=$c" ;;
    esac
  done
}
echo "== stack BEFORE:"; stackscan | tee "$D/stack-before.txt"
# keeper FIRST: its stop TERMs every olpc process, so it must precede any chroot Sugar start
if [ -f /var/run/xweetx-session.pid ] || ps 2>/dev/null | grep -q "[x]weetx-session"; then
  echo "== stopping S90 keeper (/etc/init.d/S90xweetx-session stop)"
  /etc/init.d/S90xweetx-session stop; sleep 3
fi
/usr/sbin/xo-sugar-chroot stop >/dev/null 2>&1 || true
sleep 2
# hard-kill stragglers and RECORD how (38 item 2: "write down how")
for p in /proc/[0-9]*; do
  c=$(tr '\0' ' ' < "$p/cmdline" 2>/dev/null)
  case "$c" in
    *sugar-session*|*metacity*|*jarabe*)
      u=$(awk '/^Uid:/{print $2}' "$p/status" 2>/dev/null)
      if [ -n "$u" ]; then echo "== killing stray pid=${p#/proc/} uid=$u cmd=$c"; kill -TERM "${p#/proc/}" 2>/dev/null; fi ;;
  esac
done
sleep 2
echo "== stack AFTER stops:"; stackscan | tee "$D/stack-after.txt"

# ---- start modern Sugar; time start -> home view (tree proxy, 1 Hz, no GetImage) ----
echo "== t_start $(date +%s.%N)"; date +%s.%N > "$D/t_start"
# start in a backgrounded subshell: whether xo-sugar-chroot start returns promptly
# or blocks holding the session, the measurement sequence must proceed to polling
( XO_SUGAR_TREE=modern /usr/sbin/xo-sugar-chroot start >>"$D/xo-sugar-start.log" 2>&1 & )
JPID=""
i=0
while [ $i -lt 15 ]; do
  for p in /proc/[0-9]*; do
    c=$(tr '\0' ' ' < "$p/cmdline" 2>/dev/null)
    case "$c" in *jarabe.main*) JPID=${p#/proc/}; break ;; esac
  done
  [ -n "$JPID" ] && break
  sleep 2; i=$((i+1))
done
echo "== jarabe pid: $JPID"
if [ -z "$JPID" ]; then echo "FATAL: jarabe never appeared"; touch "$D/FAILED"; exit 1; fi
T0=$(cat "$D/t_start"); hits=0; HH=""
i=0
while [ $i -lt 300 ]; do
  if python /root/xwdump.py 2>/dev/null | grep -q "1200x900 map=viewable pid=$JPID"; then
    hits=$((hits+1))
    if [ $hits -ge 2 ]; then HH=$(date +%s.%N); break; fi
  else
    hits=0
  fi
  i=$((i+1)); sleep 1
done
if [ -n "$HH" ]; then
  echo "$HH" > "$D/t_home"
  awk -v a="$T0" -v b="$HH" 'BEGIN{printf "== start->home: %.1f s\n", b-a}'
else
  echo "== start->home: TIMEOUT (300 s)"
fi
sleep 8
xwd -root -display :0 -silent -out "$D/home-confirm.xwd" 2>/dev/null && echo "== home-confirm shot saved"

# ---- 10 untouched minutes ----
echo "== idle 600 s start $(date -u +%T)"
sleep 600
echo "== idle end $(date -u +%T)"

# ---- late geode re-check (Xorg log may not have existed at script start) ----
if [ -n "$XLOG" ]; then
  echo "-- late GEODE lines:"; grep -a -m2 "GEODE" "$XLOG" | head -2
  echo "-- late EE count: $(grep -ac '(EE)' "$XLOG")"
  # Xorg's fate is sealed by now (idle done): keep the log in the artifacts so a
  # crash is self-documenting (RB1: geode_drv without /dev/mem -> Server terminated).
  cp "$XLOG" "$D/xorg.log" 2>/dev/null && echo "== xorg.log copied ($(wc -c < "$D/xorg.log") bytes)"
fi

# ---- captures (33 item 2) ----
cp /proc/meminfo "$D/meminfo.txt"
cp /proc/vmstat "$D/vmstat.txt"
grep -iE "pswpin|pswpout" /proc/vmstat > "$D/vmstat-swap.txt" 2>&1
cat /proc/swaps > "$D/swaps.txt" 2>&1
{ cat /sys/block/zram0/mm_stat 2>&1; command -v zramctl >/dev/null 2>&1 && zramctl 2>&1; } > "$D/zram.txt"
free > "$D/free.txt" 2>&1
{ for p in /proc/[0-9]*; do
    r=$(awk '/^VmRSS:/{print $2}' "$p/status" 2>/dev/null)
    [ -n "$r" ] && echo "$r ${p#/proc/} $(cat "$p/comm" 2>/dev/null)"
  done | sort -rn | head -30; } > "$D/rss-top30.txt"
awk '/^VmRSS:/{s+=$2} END{printf "TOTAL-VmRSS-MB %.1f\n", s/1024}' /proc/[0-9]*/status > "$D/rss-total.txt" 2>/dev/null
dmesg > "$D/dmesg.txt" 2>&1
echo "== captures done $(date -u +%T)"

# ---- launches (A-9 / A-2 re-measure): sugar-launch 5a/5b, measured by sl_measure.py ----
# A-9: the 5a/5b step is switched from 38's icon-click (i38_measure.py at hard-coded
# 1024x768 coords, unusable at fbdev 1200x900) to `sugar-launch`, the A-1 method.
#   * shell registration is probed ONCE before the first sugar-launch (ListNames must
#     show org.laptop.Shell); a miss is a WARN, the first launch still confirms it.
#   * the session bus address is read from the running sugar-session/jarabe environ.
#   * the launch itself happens INSIDE the tree: sl_measure.py uses the proven
#     m2-sl.sh v4 pattern (chroot + setuid olpc + injected SUGAR_*/DISPLAY/DBUS +
#     execve /usr/bin/sugar-launch). su-olpc NATIVE cannot reach the chroot bundles.
#   * stop is programmatic: sl_stop.py sends WM_DELETE_WINDOW (Journal-saving close),
#     SIGTERM fallback -- 38's toolbar coords are unusable at 1200x900.
# Paint target bundle stays org.laptop.Oficina (the attempt-23 tree's Paint icon
# launches Oficina; org.laptop.Paint finds nothing -- boot 1 attempt 2's false timeout).
# waitgone after each stop: a missed stop is recorded as a WARN instead of silently
# poisoning the next measurement.
TREE=/mnt/xosugar-modern
SPID=""
for p in /proc/[0-9]*; do
  c=$(tr '\0' ' ' < "$p/cmdline" 2>/dev/null)
  case "$c" in *sugar-session*|*jarabe.main*) SPID=${p#/proc/}; break ;; esac
done
DBUS=""
[ -n "$SPID" ] && DBUS=$(tr '\0' '\n' < /proc/$SPID/environ 2>/dev/null | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p' | head -1)
echo "== sugar-session pid=$SPID"
echo "== session bus: $(printf '%s' "$DBUS" | cut -c1-40)"
if [ -z "$DBUS" ]; then echo "== FATAL: no session bus; cannot probe or launch"; touch "$D/FAILED"; exit 1; fi
# one-time shell-registration probe (A-9): the session bus socket lives in the
# CHROOT's /tmp namespace -- boot 1 lesson: native dbus-send cannot see the path
# ("No such file or directory"), so probe INSIDE the tree. Root suffices: the
# socket is 0777 and ListNames shows every registered name regardless of owner.
# Record; a miss is a WARN -- the first sugar-launch confirms registration anyway.
PROBE=$(chroot "$TREE" /usr/bin/dbus-send --address="$DBUS" --print-reply \
  --dest=org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus.ListNames 2>&1)
printf '%s\n' "$PROBE" > "$D/shell-probe-chroot.txt" 2>&1
if printf '%s' "$PROBE" | grep -q "org.laptop.Shell"; then
  echo "== SHELL REGISTERED (chroot ListNames probe)"
else
  echo "== WARN: org.laptop.Shell NOT seen in chroot probe; first sugar-launch will confirm"
fi
# SUGAR_VERSION to inject (m2-sl.sh lesson: Paint telemetry KeyErrors without SUGAR_*).
SV=""
for f in "$TREE"/usr/lib/python3*/site-packages/sugar/__init__.py "$TREE"/usr/lib/python2*/site-packages/sugar/__init__.py; do
  [ -f "$f" ] || continue
  SV=$(sed -n 's/^__version__ *= *//p' "$f" | head -1 | tr -d "\"'")
  [ -n "$SV" ] && break
done
[ -z "$SV" ] && SV=0.122   # documented fallback: the tree is Sugar 0.122 (WP-18)
echo "== SUGAR_VERSION=$SV"
XT="chroot $TREE env DISPLAY=:0 /usr/bin/python3 /root/xo-xtest.py"
$XT key Escape >/dev/null 2>&1; sleep 2
CALCRC=1; PAINTCRC=1
for BUNDLE in org.laptop.Calculate org.laptop.Oficina; do
  TAG=$(printf '%s' "$BUNDLE" | tr '.' '-')
  python /root/i38_waitgone.py "$BUNDLE" 3 >/dev/null 2>&1 || echo "== WARN: $BUNDLE windows present before launch"
  echo "== $BUNDLE sugar-launch $(date -u +%T)"
  python /root/sl_measure.py "$BUNDLE" 150 "$TREE" "$DBUS" "$SV" > "$D/$TAG.txt" 2>&1
  RC=$?; cat "$D/$TAG.txt"
  if [ "$BUNDLE" = org.laptop.Calculate ]; then CALCRC=$RC; else PAINTCRC=$RC; fi
  echo "== stop $BUNDLE $(date -u +%T)"
  sleep 2
  python /root/sl_stop.py "$BUNDLE" 30 >> "$D/$TAG.txt" 2>&1
  echo "stop rc=$?"
  python /root/i38_waitgone.py "$BUNDLE" 15 || echo "== WARN: $BUNDLE window still present after stop"
  $XT key F3 >/dev/null 2>&1; sleep 5
  $XT key Escape >/dev/null 2>&1; sleep 2
done
xwd -root -display :0 -silent -out "$D/final.xwd" 2>/dev/null
echo "== calc rc=$CALCRC paint rc=$PAINTCRC"

# ---- bench (SPEC 12 targets, SUGAR_IDLE=1) — END of cycle, AFTER the timed launches:
# the 2026-12-11 directive sequences capture -> Calculate -> Paint with nothing
# between, so the bench runs last, in home-idle state; same position on every boot. ----
echo "== bench start $(date -u +%T)"
SUGAR_IDLE=1 sh /root/xo-bench.sh > "$D/bench.txt" 2>&1
echo "== bench end $(date -u +%T) rc=$?"

echo "== i38_boot $L DONE $(date -u '+%FT %T') UTC"
touch "$D/DONE"