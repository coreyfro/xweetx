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
