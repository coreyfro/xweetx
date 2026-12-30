#!/bin/sh
# A safety net for the XO-4: a small second kernel waits in memory. When the
# running one crashes, or one processor stops answering, the second one starts,
# saves the last words of the crashed one and restarts the machine.
#
#   rescue.sh arm ZIMAGE DTB     on the XO-4, as root, after every start
#   rescue.sh test               crash on purpose; back in about two minutes
#
# The log is then in /home/crash/. It can't help when the whole chip stands
# still: then somebody has to press the power button.
#
# Needs a kernel with CONFIG_CRASH_DUMP, crashkernel=128M@512M on its command
# line, and /usr/sbin/kexec and /usr/sbin/vmcore-dmesg.

me=/usr/sbin/rescue.sh			# the second kernel starts this as its init

save_and_restart()
{
	export PATH=/usr/sbin:/usr/bin:/sbin:/bin
	mount -t proc proc /proc
	mount -t sysfs sysfs /sys
	mount -t devtmpfs devtmpfs /dev 2>/dev/null
	home=$(sed -n 's/.*rescue_home=\([^ ]*\).*/\1/p' /proc/cmdline)
	if mount -t ext4 "$home" /home; then
		mkdir -p /home/crash
		n=1
		while [ -e "/home/crash/$n.txt" ]; do n=$((n + 1)); done
		vmcore-dmesg /proc/vmcore > "/home/crash/$n.txt"
		echo "rescue: saved /home/crash/$n.txt"
		umount /home
	fi
	sync
	echo "rescue: restarting"
	sleep 2
	reboot -f			# this kernel is healthy: goes through the power chip
	sleep 1000
}

[ $$ = 1 ] && save_and_restart

grep -q olpc,xo-4 /proc/device-tree/compatible &&
grep -q PARTUUID=4f4c5043-03 /proc/cmdline || { echo "not an XO-4 with our system"; exit 1; }

case "$1" in
arm)
	[ -f "$2" ] && [ -f "$3" ] || { echo "usage: arm ZIMAGE DTB"; exit 1; }
	[ -x "$me" ] && command -v vmcore-dmesg > /dev/null || { echo "$me or vmcore-dmesg is missing"; exit 1; }
	home=$(awk '$2 == "/home" { print $1; exit }' /proc/mounts)
	[ -b "$home" ] || { echo "/home is not a partition"; exit 1; }
	kexec -p "$2" --dtb="$3" --append="console=ttyUSB0,115200 console=tty0 root=PARTUUID=4f4c5043-03 rootwait ro nr_cpus=1 reset_devices loglevel=6 clk_ignore_unused pd_ignore_unused init=$me rescue_home=$home" || exit 1
	for s in panic_on_oops panic_on_rcu_stall softlockup_panic hardlockup_panic; do
		[ -e "/proc/sys/kernel/$s" ] && echo 1 > "/proc/sys/kernel/$s"
	done
	[ "$(cat /sys/kernel/kexec_crash_loaded)" = 1 ] && echo "armed"
	;;
test)
	[ "$(cat /sys/kernel/kexec_crash_loaded 2>/dev/null)" = 1 ] || { echo "arm it first"; exit 1; }
	sync
	echo c > /proc/sysrq-trigger
	;;
*)
	echo "usage: $0 arm ZIMAGE DTB | test"
	exit 1
	;;
esac
