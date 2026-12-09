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
# XO-1 X server: the geode driver segfaults at startup ("Cannot read int vect", then a NULL dereference;
# reports/geode-and-home-view-2026-12-06.md), so X never comes up and Sugar can't draw. fbdev works (unaccelerated).
# Ship that choice with the image whenever the geode driver is in it, i.e. on the XO-1 only. Remove when geode is fixed.
if [ -f "$T/usr/lib/xorg/modules/drivers/geode_drv.so" ]; then
    mkdir -p "$T/etc/X11/xorg.conf.d"
    cat > "$T/etc/X11/xorg.conf.d/10-fbdev.conf" <<'XEOF'
# XO-1: geode_drv segfaults at startup (reports/geode-and-home-view-2026-12-06.md); fbdev until it is fixed.
# Written by board/common/post-build.sh.
Section "Device"
    Identifier "fb"
    Driver "fbdev"
EndSection
XEOF
fi
# The OS is BEETX (SPEC, 2026-12-06): name it in os-release; ID stays buildroot (what tools key on).
if [ -f "$T/usr/lib/os-release" ]; then
    sed -i -e 's/^NAME=.*/NAME="BEETX"/' -e 's/^PRETTY_NAME="\{0,1\}\([^"]*\)"\{0,1\}$/PRETTY_NAME="BEETX (\1)"/' "$T/usr/lib/os-release"
fi
# GSettings: compile every schema the target carries. Buildroot's libglib2 finalize hook compiles only the schemas in
# staging, and the Sugar, metacity and GTK schema XMLs are installed to the target alone (some mode 600), so the modern
# shell found no gschemas.compiled and stopped ("No GSettings schemas are installed", .152, 2026-12-09).
S="$T/usr/share/glib-2.0/schemas"
if ls "$S"/*.gschema.xml >/dev/null 2>&1; then
    find "$S" -maxdepth 1 -type f -exec chmod 644 {} +
    "${HOST_DIR:?HOST_DIR not set}/bin/glib-compile-schemas" "$S"
fi
