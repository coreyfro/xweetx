#!/bin/bash
# n87-round.sh N -- one boot/shutdown round of the N87 both-XO image on the
# virtual XO-4. Improvements over d86-round.sh per the N86 report:
#   - rendered-Home gate (frame size >= 30000 B) instead of a fixed sleep
#   - corrected Shutdown coordinate (770,628), not (681,545)
#   - boots with d84nosnap.py (snapshot=off) so the home partition persists
#     for the XO-1 re-run with this machine's home folder (N87 acceptance)
# Evidence per round: early-boot frames, wizard -> Home -> OwnerIcon -> menu
# -> Shutdown, EC 4c in the chip log, QEMU exiting by itself, home partition
# extracted to n87-home-run2.ext4.
N=$1
RUN=$HOME/xo4vm/run
D="python3 $HOME/xo4vm/run/d84nosnap.py"
IMG=$HOME/Build/Personal/buildroot/output/sdimage-v02both-8dc5130/olpc-modern-sd.img

cp "$IMG" $RUN/d84.img || exit 1
truncate -s 4294967296 $RUN/d84.img || exit 1

$D boot > $RUN/n87-r$N-boot.out 2>&1 || { cat $RUN/n87-r$N-boot.out; exit 1; }
QPID=$(awk '/qemu pid/{print $3}' $RUN/n87-r$N-boot.out)
echo "round $N: qemu pid $QPID at $(date +%H:%M:%S)"

# early boot: kernel console is on the display (console=tty0, loglevel=6)
sleep 5;  $D screen $RUN/n87-r$N-k1.png
sleep 4;  $D screen $RUN/n87-r$N-k2.png
sleep 4;  $D screen $RUN/n87-r$N-k3.png
sleep 4;  $D screen $RUN/n87-r$N-k4.png
sleep 8;  $D screen $RUN/n87-r$N-k5.png
sleep 10; $D screen $RUN/n87-r$N-k6.png
# wait until the wizard is up: brightness gate (wizard ~253 mean grayscale)
for i in $(seq 1 40); do $D screen $RUN/n87-r$N-w1.png >/dev/null 2>&1; python3 /tmp/wbcheck.py "$RUN/n87-r$N-w1.png" 2>/dev/null && break; sleep 5; done
sleep 10

# wizard: colour step -> figure, Next -> grade step -> 4th Grade, Next -> Home
$D click 600 445  >/dev/null; sleep 2
$D click 1138 858 >/dev/null; sleep 4
$D screen $RUN/n87-r$N-w2.png
$D click 598 440  >/dev/null; sleep 2
$D click 1143 857 >/dev/null; sleep 9

# rendered-Home gate: the loading screen is ~12.5 KB; the rendered Home of
# this image measured 22,998 B (N86's measured 33,667 B). Threshold 16000 B
# sits between them with margin on both sides. Bounded wait, never hangs.
SZ=0
for i in $(seq 1 24); do
  $D screen $RUN/n87-r$N-home.png >/dev/null 2>&1
  SZ=$(stat -c %s $RUN/n87-r$N-home.png 2>/dev/null || echo 0)
  [ "$SZ" -ge 16000 ] && break
  sleep 5
done
echo "round $N: home frame $SZ bytes (rendered >= 16000)"
if [ "$SZ" -lt 16000 ]; then
  echo "round $N: GATE-FAIL home never rendered; killing qemu pid $QPID"
  kill $QPID 2>/dev/null
  exit 1
fi

# OwnerIcon (the central figure) -> user menu -> Shutdown (770,628)
$D click 600 460 >/dev/null; sleep 3
$D screen $RUN/n87-r$N-menu.png
$D click 770 628 >/dev/null
sleep 6; $D screen $RUN/n87-r$N-off1.png
sleep 25; $D screen $RUN/n87-r$N-off2.png

# QEMU must exit by itself (EC 4c -> qemu_system_shutdown_request)
for i in $(seq 1 60); do kill -0 $QPID 2>/dev/null || break; sleep 5; done
if kill -0 $QPID 2>/dev/null; then
  echo "round $N: FAIL qemu still running after 300s"
else
  echo "round $N: PASS qemu exited on its own"
fi
cp $RUN/d84.log $RUN/n87-r$N-chip.log 2>/dev/null
cp $RUN/d84.ser $RUN/n87-r$N-ser.log 2>/dev/null
echo "round $N: 4c=$(grep -c 'EC command 4c' $RUN/n87-r$N-chip.log 2>/dev/null) lines=$(wc -l < $RUN/n87-r$N-chip.log 2>/dev/null)"
echo "--- error scan (expect none) ---"
grep -in "timeout\|error\|abort\|garbage\|fail" $RUN/n87-r$N-chip.log 2>/dev/null | head -5

# home partition (part 4: sector 6561792, 524288 sectors) for the XO-1 re-run
dd if=$RUN/d84.img of=$RUN/n87-home-run2.ext4 bs=512 skip=6561792 count=524288 conv=sparse status=none
ls -l $RUN/n87-home-run2.ext4
echo "round $N done at $(date +%H:%M:%S)"
