#!/bin/sh
# Buildroot post-build hook (runs for both boards). $1 = target dir.
set -eu
T=$1
add_fstab() { grep -qF "$1" "$T/etc/fstab" || echo "$1" >> "$T/etc/fstab"; }
mkdir -p "$T/boot" "$T/home"
# Partition 1: shared FAT32 boot partition (both kernels + olpc.fth)
add_fstab "LABEL=XOBOOT	/boot	vfat	defaults,noatime	0	0"
# Partition 4: shared /home
add_fstab "LABEL=xo-home	/home	ext4	defaults,noatime	0	2"
# iwd and wpa_supplicant are both shipped for the M4 bake-off.  NetworkManager
# (wifi.backend in conf.d/10-olpc.conf) starts the one it uses; a free-running
# iwd would fight it for the Wi-Fi device (found in QEMU test).
if [ -f "$T/etc/init.d/S40iwd" ]; then
    mv "$T/etc/init.d/S40iwd" "$T/etc/init.d/disabled.S40iwd"
fi
# DNS: Buildroot links /etc/resolv.conf to ../run/resolv.conf, which nothing creates.  NetworkManager
# leaves symlinks it doesn't own alone and writes /run/NetworkManager/resolv.conf instead, so the
# system had no DNS (chrony never resolved pool.ntp.org; found on the XO-1, 2026-11-11).  Point the
# link at NetworkManager's file: NM keeps it current from DHCP.
ln -sf ../run/NetworkManager/resolv.conf "$T/etc/resolv.conf"
# A root shell on the USB serial cable (development images): see usr/sbin/xo-serial-console. No tty in the id
# field: the adapter appears late, and the wrapper waits for it.
grep -q xo-serial-console "$T/etc/inittab" || echo "::respawn:/usr/sbin/xo-serial-console" >> "$T/etc/inittab"
# The OS is BEETX (SPEC, 2026-12-06): name it in os-release; ID stays buildroot (what tools key on).
if [ -f "$T/usr/lib/os-release" ]; then
    sed -i -e 's/^NAME=.*/NAME="BEETX"/' -e 's/^PRETTY_NAME="\{0,1\}\([^"]*\)"\{0,1\}$/PRETTY_NAME="BEETX (\1)"/' "$T/usr/lib/os-release"
fi
