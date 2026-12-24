#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# qemu-sugar-xo1.sh ROOTFS [SECONDS] [OUT.png]
#
# Does Sugar start? Boots a COPY of the XO-1 root filesystem (built with BR2_PACKAGE_SUGAR=y) in QEMU on
# an XO-1-like CPU with 256 MB, starts Sugar as user olpc, and lets it draw on an Xvfb on THIS machine
# (1200x900, 16 bpp, like the XO-1 panel) over QEMU's user network (the guest sees the host as
# 10.0.2.2). After SECONDS (default 240) it saves a screenshot and the guest's Sugar logs.
# The guest's own Xorg (S40xorg, set up for the Geode) is not what's tested here.
#
# Kernel: the test-only kernel scripts/qemu-test-xo1.sh builds (QEMU_KDIR, default output/qemu-xo1-kernel);
# run that first. The ROOTFS file itself is never modified: a sparse copy gets one extra init
# script (written with debugfs, no mounting), and the copy is deleted afterwards.
# Needs: qemu-system-i386, Xvfb, xwd, debugfs, and ImageMagick `convert` or Python PIL for the PNG.
# Debugging: QEMU_SUGAR_EXTRA=FILE.py runs that Python 2 snippet in the guest as olpc (DISPLAY set) before
# Sugar starts; its output lands in the console log under "SUGARTEST: extra".
# Exit 0 = the Sugar shell process was alive at the end and logged no Python traceback.
set -eu
ROOTFS=${1:?usage: qemu-sugar-xo1.sh ROOTFS [SECONDS] [OUT.png]}
SECS=${2:-240}
EXT=$(cd "$(dirname "$0")/.." && pwd)
O=${QEMU_KDIR:-$EXT/output/qemu-xo1-kernel}
KERNEL=$O/arch/x86/boot/bzImage
OUT=${3:-$EXT/workshop/reports/sugar-qemu-xo1.png}
[ -f "$KERNEL" ] || { echo "no $KERNEL: run scripts/qemu-test-xo1.sh KSRC ROOTFS first" >&2; exit 1; }
N=${XVFB_DISPLAY:-17}

W=$(mktemp -d)
XPID=""
cleanup() { [ -n "$XPID" ] && kill "$XPID" 2>/dev/null; rm -rf "$W"; }
trap cleanup EXIT INT TERM

cp --sparse=always "$ROOTFS" "$W/root.img"
WAIT=$((SECS - 60))
cat > "$W/S99sugartest" <<EOF
#!/bin/sh
# TEST ONLY (scripts/qemu-sugar-xo1.sh): start Sugar against the host's Xvfb, report, power off.
[ "\$1" = start ] || exit 0
(
  echo "SUGARTEST: begin \$(date)"
  id olpc >/dev/null 2>&1 || adduser -D -h /home/olpc olpc
  id olpc
  # NetworkManager brings the virtual NIC up in the background: wait for a default route (the X server is
  # on the host, 10.0.2.2), at most 90 s.
  i=0; while ! awk '\$2 == "00000000" { f = 1 } END { exit !f }' /proc/net/route && [ \$i -lt 90 ]; do sleep 1; i=\$((i+1)); done
  echo "SUGARTEST: network after \${i}s"
  if [ -f /root/sugartest-extra.py ]; then
    echo "SUGARTEST: extra"
    cp /root/sugartest-extra.py /tmp/extra.py; chmod 644 /tmp/extra.py
    su olpc -c 'cd; export DISPLAY=10.0.2.2:$N; python /tmp/extra.py' 2>&1 | tail -40
  fi
  su olpc -c 'cd; export DISPLAY=10.0.2.2:$N; dbus-launch --exit-with-session sugar; echo "launcher exit=\$?"' > /tmp/sugar.out 2>&1 &
  sleep $WAIT
  echo "SUGARTEST: processes"
  ps | grep -E "sugar|metacity|datastore|python|dbus" | grep -v grep
  echo "SUGARTEST: free"; free
  echo "SUGARTEST: gconf"; ls /etc/gconf/schemas /etc/gconf/gconf.xml.defaults 2>&1 | head -5
  echo "SUGARTEST: datastore"
  su olpc -c 'python -c "import carquinyol.datastore; print \"datastore imports OK\""' 2>&1 | tail -15
  echo "SUGARTEST: launcher output"; cat /tmp/sugar.out
  for f in /home/olpc/.sugar/default/logs/*.log; do [ -f "\$f" ] && { echo "SUGARTEST: \$f"; cat "\$f"; }; done
  echo "SUGARTEST: end"
) > /dev/console 2>&1 &
EOF
debugfs -w -R "write $W/S99sugartest /etc/init.d/S99sugartest" "$W/root.img" >/dev/null 2>&1
debugfs -w -R "sif /etc/init.d/S99sugartest mode 0100755" "$W/root.img" >/dev/null 2>&1
[ -n "${QEMU_SUGAR_EXTRA:-}" ] && debugfs -w -R "write $QEMU_SUGAR_EXTRA /root/sugartest-extra.py" "$W/root.img" >/dev/null 2>&1
debugfs -R "stat /etc/init.d/S99sugartest" "$W/root.img" 2>/dev/null | grep -q "Mode:  *0755" ||
  { echo "could not add the test init script to the copy" >&2; exit 1; }

Xvfb ":$N" -screen 0 1200x900x16 -listen tcp -ac >/dev/null 2>&1 &
XPID=$!
sleep 2
kill -0 "$XPID" 2>/dev/null || { echo "Xvfb :$N did not start (display in use? set XVFB_DISPLAY)" >&2; XPID=""; exit 1; }

LOG=$W/console.log
# Screenshot while the guest still runs (once QEMU is gone, Sugar's windows vanish from the Xvfb).
( sleep $((SECS - 20)); xwd -root -display ":$N" -silent > "$W/shot.xwd" ) &
SHOT=$!
timeout "$SECS" qemu-system-i386 -M pc -cpu pentium2 -m 256 -smp 1 \
    -kernel "$KERNEL" \
    -append "console=ttyS0,115200 root=/dev/vda rw rootwait loglevel=4" \
    -drive file="$W/root.img",format=raw,if=virtio \
    -netdev user,id=n0 -device virtio-net-pci,netdev=n0 \
    -display none -serial file:"$LOG" -monitor none < /dev/null || true

mkdir -p "$(dirname "$OUT")"
wait "$SHOT" 2>/dev/null || true
if command -v convert >/dev/null 2>&1; then convert "$W/shot.xwd" "$OUT"
else python3 -I -c 'import sys; from PIL import Image; Image.open(sys.argv[1]).save(sys.argv[2])' "$W/shot.xwd" "$OUT"; fi
cp "$LOG" "${OUT%.png}.console.log"

echo "screenshot: $OUT"
echo "console:    ${OUT%.png}.console.log"
sed -n '/SUGARTEST: processes/,/SUGARTEST: launcher/p' "$LOG" | sed 's/^/  /'
alive=$(sed -n '/SUGARTEST: processes/,/SUGARTEST: free/p' "$LOG" | grep -c "sugar-session\|jarabe" || true)
tb=$(grep -c "^Traceback" "$LOG" || true)
echo "shell alive: $alive   python tracebacks: $tb"
[ "$alive" -gt 0 ] && [ "$tb" = 0 ] && { echo PASS; exit 0; }
echo FAIL; exit 1
