#!/bin/sh
# n88checks.sh -- N88 VM acceptance checks, run once at boot (inittab ::once).
# Batch form: the virtual XO-4's kernel console is ttyUSB0/tty0 (board DTS),
# so nothing reaches the QEMU serial socket; results go to /root/n88checks.txt
# and are read back from the disk image after shutdown. Nothing here changes
# the system under test. (A-391 section 3; N88 card step 3.)
exec >/root/n88checks.txt 2>&1
echo "n88checks start $(date)"
echo "=== uname ==="; uname -a
echo "=== cmdline ==="; cat /proc/cmdline
sleep 45
echo "=== asound cards ==="; cat /proc/asound/cards 2>&1
echo "=== sound devices ==="; ls /sys/class/sound/ 2>&1
echo "=== devices_deferred ==="
mount -t debugfs none /sys/kernel/debug 2>/dev/null
cat /sys/kernel/debug/devices_deferred 2>&1
echo "=== aplay attempt (may fail; an oops is the failure) ==="
aplay /usr/share/sugar/activities/Chat.activity/sounds/alert.wav >/tmp/aplay.out 2>&1 &
APID=$!
sleep 20
kill $APID 2>/dev/null
wait $APID 2>/dev/null
echo "aplay rc=$?"
cat /tmp/aplay.out 2>&1
echo "=== dmesg: sound ==="; dmesg | grep -iE 'rt5631|mmp3.*sound|snd|audio' | tail -20
echo "=== dmesg: oops scan (expect empty) ==="
dmesg | grep -iE 'oops|kernel bug|rIP:|call trace|unable to handle|internal error' | head -10
echo "oops-scan-done"
echo "=== n88checks end $(date) ==="
sync