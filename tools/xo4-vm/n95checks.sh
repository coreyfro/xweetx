#!/bin/sh
# n95checks.sh -- N95 VM checks, run once at boot (inittab ::once).
# N88's n88checks.sh verbatim, with two additions for N95's "no new line in
# dmesg compared with N88's kernel" gate: the FULL dmesg is dumped to
# /root/n95-dmesg.txt (read back from the disk image after shutdown), and the
# sound section keeps the same tail -20 window so the N88 baseline compares
# like for like. Batch form: nothing reaches the QEMU serial socket; results
# go to /root/n95checks.txt. Nothing here changes the system under test.
exec >/root/n95checks.txt 2>&1
echo "n95checks start $(date)"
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
echo "=== n95checks end $(date) ==="
sync
# N95 addition: the full dmesg, for the line-by-line comparison with the
# N88-kernel baseline round (timestamps stripped when comparing).
dmesg >/root/n95-dmesg.txt 2>&1
sync