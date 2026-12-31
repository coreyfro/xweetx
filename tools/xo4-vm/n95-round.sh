#!/bin/bash
# n95-round.sh -- one N95 VM round: boot the prepared image on the virtual
# XO-4, through the wizard to Home, then Shutdown; verify EC 4c + QEMU
# exiting on its own; extract /root/n95checks.txt and /root/n95-dmesg.txt
# from the rootfs afterwards. Sequence and click geometry are N88 round 1's
# (same image family; menu geometry vision-measured 2026-12-29).
#   n95-round.sh <tag> <img>     tag=n95base|n95test; img=path to the image
set -u
TAG=${1:?usage: n95-round.sh <tag> <img>}
IMG=${2:?usage: n95-round.sh <tag> <img>}
RUN=$HOME/scratch/n95/run
D="env N95_IMG=$IMG python3 $HOME/scratch/n95/n95vm.py"
OUT=$HOME/scratch/n95/$TAG
mkdir -p "$OUT"

$D boot > "$OUT/boot.out" 2>&1 || { cat "$OUT/boot.out"; exit 1; }
QPID=$(awk '/qemu pid/{print $3}' "$OUT/boot.out")
echo "$TAG: qemu pid $QPID at $(date +%H:%M:%S) img=$IMG"

# early boot frames (kernel console is on the display, console=tty0)
sleep 5;  $D screen "$OUT/k1.png"
sleep 4;  $D screen "$OUT/k2.png"
sleep 4;  $D screen "$OUT/k3.png"
sleep 4;  $D screen "$OUT/k4.png"
sleep 8;  $D screen "$OUT/k5.png"
sleep 10; $D screen "$OUT/k6.png"
# wizard brightness gate (wizard ~253 mean grayscale)
for i in $(seq 1 40); do $D screen "$OUT/w1.png" >/dev/null 2>&1; python3 "$HOME/scratch/n95/wbcheck.py" "$OUT/w1.png" 2>/dev/null && break; sleep 5; done
sleep 10

# wizard: colour step -> figure, Next -> grade step -> 4th Grade, Next -> Home
$D click 600 445  >/dev/null; sleep 2
$D click 1138 858 >/dev/null; sleep 4
$D screen "$OUT/w2.png"
$D click 598 440  >/dev/null; sleep 2
$D click 1143 857 >/dev/null; sleep 9

# rendered-Home gate: loading screen ~12.5 KB, rendered Home ~23 KB
SZ=0
for i in $(seq 1 24); do
  $D screen "$OUT/home.png" >/dev/null 2>&1
  SZ=$(stat -c %s "$OUT/home.png" 2>/dev/null || echo 0)
  [ "$SZ" -ge 16000 ] && break
  sleep 5
done
echo "$TAG: home frame $SZ bytes (rendered >= 16000)"

# Let the injected checks script finish before shutting down: it sleeps 45 s
# then runs aplay for 20 s plus the dmesg sections (~95 s from boot). Round 1
# of this run shut down at ~110 s and truncated the checks file at the aplay
# line (n95base, 16:08 PST -- kept as evidence). N88's slower round never hit
# this; the wait makes the harness deterministic instead.
sleep 45

# OwnerIcon -> user menu -> Shutdown (N88-image geometry: Shutdown 695,545).
$D click 600 460 >/dev/null; sleep 3
$D screen "$OUT/menu.png"
$D click 695 545 >/dev/null
sleep 6; $D screen "$OUT/off1.png"
sleep 25; $D screen "$OUT/off2.png"

# QEMU must exit by itself (EC 4c -> qemu_system_shutdown_request)
for i in $(seq 1 60); do kill -0 "$QPID" 2>/dev/null || break; sleep 5; done
if kill -0 "$QPID" 2>/dev/null; then
  echo "$TAG: FAIL qemu still running after 300s"
else
  echo "$TAG: PASS qemu exited on its own"
fi
cp "$RUN/n95.log" "$OUT/chip.log" 2>/dev/null
cp "$RUN/n95.ser" "$OUT/ser.log" 2>/dev/null
echo "$TAG: 4c=$(grep -c 'EC command 4c' "$OUT/chip.log" 2>/dev/null) 4b=$(grep -c 'EC command 4b' "$OUT/chip.log" 2>/dev/null)"
echo "--- error scan (expect none) ---"
grep -in "timeout\|error\|abort\|garbage\|fail" "$OUT/chip.log" 2>/dev/null | head -5

# extract the checks + full dmesg from the rootfs (part 3: sector 3416064)
dd if="$IMG" of="$OUT/rootfs.img" bs=1M skip=1668 count=1536 conv=sparse status=none
/sbin/debugfs -R "cat /root/n95checks.txt" "$OUT/rootfs.img" > "$OUT/checks.txt" 2>/dev/null
/sbin/debugfs -R "cat /root/n95-dmesg.txt" "$OUT/rootfs.img" > "$OUT/dmesg.txt" 2>/dev/null
echo "$TAG: checks $(wc -c < "$OUT/checks.txt") bytes, dmesg $(wc -c < "$OUT/dmesg.txt") bytes"
rm -f "$OUT/rootfs.img"
cat "$OUT/checks.txt"
echo "$TAG done at $(date +%H:%M:%S)"