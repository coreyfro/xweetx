#!/bin/sh
# Try a kernel on the XO-4 once, without changing the stick. On the XO-4, as root:
#
#   try-kernel.sh load ZIMAGE DTB      put it in memory and check it
#   try-kernel.sh start                jump into it
#
# The running system starts the new kernel straight from memory. If the new one
# freezes, somebody has to hold the power button until the light goes out and
# then press it once: the old kernel starts from the stick. So do this only
# while somebody is with the machine.
#
# Needs a running kernel with CONFIG_KEXEC and nr_cpus=1, and /usr/sbin/kexec.

grep -q olpc,xo-4 /proc/device-tree/compatible &&
grep -q PARTUUID=4f4c5043-03 /proc/cmdline || { echo "not an XO-4 with our system"; exit 1; }

case "$1" in
load)
	[ -f "$2" ] && [ -f "$3" ] || { echo "usage: load ZIMAGE DTB"; exit 1; }
	kexec -l "$2" --dtb="$3" && [ "$(cat /sys/kernel/kexec_loaded)" = 1 ] && echo "loaded"
	;;
start)
	[ "$(cat /sys/kernel/kexec_loaded 2>/dev/null)" = 1 ] || { echo "load a kernel first"; exit 1; }
	sync
	echo s > /proc/sysrq-trigger
	echo u > /proc/sysrq-trigger
	sleep 3
	kexec -e
	;;
*)
	echo "usage: $0 load ZIMAGE DTB | start"
	exit 1
	;;
esac
