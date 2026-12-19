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
# D38 (A-110, 2026-12-18): drop the hard-coded `sleep 3` from mainline
# Buildroot's S40xorg (package/x11r7/xserver_xorg-server/S40xorg, installed
# verbatim into /etc/init.d/). D35 §6.3 measured it: Xorg is up in ~0.03 s and
# xweetx-session already waits for the X socket (X_WAIT=90), so the sleep buys
# nothing and costs ~3 s of wall-clock per boot (VM number; on the card the
# gain will be under 3 s -- single core: Xorg init overlaps S45-S50 -- say
# that, not 3 s). Downstream already synchronises on the socket, so removal is
# zero-risk. v0.1 (edcc9629) stays frozen: this block rides builds only after
# R1. Fail loudly if mainline drifted (sleep 3 still present after the edit).
if [ -f "$T/etc/init.d/S40xorg" ]; then
    sed -i 's/sleep 3 && //' "$T/etc/init.d/S40xorg"
    if grep -q 'sleep 3' "$T/etc/init.d/S40xorg"; then
        echo "post-build: D38 edit failed: S40xorg still carries 'sleep 3' (mainline drift?)" >&2
        exit 1
    fi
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
# XO-1 touchpad tap-to-click (A-67, 2026-12-15; K5's runtime test proved the chain): the kernel
# (INERT since 2026-12-17, A-103: boot/olpc.fth no longer sets GlideSensor, which moved no pointer on the
# real pad; kept for a future hand-tested touchpad mode) cmdline once defaulted the pad to GlideSensor,
# which libinput classifies as a touchpad exposing "libinput Tapping Enabled" (image default 0);
# this snippet enables it persistently. MatchProduct "OLPC HGPK" is a substring of the driver-set
# device name "OLPC HGPK ALPS HGPK" (psmouse-base.c: devname = "<protocol> <vendor> <name>";
# hgpk_detect sets vendor "ALPS" / name "HGPK" in EVERY mode, and a mode switch re-registers under
# the same name -- K5 saw this exact name on the card; see reports/k5-hgpk-kernel-card-test-
# 2026-12-15.md). MatchIsTouchpad scopes the section to the GlideSensor-classified pad only, so
# mouse-mode boots are untouched. Gated on the geode driver like the fbdev choice above = XO-1
# only; the XO-4 has no such pad and its image stays unchanged.
if [ -f "$T/usr/lib/xorg/modules/drivers/geode_drv.so" ]; then
    mkdir -p "$T/etc/X11/xorg.conf.d"
    cat > "$T/etc/X11/xorg.conf.d/20-hgpk-tap.conf" <<'XEOF'
# XO-1: tap-to-click on the OLPC HGPK pad in GlideSensor mode (A-67; K5).
# Written by board/common/post-build.sh.
Section "InputClass"
    Identifier "OLPC HGPK tap-to-click"
    MatchIsTouchpad "on"
    MatchProduct "OLPC HGPK"
    Option "Tapping" "1"
EndSection
XEOF
fi
# v0.1 (Instruction 41, 2026-12-12): the v01 flavour passes "v01" as a post-build argument
# (BR2_ROOTFS_POST_BUILD_SCRIPT_ARGS in board/common/sugar-v01.fragment). geode is the v0.1 default
# -- the RB2/RB3 counted config ran geode + kdevmem on this kernel -- so the fbdev choice above ships
# as an INACTIVE documented fallback instead of active. X loads only *.conf from xorg.conf.d, so the
# .inactive file is inert as shipped; classic/modern pass no argument and keep the active choice.
V01FOUND=0
for a in "$@"; do [ "$a" = v01 ] && V01FOUND=1; done
if [ "$V01FOUND" = 1 ] && [ -f "$T/etc/X11/xorg.conf.d/10-fbdev.conf" ]; then
    mv "$T/etc/X11/xorg.conf.d/10-fbdev.conf" "$T/etc/X11/xorg.conf.d/10-fbdev.conf.inactive"
    sed -i '1i # DOCUMENTED FALLBACK, NOT ACTIVE (v0.1, Instruction 41): geode is the default X driver.\n# If geode ever fails to bring the panel up, activate this with:\n#   mv /etc/X11/xorg.conf.d/10-fbdev.conf.inactive /etc/X11/xorg.conf.d/10-fbdev.conf\n# and reboot. X reads only *.conf from xorg.conf.d, so this file does nothing as shipped.' \
        "$T/etc/X11/xorg.conf.d/10-fbdev.conf.inactive"
fi
# v0.2-pre (A-29 delta 2 / Instruction 43 B1, 2026-12-13): start busybox syslogd + klogd at boot
# so NetworkManager, wpa_supplicant and the kernel leave logs on the card. The applets are already
# compiled in (stock package/busybox/busybox.config: CONFIG_SYSLOGD=y, CONFIG_KLOGD=y; busybox
# 1.37's syslogd supports -O/-s/-b, matching /etc/default/syslogd in the overlay) -- nothing
# started them, which is why v0.1 had no syslog. Scoped to the v02 flavour ("v02" in the
# post-build args) so other images are unchanged. On-card verification: Instruction 43 C7.
V02FOUND=0
for a in "$@"; do [ "$a" = v02 ] && V02FOUND=1; done
if [ "$V02FOUND" = 1 ]; then
    cat > "$T/etc/init.d/S11syslog" <<'SEOF'
#!/bin/sh
# Start the system log at boot (written by board/common/post-build.sh for the v02 flavour).
# Args come from /etc/default/syslogd (rootfs-overlay): persistent, rotated, on disk
# (/var/lib/xo-log/messages) instead of RAM (/var/log -> /tmp).
PIDFILE_SYSLOGD=/var/run/syslogd.pid
PIDFILE_KLOGD=/var/run/klogd.pid
[ -r /etc/default/syslogd ] && . /etc/default/syslogd
case "$1" in
start)
    mkdir -p /var/lib/xo-log
    printf "Starting syslogd: "
    start-stop-daemon -S -q -b -m -p "$PIDFILE_SYSLOGD" -x /sbin/syslogd -- $SYSLOGD_ARGS && echo OK || echo FAIL
    printf "Starting klogd: "
    start-stop-daemon -S -q -b -m -p "$PIDFILE_KLOGD" -x /sbin/klogd && echo OK || echo FAIL
    ;;
stop)
    start-stop-daemon -K -q -p "$PIDFILE_SYSLOGD"
    start-stop-daemon -K -q -p "$PIDFILE_KLOGD"
    ;;
restart) "$0" stop; sleep 1; "$0" start ;;
*) echo "Usage: $0 {start|stop|restart}"; exit 1 ;;
esac
SEOF
    chmod 755 "$T/etc/init.d/S11syslog"
    # A-30 Q2 (folded into the B2 rebuild): stop starting crond in v02 -- keep the
    # binary. busybox syslogd already rotates by itself (-s 256 -b 4); the Journal
    # backup job that would need cron is [later]. Same disabled.* pattern as S40iwd above.
    if [ -f "$T/etc/init.d/S50crond" ]; then
        mv "$T/etc/init.d/S50crond" "$T/etc/init.d/disabled.S50crond"
    fi
    # A-30 Q4 (folded into the B2 rebuild): drop S36gconf-schemas in v02. Check-first
    # evidence (smarty, 2026-12-12, output/xo1-v02/target): a full-tree scan found no
    # file referencing libgconf-2 and no libgconf* library; the only gconftool caller
    # was this script itself; /etc/gconf/schemas/ was empty -- it is dead weight here.
    # The classic trees keep it (shared overlay, untouched).
    rm -f "$T/etc/init.d/S36gconf-schemas"
fi
# The OS is BEETX (SPEC, 2026-12-06): name it in os-release; ID stays buildroot (what tools key on).
if [ -f "$T/usr/lib/os-release" ]; then
    sed -i -e 's/^NAME=.*/NAME="BEETX"/' -e 's/^PRETTY_NAME="\{0,1\}\([^"]*\)"\{0,1\}$/PRETTY_NAME="BEETX (\1)"/' "$T/usr/lib/os-release"
fi
# GSettings schemas are compiled by Buildroot's libglib2 hook, from staging; external.mk (OLPC_STAGE_TARGET_SCHEMAS)
# copies the target-only schema XMLs there first. (A compile step here never ran: by the time post-build scripts run,
# that hook has already deleted the target's XMLs. attempt 19, 2026-12-09.)
