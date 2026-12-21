#!/bin/sh
# k26-driver-baseline.sh -- A-169 ruling 1 comparison set for the .152 leg:
# the module/driver/log lists to compare between 6.18 and 73d61 (and after the
# revert back to 618). READ-ONLY: no register, sysfs or storage writes.
# Runs ON THE CARD under busybox ash (sh -s over SSH; dropbear has no scp).
echo "=== A-169 r1 baseline capture ==="
echo "date: $(date -u '+%F %T UTC')"
echo "kernel: $(uname -a)"
echo "uptime_s: $(cut -d' ' -f1 /proc/uptime)"

echo; echo "--- lsmod ---"
lsmod

echo; echo "--- ls -d /sys/bus/*/drivers/* ---"
ls -d /sys/bus/*/drivers/* 2>/dev/null

echo; echo "--- platform devices -> driver ---"
for d in /sys/bus/platform/devices/*; do
  printf '%s -> %s\n' "$d" "$(readlink "$d/driver" 2>/dev/null || echo NONE)"
done

echo; echo "--- dmesg | grep -iE 'suspend|resume|PM:|cs5535|gpio|smb|i2c' ---"
dmesg | grep -iE 'suspend|resume|PM:|cs5535|gpio|smb|i2c'

echo; echo "--- dmesg FULL (timeline reference for the leg) ---"
dmesg

echo; echo "--- /proc/ioports ---"
cat /proc/ioports

echo; echo "--- CS5536 GPIO one-shot dump (base from ioports, HEX; 32 bytes) ---"
GPIOBASE=$(awk '/[Gg][Pp][Ii][Oo]|cs5535/ {print $1; exit}' /proc/ioports 2>/dev/null | cut -d- -f1)
if [ -n "$GPIOBASE" ] && [ -e /dev/port ]; then
  BASE=$(( 0x$GPIOBASE ))
  echo "base = 0x$GPIOBASE"
  dd if=/dev/port bs=1 skip=$BASE count=32 2>/dev/null | od -A d -t x4
  echo "(word0=+0x00 low OUTPUT_VAL, word1=+0x04 low OUTPUT_ENABLE, word2=+0x08 OPEN_DRAIN, word3=+0x0c INVERT; words 4-7 = +0x10..0x1c)"
else
  echo "UNAVAILABLE (base='$GPIOBASE', /dev/port present: $([ -e /dev/port ] && echo yes || echo no))"
fi

echo; echo "--- DCON sysfs ---"
for f in /sys/devices/platform/dcon/*; do
  [ -f "$f" ] && echo "$f = $(cat "$f" 2>/dev/null)"
done

echo; echo "--- Xorg log identity lines ---"
for L in /var/log/Xorg.0.0.log /tmp/Xorg.0.0.log; do
  if [ -f "$L" ]; then
    echo "[$L]"
    grep -iE 'X\.Org X Server|LoadModule|geode|fbdev|modesetting|glamor|DPMS|DCON|dcon' "$L" | head -25
  fi
done

echo; echo "--- session log tail ---"
tail -15 /home/olpc/.xweetx-session.log 2>/dev/null || echo "(no session log)"

echo; echo "--- fb0 ---"
for f in xres yres bits_per_pixel stride; do
  [ -f /sys/class/graphics/fb0/$f ] && echo "fb0/$f = $(cat /sys/class/graphics/fb0/$f)"
done

echo; echo "--- mounts ---"
mount

echo; echo "--- process snapshot (display stack) ---"
ps | grep -E 'Xorg|jarabe|dbus|metacity|dropbear|zygote' | grep -v grep

echo; echo "=== BASELINE DONE (read-only) ==="
