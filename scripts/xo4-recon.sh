#!/bin/sh
# xo4-recon.sh — READ-ONLY device recon for the XO-4 legacy stick (A-75 / O10).
#
# Runs on the booted OLPC 13.2.x XO-4 (the USB stick). Collects everything the
# desk needs to diff the Q7P01 firmware's real device tree and boot environment
# against board/xo4/mmp3-olpc-xo-4.dts — the X7 input.
#
# Safety contract (A-75):
#   * READS only the system; WRITES only under /root/xo4-recon-<timestamp>/ on
#     the stick itself. No keys, no passwords, nothing written outside the stick.
#   * Every probe is best-effort: a failure is logged, never fatal.
#   * Touches nothing on internal storage (the eMMC holds the owner's Android —
#     this script never references mmcblk by number except for listing).
#
# Usage (as root, on the stick):  sh /root/xo4-recon.sh
OUT="/root/xo4-recon-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT" 2>/dev/null || {
    echo "FATAL: cannot create $OUT — is the stick's root filesystem read-only?"
    echo "Tell the architect; do NOT remount anything yourself."
    exit 1
}
LOG="$OUT/recon.log"
say() { echo "$@" | tee -a "$LOG"; }
probe() { # probe <outfile> <command...> — run, capture stdout, log failure
    out="$OUT/$1"; shift
    if "$@" >"$out" 2>/dev/null; then
        say "ok   $1 -> $out ($(wc -c <"$out") bytes)"
    else
        say "FAIL $* (see $out)"; echo "(command failed: $*)" >"$out"
    fi
}

say "=== xo4-recon start $(date) ==="
probe uname.txt        uname -a
probe cmdline.txt      cat /proc/cmdline
probe iomem.txt        cat /proc/iomem
probe fb.txt           cat /proc/fb
probe dmesg.txt        dmesg
probe mounts.txt       cat /proc/mounts
probe partitions.txt   cat /proc/partitions
probe devicetree-ls.txt ls /proc/device-tree
probe openprom-ls.txt  ls /proc/device-tree/openprom
probe model.txt        cat /proc/device-tree/openprom/model
probe firmware.txt     sh -c 'for f in /proc/device-tree/openprom/* /proc/device-tree/firmware*/version /proc/ofw/version; do [ -f "$f" ] && { echo "== $f"; cat "$f"; echo; }; done'
# USB: lsusb may not exist on the stock image; fall back to sysfs listing.
if command -v lsusb >/dev/null 2>&1; then
    probe lsusb.txt    lsusb
else
    probe lsusb.txt    sh -c 'for d in /sys/bus/usb/devices/*; do [ -e "$d" ] && { echo "== $d"; cat "$d/idVendor" "$d/product" 2>/dev/null; }; done'
fi
# Framebuffer geometry (sysfs; X7 diffs base/format against our DTS).
probe fb0-virtual_size.txt  cat /sys/class/graphics/fb0/virtual_size
probe fb0-bits_per_pixel.txt cat /sys/class/graphics/fb0/bits_per_pixel
probe fb0-stride.txt        cat /sys/class/graphics/fb0/stride
# Full device tree: tar of the live nodes + decompiled DTS when dtc exists.
if tar -cf "$OUT/devicetree.tar" /proc/device-tree 2>/dev/null; then
    say "ok   devicetree.tar ($(wc -c <"$OUT/devicetree.tar") bytes)"
else
    say "FAIL tar of /proc/device-tree"
fi
if command -v dtc >/dev/null 2>&1; then
    if dtc -I fs -O dts /proc/device-tree >"$OUT/devicetree.dts" 2>/dev/null; then
        say "ok   devicetree.dts ($(wc -c <"$OUT/devicetree.dts") bytes)"
    else
        say "FAIL dtc -I fs /proc/device-tree"
    fi
else
    echo "(dtc not present on this image — devicetree.tar is the X7 input)" >"$OUT/devicetree.dts"
    say "note dtc not present; tar ball is the fallback"
fi
say "=== xo4-recon done: $OUT ==="
ls -la "$OUT" | tee -a "$LOG"
echo
echo "Recon saved to $OUT — bring the whole stick to the Pi (do not edit anything)."