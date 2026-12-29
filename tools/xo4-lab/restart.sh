#!/bin/sh
# Restart the XO-4 from a distance, with any of our kernels:
#
#   ssh root@XO sh -s < restart.sh
#
# Writes everything to the stick, makes it read-only, then sends the power chip
# command 4b, "off and on again". `reboot` does the same with kernels from N88 on.

cmd=/sys/kernel/debug/olpc-ec/cmd

grep -q olpc,xo-4 /proc/device-tree/compatible &&
grep -q PARTUUID=4f4c5043-03 /proc/cmdline || { echo "not an XO-4 with our system"; exit 1; }

mountpoint -q /sys/kernel/debug || mount -t debugfs none /sys/kernel/debug
[ -e "$cmd" ] || { echo "no $cmd"; exit 1; }

echo "restarting"
sync
echo s > /proc/sysrq-trigger
echo u > /proc/sysrq-trigger
sleep 3
echo 4b:0 > "$cmd"
