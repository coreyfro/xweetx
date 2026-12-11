#!/bin/sh
# i38_doublestack.sh - architect control experiment (mailbox d6e18c0, ~09:50 UTC).
#
# Question: every Calculate 5a measured before 2026-12-11 was 25-30 s; today's
# single-stack runs measure ~13 s. Suspect: the card-OS keeper's second Sugar
# stack (xweetx-session + sugar-session + metacity alongside the chroot modern
# Sugar). Measure, don't guess -- this matters for the v0.1 image.
#
# Method (per the architect, AFTER devmem boot 3's normal measurements and
# bench, SAME boot -- runs before any further reboot):
#   1. start the card-OS keeper again (/etc/init.d/S90xweetx-session start,
#      as the card boots it) and wait until its sugar-session AND metacity are up
#   2. record the live stack state + MemAvailable/swap before
#   3. launch Calculate twice, lean (i38_measure, same icon 605,270, stop-button
#      + waitgone + F3 between), record 5a/5b
#   4. record MemAvailable/swap after
#   5. stop the keeper again before any reboot; verify single stack restored
#
# All artifacts to /mnt/xosugar-drive/i38/devmem3-doublestack/. ~5-8 min.
set -u
DM=/mnt/xosugar-drive
D=$DM/i38/devmem3-doublestack
grep -q " $DM " /proc/mounts || { echo "FATAL: drive not mounted" >&2; exit 1; }
if [ -f "$D/DONE" ]; then rm -f "$D/DONE"; fi   # stale-marker guard
mkdir -p "$D"
exec >>"$D/log" 2>&1

stackscan() {
  for p in /proc/[0-9]*; do
    c=$(tr '\0' ' ' < "$p/cmdline" 2>/dev/null)
    case "$c" in
      *sugar-session*|*metacity*|*jarabe*|*xweetx*)
        echo "  pid=${p#/proc/} uid=$(awk '/^Uid:/{print $2}' "$p/status" 2>/dev/null) cmd=$c" ;;
    esac
  done
}
memsnap() {
  grep -E "^MemTotal|^MemFree|^MemAvailable|^SwapTotal|^SwapFree" /proc/meminfo
  grep -iE "pswpin|pswpout" /proc/vmstat
}

echo "== double-stack control start $(date -u '+%FT %T') UTC"
echo "== kernel: $(uname -r)"
echo "== stack BEFORE keeper start:"; stackscan | tee "$D/stack-before.txt"
memsnap > "$D/meminfo-before.txt"; cat "$D/meminfo-before.txt"

echo "== starting card-OS keeper (S90xweetx-session start)"
/etc/init.d/S90xweetx-session start
i=0
while [ $i -lt 45 ]; do
  SS=0; MT=0
  for p in /proc/[0-9]*; do
    c=$(tr '\0' ' ' < "$p/cmdline" 2>/dev/null)
    case "$c" in *sugar-session*) SS=1 ;; *metacity*) MT=1 ;; esac
  done
  [ "$SS" = 1 ] && [ "$MT" = 1 ] && break
  i=$((i+1)); sleep 2
done
echo "== keeper stack up: sugar-session=$SS metacity=$MT after $((i*2))s"
if [ "$SS" != 1 ] || [ "$MT" != 1 ]; then
  echo "WARN: card-OS stack did not come up fully; control may be invalid"
fi
echo "== stack WITH both stacks:"; stackscan | tee "$D/stack-both.txt"

XT="chroot /mnt/xosugar-modern env DISPLAY=:0 /usr/bin/python3 /root/xo-xtest.py"
$XT key Escape >/dev/null 2>&1; sleep 2
echo "== Calculate run 1 (double stack) $(date -u +%T)"
python /root/i38_measure.py org.laptop.Calculate 605 270 "$D/calc1-t10.xwd" 150 1.0 > "$D/calc1.txt" 2>&1
RC1=$?; cat "$D/calc1.txt"; echo "calc1 rc=$RC1"
echo "== stop Calculate (1120,30)"
sleep 2; $XT move 1120 30 >/dev/null 2>&1; sleep 0.5; $XT click 1 >/dev/null 2>&1; sleep 3
python /root/i38_waitgone.py org.laptop.Calculate 15 || echo "== WARN: Calculate still present after stop"
$XT key F3 >/dev/null 2>&1; sleep 5; $XT key Escape >/dev/null 2>&1; sleep 2
echo "== Calculate run 2 (double stack) $(date -u +%T)"
python /root/i38_measure.py org.laptop.Calculate 605 270 "$D/calc2-t10.xwd" 150 1.0 > "$D/calc2.txt" 2>&1
RC2=$?; cat "$D/calc2.txt"; echo "calc2 rc=$RC2"
echo "== stop Calculate (1120,30)"
sleep 2; $XT move 1120 30 >/dev/null 2>&1; sleep 0.5; $XT click 1 >/dev/null 2>&1; sleep 3
python /root/i38_waitgone.py org.laptop.Calculate 15 || echo "== WARN: Calculate still present after stop"
$XT key F3 >/dev/null 2>&1; sleep 5

echo "== mem AFTER double-stack measurements:"
memsnap > "$D/meminfo-after.txt"; cat "$D/meminfo-after.txt"

echo "== stopping keeper again (before any reboot)"
/etc/init.d/S90xweetx-session stop; sleep 3
echo "== stack AFTER keeper stop:"; stackscan | tee "$D/stack-after.txt"
xwd -root -display :0 -silent -out "$D/final.xwd" 2>/dev/null
echo "== calc1 rc=$RC1 calc2 rc=$RC2"
echo "== double-stack control DONE $(date -u '+%FT %T') UTC"
touch "$D/DONE"