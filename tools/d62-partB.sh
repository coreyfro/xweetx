#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# d62-partB.sh — D62 Part B (A-133): shipped-bytes boot timing.
#
# For each shipped kernel (6.18.68, 7.3.9) from the 199f048b image: 3 boots over
# the usb + serial route (the N31-proven path), measuring kernel start -> init ->
# end of rcS (login prompt) from host-timestamped serial, plus free/MemAvailable
# at the login prompt. These are the only numbers on the exact v0.1 bytes.
#
# Method notes (full disclosure goes in the D62 report):
#   * kernels:      ~/d62/kernels/{k618,k73d61}.xo1 — sha-guarded against the
#                   N31-recorded values; they ARE the image's own slots
#                   (sdimage-v02chat-199f048b/input/boot/{bzimage,bzalt}.xo1).
#   * rootfs:       a sparse copy of the image's input/xo1-rootfs.ext4 under
#                   ~/d62/b, made and kept by tools/vxo.sh (VXO_SRC provenance).
#   * NO injection: VXO_NOINJECT=*** — no sshkeys, no display shim, no
#                   vxo-session; the image's own boot chain runs as shipped.
#   * ONE addition: a serial getty line appended to the COPY's /etc/inittab
#                   (ttyS0, idempotent, host-side). The image puts its gettys on
#                   tty2 (VGA console) and xo-serial-console on the physical
#                   ttyUSB0 — neither exists in QEMU, so without this line there
#                   is no login prompt to measure "at". Disclosed per boot.
#   * loglevel 6:   VXO_LOGLEVEL=6 puts the kernel phase on serial (D35 used 6;
#                   the N31 default 4 hides it). Same for all six boots.
#   * -snapshot:    the QEMU layer already keeps the copy pristine across boots,
#                   so every boot sees the same first-boot state (noted in report).
set -u
D62=$HOME/d62
MIRROR=$HOME/Build/Apps/xweetx
B=$D62/b
SRC=$HOME/Build/Apps/buildroot/output/sdimage-v02chat-199f048b/input/xo1-rootfs.ext4
DBFS=/sbin/debugfs
LOGDIR=$D62/logs
mkdir -p "$B" "$LOGDIR"
LOG=$LOGDIR/partB-$(date -u +%Y%m%dT%H%M%SZ).log
exec >> "$LOG" 2>&1
echo "=== D62 Part B launch $(date -u +%FT%TZ) on $(hostname) ==="

# --- guards: shipped-byte hashes --------------------------------------------
# (values recorded at N31; the d62 kernel files were hash-verified equal to the
# image's own input/boot slots at cron-0631 — re-checked here every run)
k618_sha=$(sha256sum "$D62/kernels/k618.xo1" | cut -d' ' -f1)
k73_sha=$(sha256sum "$D62/kernels/k73d61.xo1" | cut -d' ' -f1)
src_sha=$(sha256sum "$SRC" | cut -d' ' -f1)
[ "$k618_sha" = 5d79831f81bb40d5604f7061d4abdfbab1cf59e92fc34388b39f53a6ca551eff ] \
    || { echo "FAIL: k618.xo1 sha mismatch ($k618_sha)"; exit 1; }
[ "$k73_sha" = 2a95487a1474752114272732466d94af7bdaffff3d0c5544c4c19751c182629d ] \
    || { echo "FAIL: k73d61.xo1 sha mismatch ($k73_sha)"; exit 1; }
[ "$src_sha" = 9f0dee0da23ab7132340f75017855d151d29ca13a0fb08f272faa7c9857268c7 ] \
    || { echo "FAIL: rootfs source sha mismatch ($src_sha)"; exit 1; }
echo "guards OK: k618 $k618_sha / k73d61 $k73_sha / rootfs $src_sha"

# --- the measurement copy, made ONCE up front (so boot #1 is not inflated by
# --- the copy inside its timed window; vxo.sh then keeps it via source.txt) ---
if [ ! -f "$B/rootfs.img" ]; then
    echo "=== making the measurement copy (sparse) ==="
    cp --sparse=always "$SRC" "$B/rootfs.img"
    { echo "src: $SRC"; sha256sum "$SRC" | cut -d' ' -f1; date -u +%FT%TZ; } > "$B/source.txt"
fi

# --- the one inittab addition (idempotent) ----------------------------------
inject_getty() {
    [ -f "$B/rootfs.img" ] || return 0   # vxo.sh makes the copy on first start
    if "$DBFS" -R "cat /etc/inittab" "$B/rootfs.img" 2>/dev/null | grep -q "getty -L ttyS0"; then
        echo "getty: already present"
        return 0
    fi
    T=$(mktemp -d)
    "$DBFS" -R "cat /etc/inittab" "$B/rootfs.img" > "$T/inittab"
    {
        cat "$T/inittab"
        echo "ttyS0::respawn:/sbin/getty -L ttyS0 115200 vt100 # D62 Part B serial login (measurement copy only)"
    } > "$T/inittab.new"
    "$DBFS" -w -R "rm /etc/inittab" "$B/rootfs.img" >/dev/null 2>&1 || true
    "$DBFS" -w -R "write $T/inittab.new /etc/inittab" "$B/rootfs.img" >/dev/null \
        || { echo "FAIL: getty write"; rm -rf "$T"; return 1; }
    "$DBFS" -w -R "sif /etc/inittab mode 0100644" "$B/rootfs.img" >/dev/null
    "$DBFS" -R "cat /etc/inittab" "$B/rootfs.img" 2>/dev/null | grep -q "getty -L ttyS0" \
        || { echo "FAIL: getty verify"; rm -rf "$T"; return 1; }
    rm -rf "$T"
    echo "getty: injected into the measurement copy"
}

# --- the six boots -----------------------------------------------------------
for K in k618 k73d61; do
    for i in 1 2 3; do
        echo "--- boot $K #$i $(date -u +%FT%TZ) ---"
        inject_getty || { echo "GETTY-FAIL $K#$i"; continue; }
        VXO_DIR="$B" "$MIRROR/tools/vxo.sh" stop >/dev/null 2>&1 || true
        sleep 2
        T0=$(date +%s.%N)
        echo "T0=$T0"
        if VXO_DIR="$B" \
           VXO_SRC="$SRC" \
           VXO_KERNEL="$D62/kernels/$K.xo1" \
           VXO_IF=usb \
           VXO_ROOT=/dev/sda \
           VXO_NOINJECT=*** \
           VXO_LOGLEVEL=6 \
           VXO_DISPLAY=17 \
           VXO_SSH_PORT=2222 \
           VXO_SER_SOCK="$B/run/ser-$K-$i.sock" \
               "$MIRROR/tools/vxo.sh" start; then
            python3 "$MIRROR/tools/d62-serboot.py" \
                "$B/run/ser-$K-$i.sock" "$B/cap-$K-$i" "$T0" 420
            echo "serboot rc=$? $K#$i"
        else
            echo "START-FAIL $K#$i"
        fi
        VXO_DIR="$B" "$MIRROR/tools/vxo.sh" stop >/dev/null 2>&1 || true
        sleep 3
    done
done
echo "=== Part B done $(date -u +%FT%TZ) ==="