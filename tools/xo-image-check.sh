#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# xo-image-check.sh [XO_SUGAR_CHROOT_SHA256] -- does a freshly flashed XO-1 image tick every box? Read-only.
# Run it ON the XO, after tools/xo-smoke.sh (health: services, drivers, network, time). From the agent machine:
#     ssh root@192.168.3.152 "sh -s -- $(sha256sum board/common/rootfs-overlay/usr/sbin/xo-sugar-chroot | cut -c1-64)" < tools/xo-image-check.sh
# One line per check: PASS|FAIL|INFO name detail. Exit status = number of FAILs. BusyBox-compatible (no stat).
want_chroot=${1:-}
pass=0 fail=0
ok()   { echo "PASS $1 ${2:-}"; pass=$((pass+1)); }
bad()  { echo "FAIL $1 ${2:-}"; fail=$((fail+1)); }
info() { echo "INFO $1 ${2:-}"; }
chk()  { n=$1; d=$2; shift 2; if "$@" >/dev/null 2>&1; then ok "$n" "$d"; else bad "$n" "$d"; fi; }
mode() { ls -l "$1" 2>/dev/null | cut -c1-10; }

# Identity (rule 8's machine checks; the address is not checked so a spare XO-1 can run this too)
case "$(uname -m)" in i?86) ;; *) [ "${XO_CHECK_ANY:-0}" = 1 ] || { echo "FAIL identity not an XO-1 ($(uname -m))"; exit 99; } ;; esac
[ -x /usr/sbin/xo-kernel ] && ok identity "i586 + xo-kernel" || bad identity "no /usr/sbin/xo-kernel"

# Kernel and boot
r=$(uname -r)
# N31 (A-127/A-129): the v0.1 card ships two kernels -- the 6.18 LTS (default) and the 7.x
# stable (O-key / `xo-kernel use`); both are first-class, so both pass this check.
case "$r" in 6.18.68*|7.3.9-olpcmodern-k*) ok kernel "$r" ;; *) bad kernel "$r (want 6.18.68 or 7.3.9-olpcmodern-k*)" ;; esac
chk modules "/lib/modules/$r" test -d "/lib/modules/$r"
chk root_partuuid "root=PARTUUID=4f4c5043-02" grep -q 'root=PARTUUID=4f4c5043-02' /proc/cmdline
chk os_release 'NAME="BEETX"' grep -q '^NAME="BEETX"' /usr/lib/os-release
chk boot_mounted "/boot vfat (XOBOOT)" sh -c "grep -q ' /boot vfat ' /proc/mounts"
chk home_mounted "/home ext4 (xo-home)" sh -c "grep -q ' /home ext4 ' /proc/mounts"
chk boot_kernel "/boot/boot/bzimage.xo1" test -s /boot/boot/bzimage.xo1
chk boot_script "/boot/boot/olpc.fth" test -s /boot/boot/olpc.fth

# Users (users.table) and the modes the system bus needs (Instructions 11-12)
chk user_olpc "olpc uid 1000" grep -q '^olpc:x:1000:1000:' /etc/passwd
chk user_avahi "avahi" grep -q '^avahi:' /etc/passwd
chk group_audio "olpc in audio" sh -c "grep '^audio:' /etc/group | grep -q olpc"
chk group_video "olpc in video" sh -c "grep '^video:' /etc/group | grep -q olpc"
for f in /etc/passwd /etc/group; do
  m=$(mode $f); [ "$m" = "-rw-r--r--" ] && ok "mode_${f#/etc/}" "$m" || bad "mode_${f#/etc/}" "$m (want -rw-r--r--)"
done
m=$(mode /etc/shadow); case "$m" in -rw-------|-r--------) ok mode_shadow "$m" ;; *) bad mode_shadow "$m (want 600 or 400)" ;; esac
chk olpc_system_bus "olpc reaches the system bus" su -s /bin/sh olpc -c \
  'dbus-send --system --print-reply --dest=org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus.GetId'

# What post-build and the overlay put in
chk resolv_conf "-> NetworkManager" sh -c "ls -l /etc/resolv.conf | grep -q NetworkManager/resolv.conf"
chk iwd_disabled "S40iwd off" test ! -e /etc/init.d/S40iwd
chk serial_console "inittab" grep -q xo-serial-console /etc/inittab
for s in S02zram S03xo-kernel S12dcon-access S49sshkeys S90xweetx-session; do chk "init_$s" "" test -x /etc/init.d/$s; done
for t in /usr/sbin/xo-kernel /usr/sbin/xo-lock /usr/sbin/xo-sugar-chroot /usr/bin/xweetx-session; do chk "tool_${t##*/}" "" test -x $t; done
if [ -n "$want_chroot" ]; then
  have=$(sha256sum /usr/sbin/xo-sugar-chroot | cut -c1-64)
  [ "$have" = "$want_chroot" ] && ok xo_sugar_chroot_sha "matches the repo" || bad xo_sugar_chroot_sha "${have%"${have#????????}"}… (repo ${want_chroot%"${want_chroot#????????}"}…)"
fi

# Classic Sugar (0.96, Python 2) on the card, and the libffi closure fix: a ctypes callback runs a dynamic
# trampoline, which raised SIGILL on the Geode before patches/global/libffi/0002 (M2).
chk sugar_classic "python2: import sugar, jarabe" python2 -c 'import sugar, jarabe'
if python2 -c 'import ctypes' 2>/dev/null; then
  chk libffi_closure "ctypes callback (no SIGILL)" python2 -c 'import ctypes; ctypes.CFUNCTYPE(ctypes.c_int)(lambda: 7)()'
else
  info libffi_closure "python2 has no ctypes here: covered by the modern tree's probe"
fi

# Kernel log: nothing that says a binary used an instruction the Geode doesn't have, no oopses
n=$(dmesg 2>/dev/null | grep -ciE 'invalid opcode|illegal instruction|trap invalid|segfault|Oops|BUG:')
[ "$n" = 0 ] && ok dmesg_clean "no invalid-opcode/segfault/oops lines" || bad dmesg_clean "$n lines: dmesg | grep -iE 'invalid opcode|segfault|Oops|BUG:'"

# Room to work
info disk_root "$(df -h / | awk 'NR==2 {print $4 " free of " $2}')"
info disk_home "$(df -h /home | awk 'NR==2 {print $4 " free of " $2}')"
info mem_available_kb "$(awk '/MemAvailable/ {print $2}' /proc/meminfo)"

echo "summary pass=$pass fail=$fail"
exit $fail
