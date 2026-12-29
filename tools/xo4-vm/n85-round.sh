#!/bin/bash
# n85-round.sh N [SDIMG] -- one boot/shutdown round of the N85 SMP image on
# the virtual XO-4. d84.py's shape (d84.py + "-smp 2" via n85.py): SD slot,
# snapshot=on, usb-tablet, three-report spaced clicks. Per round:
#   boot -> early frames (SMP printk on console=tty0) -> brightness gate ->
#   wizard -> rendered Home -> hamburger (1120,30) -> List -> Calculate row
#   (250,90) -> Stop (1120,25) -> OwnerIcon (600,460) -> menu -> Shutdown
#   (770,628).
# PASS per round: exactly one "EC command 4c" in the chip log AND qemu exits
# by itself. SMP evidence per round: "xo4: second core released" in the chip
# log (the kernel writing 0x282950 bit 0x02000000 to release cpu1) plus the
# early boot frames, which should show "smp: Brought up 1 node, 2 CPUs".
# The chip and serial logs are truncated before each boot, so each round's
# copy holds only that round.
N=$1
RUN=$HOME/xo4vm/run
D="python3 $RUN/n85.py"
IMG=${2:-$HOME/Build/Apps/buildroot/output/sdimage-xo4v02smp-b8bb2f2/beetx-v02-xo4.img}
exec > >(tee $RUN/n85-round-$N.log) 2>&1

cp "$IMG" $RUN/n85.img || exit 1
truncate -s 4294967296 $RUN/n85.img || exit 1
: > $RUN/n85.log
: > $RUN/n85.ser

$D boot > $RUN/n85-r$N-boot.out 2>&1 || { cat $RUN/n85-r$N-boot.out; exit 1; }
QPID=$(awk '/qemu pid/{print $3}' $RUN/n85-r$N-boot.out)
echo "round $N: qemu pid $QPID at $(date +%H:%M:%S)"

# early boot: the kernel console is on the display (console=tty0, loglevel=6);
# the SMP lines land somewhere in the first ~30 s -- frame every few seconds.
sleep 5;  $D screen $RUN/n85-r$N-k1.png
sleep 4;  $D screen $RUN/n85-r$N-k2.png
sleep 4;  $D screen $RUN/n85-r$N-k3.png
sleep 4;  $D screen $RUN/n85-r$N-k4.png
sleep 4;  $D screen $RUN/n85-r$N-k5.png
sleep 4;  $D screen $RUN/n85-r$N-k6.png
sleep 5;  $D screen $RUN/n85-r$N-k7.png
sleep 5;  $D screen $RUN/n85-r$N-k8.png
# wait until the wizard is up: brightness gate (wizard ~253 mean grayscale)
for i in $(seq 1 40); do $D screen $RUN/n85-r$N-w1.png >/dev/null 2>&1; python3 $RUN/wbcheck.py "$RUN/n85-r$N-w1.png" 2>/dev/null && break; sleep 5; done
sleep 10

# wizard: colour step -> figure, Next -> grade step -> 4th Grade, Next -> Home
$D click 600 445  >/dev/null; sleep 2
$D click 1138 858 >/dev/null; sleep 4
$D screen $RUN/n85-r$N-w2.png
$D click 598 440  >/dev/null; sleep 2
$D click 1143 857 >/dev/null; sleep 9

# rendered-Home gate: the loading screen is ~12.5 KB; this image's rendered
# Home measured 33,667 B (N86). Threshold 16000 B sits between, margin on both
# sides. Bounded wait, never hangs.
SZ=0
for i in $(seq 1 24); do
  $D screen $RUN/n85-r$N-home.png >/dev/null 2>&1
  SZ=$(stat -c %s $RUN/n85-r$N-home.png 2>/dev/null || echo 0)
  [ "$SZ" -ge 16000 ] && break
  sleep 5
done
echo "round $N: home frame $SZ bytes (rendered >= 16000)"
if [ "$SZ" -lt 16000 ]; then
  echo "round $N: GATE-FAIL home never rendered; killing qemu pid $QPID"
  kill $QPID 2>/dev/null
  exit 1
fi

# List view (hamburger, top right) -> Calculate row -> Stop -> Home again
$D click 1120 30 >/dev/null; sleep 3
$D screen $RUN/n85-r$N-list.png
$D click 250 90 >/dev/null; sleep 6
$D screen $RUN/n85-r$N-calc.png
$D click 1120 25 >/dev/null; sleep 4
$D screen $RUN/n85-r$N-back.png

# OwnerIcon (the central figure) -> user menu -> Shutdown (770,628)
$D click 600 460 >/dev/null; sleep 3
$D screen $RUN/n85-r$N-menu.png
$D click 770 628 >/dev/null
sleep 6; $D screen $RUN/n85-r$N-off1.png
sleep 25; $D screen $RUN/n85-r$N-off2.png

# QEMU must exit by itself (EC 4c -> qemu_system_shutdown_request)
for i in $(seq 1 60); do kill -0 $QPID 2>/dev/null || break; sleep 5; done
if kill -0 $QPID 2>/dev/null; then
  echo "round $N: FAIL qemu still running after 300s"
else
  echo "round $N: PASS qemu exited on its own"
fi
cp $RUN/n85.log $RUN/n85-r$N-chip.log 2>/dev/null
cp $RUN/n85.ser $RUN/n85-r$N-ser.log 2>/dev/null
echo "round $N: 4c=$(grep -c 'EC command 4c' $RUN/n85-r$N-chip.log 2>/dev/null) core2=$(grep -c 'second core released' $RUN/n85-r$N-chip.log 2>/dev/null) lines=$(wc -l < $RUN/n85-r$N-chip.log 2>/dev/null)"
echo "--- error scan (expect none) ---"
grep -in "timeout\|error\|abort\|garbage\|fail" $RUN/n85-r$N-chip.log 2>/dev/null | head -5
echo "round $N done at $(date +%H:%M:%S)"