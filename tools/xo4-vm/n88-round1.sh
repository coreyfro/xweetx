#!/bin/bash
# n88-round1.sh -- N88 VM round 1: boot the injected N88 image on the virtual
# XO-4, through the wizard to Home, then Shutdown; verify EC 4c + QEMU exiting
# on its own; extract /root/n88checks.txt from the rootfs afterwards.
# d84.img is already the N88 both-image (sha256 a4bf4b5f...) with n88checks.sh
# injected into the rootfs -- no copy here. Sequence mirrors n87-round.sh.
set -u
RUN=$HOME/xo4vm/run
D="python3 $HOME/xo4vm/run/d84nosnap.py"
TAG=n88r1

$D boot > $RUN/$TAG-boot.out 2>&1 || { cat $RUN/$TAG-boot.out; exit 1; }
QPID=$(awk '/qemu pid/{print $3}' $RUN/$TAG-boot.out)
echo "round1: qemu pid $QPID at $(date +%H:%M:%S)"

# early boot frames (kernel console is on the display, console=tty0)
sleep 5;  $D screen $RUN/$TAG-k1.png
sleep 4;  $D screen $RUN/$TAG-k2.png
sleep 4;  $D screen $RUN/$TAG-k3.png
sleep 4;  $D screen $RUN/$TAG-k4.png
sleep 8;  $D screen $RUN/$TAG-k5.png
sleep 10; $D screen $RUN/$TAG-k6.png
# wizard brightness gate (wizard ~253 mean grayscale)
for i in $(seq 1 40); do $D screen $RUN/$TAG-w1.png >/dev/null 2>&1; python3 /tmp/wbcheck.py $RUN/$TAG-w1.png 2>/dev/null && break; sleep 5; done
sleep 10

# wizard: colour step -> figure, Next -> grade step -> 4th Grade, Next -> Home
$D click 600 445  >/dev/null; sleep 2
$D click 1138 858 >/dev/null; sleep 4
$D screen $RUN/$TAG-w2.png
$D click 598 440  >/dev/null; sleep 2
$D click 1143 857 >/dev/null; sleep 9

# rendered-Home gate: loading screen ~12.5 KB, rendered Home ~23 KB
SZ=0
for i in $(seq 1 24); do
  $D screen $RUN/$TAG-home.png >/dev/null 2>&1
  SZ=$(stat -c %s $RUN/$TAG-home.png 2>/dev/null || echo 0)
  [ "$SZ" -ge 16000 ] && break
  sleep 5
done
echo "round1: home frame $SZ bytes (rendered >= 16000)"

# OwnerIcon (the central figure) -> user menu -> Shutdown.
# N88-image menu geometry (vision-measured 2026-12-29): rows are
# Shutdown (695,545), Restart (695,578), Logout (695,611), My Settings
# (695,645), Register (695,678). The old (770,628) lands on Logout --
# do not use it. Verified: (695,545) -> EC 4c + QEMU self-exit.
$D click 600 460 >/dev/null; sleep 3
$D screen $RUN/$TAG-menu.png
$D click 695 545 >/dev/null
sleep 6; $D screen $RUN/$TAG-off1.png
sleep 25; $D screen $RUN/$TAG-off2.png

# QEMU must exit by itself (EC 4c -> qemu_system_shutdown_request)
for i in $(seq 1 60); do kill -0 $QPID 2>/dev/null || break; sleep 5; done
if kill -0 $QPID 2>/dev/null; then
  echo "round1: FAIL qemu still running after 300s"
else
  echo "round1: PASS qemu exited on its own"
fi
cp $RUN/d84.log $RUN/$TAG-chip.log 2>/dev/null
cp $RUN/d84.ser $RUN/$TAG-ser.log 2>/dev/null
echo "round1: 4c=$(grep -c 'EC command 4c' $RUN/$TAG-chip.log 2>/dev/null) 4b=$(grep -c 'EC command 4b' $RUN/$TAG-chip.log 2>/dev/null)"
echo "--- error scan (expect none) ---"
grep -in "timeout\|error\|abort\|garbage\|fail" $RUN/$TAG-chip.log 2>/dev/null | head -5

# extract the checks file from the rootfs (part 3: sector 3416064 = 1668 MiB)
dd if=$RUN/d84.img of=$RUN/n88-rootfs-r1.img bs=1M skip=1668 count=1536 conv=sparse status=none
/sbin/debugfs -R "cat /root/n88checks.txt" $RUN/n88-rootfs-r1.img > $RUN/n88-checks-run1.txt 2>/dev/null
echo "round1: checks file $(wc -c < $RUN/n88-checks-run1.txt) bytes"
cat $RUN/n88-checks-run1.txt
echo "round1 done at $(date +%H:%M:%S)"