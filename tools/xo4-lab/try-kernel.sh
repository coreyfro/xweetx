#!/bin/sh
# Try a kernel on the XO-4 once, without changing the stick. On the XO-4, as root:
#
#   try-kernel.sh load ZIMAGE DTB      put it in memory and check it
#   try-kernel.sh start                arm the watchdog and jump into it
#
# The running system starts the new kernel straight from memory. The watchdog
# goes on counting through that: if the new kernel freezes, the machine restarts
# after four minutes, with the old kernel from the stick. If the new one works,
# start `deadman.py hold` in it within those four minutes.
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
	for p in $(pgrep -f "deadman.py hold"); do kill "$p"; done
	sleep 2
	sync
	echo s > /proc/sysrq-trigger
	echo u > /proc/sysrq-trigger
	sleep 3
	deadman.py once 240 || exit 1
	kexec -e
	;;
*)
	echo "usage: $0 load ZIMAGE DTB | start"
	exit 1
	;;
esac
