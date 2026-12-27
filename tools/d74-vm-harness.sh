#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# d74-vm-harness.sh — D74: throwaway QEMU VM of the v0.1 card image for the
# multi-launch Journal repro (O14 line 4) and the 0011 proof. Runs ON SMARTY.
#
# usage: d74-vm-harness.sh up [--port N] [--work DIR]
#        d74-vm-harness.sh status
#        d74-vm-harness.sh shot NAME          (QEMU-monitor screendump -> $WORK/shots/NAME.ppm)
#        d74-vm-harness.sh down
#
# Method (D64 lineage; every number labelled VM, never card):
#   * copies sdimage-v02chat-199f048b's xo1-rootfs.ext4, boot.vfat and xo-home.ext4
#     into a throwaway work dir (sparse; NO -snapshot: guest writes must survive the
#     mid-test reboot that loads the patched misc.py); the built image is NEVER touched.
#   * variant 6.18 kernel (~/d62/kernels/var-618.xo1, shipped config + virtio fragment,
#     LOCALVERSION preserved so uname matches the rootfs module tree — D35 lesson) into
#     the card's own slot files bzimage.xo1/k618.xo1; bzalt left as shipped (not booted).
#   * operator pubkey injected as ::sshkeys.pub on the boot partition (the image's own
#     S49sshkeys installs it for root at every boot, exactly like on the card).
#   * boots QEMU TCG (-M pc -cpu pentium2 -m 256 -smp 1): root on virtio vda, boot.vfat
#     vdb, xo-home vdc; SSH hostfwd 127.0.0.1:$PORT; QEMU monitor on a unix socket for
#     screendumps; serial console to $WORK/console.log. NO -no-reboot: a guest `reboot`
#     resets and continues in the same QEMU process (the proof phase needs that).
set -eu
# The fault is in QEMU's own processor emulation (tcg). With kvm the real processor does the work and our repaired build has
# no kvm, so D74_ACCEL=kvm uses the system's QEMU.
[ "${D74_ACCEL:-tcg}" = kvm ] || [ ! -x "$HOME/qemu-fixed/bin/qemu-system-i386" ] || PATH="$HOME/qemu-fixed/bin:$PATH"   # N74: the system QEMU damages guest memory

WORK=${D74_WORK:-$HOME/d74-vm}
PORT=2231
# 2026-12-20: D74_MEM knob (default 256 = card-class). The first repro boot
# OOM-killed Xorg at t=136 s with 256 MB once rapid multi-launches piled on
# (shell + X + N x TurtleBlocks + index rebuild); 384 MB keeps the matrix
# runnable. Additive -- callers that pass nothing get the old behaviour.
MEM=${D74_MEM:-256}
# D74_ACCEL=kvm (A-325): run on smarty's own processor, far faster. For clicking through screens only: the guest can then
# execute instructions the XO-1 doesn't have, so CPU checks (x87cross, "does it run on a Geode") and timings stay on tcg.
ACCEL=${D74_ACCEL:-tcg}
# D74_SRC: preserved sdimage dir override (N50 proof, 2026-12-22: point at a
# fresh build's preserved dir so rootfs/boot/home ALL come from one artifact;
# default stays the D74-era image). Same copy-into-work pattern as D74_HOME.
SRC=${D74_SRC:-$HOME/Build/Apps/buildroot/output/sdimage-v02chat-199f048b}
# D74: the QEMU-video variant kernel (DRM_BOCHS) built by tools/d74-vm-kernel.sh;
# override with D74_KERNEL=... to point elsewhere. The d62/K19 var-618.xo1 has
# no video driver -- Xorg dies with "no screens found" under QEMU (observed).
VAR618=${D74_KERNEL:-$HOME/d74/kernels/var-618-vm.xo1}
# D74_HOME: a seeded xo-home copy (tools/d74-seed-journal.py); default = the
# built image's factory home.
# D74_ROOTFS: rootfs copy override (N33: a copy seeded with the D40 intro end
# state -- GSETTINGS_BACKEND export in /etc/default/xweetx-session); default =
# the built image's rootfs. Same copy-into-work pattern as D74_HOME.
HB=$HOME/Build/Apps/buildroot/output/xo1-v02chat/host
MT=$HB/bin

CMD=${1:-usage}
[ $# -ge 1 ] && shift || true
while [ $# -gt 0 ]; do
    case "$1" in
        --port) PORT=$2; shift 2 ;;
        --work) WORK=$2; shift 2 ;;
        *) POS=${POS:-$1}; shift ;;
    esac
done

qemu_running() { [ -f "$WORK/qemu.pid" ] && kill -0 "$(cat "$WORK/qemu.pid")" 2>/dev/null; }
vt() { ssh -o BatchMode=yes -o StrictHostKeyChecking=no \
        -o UserKnownHostsFile="$WORK/known_hosts" -o ConnectTimeout=8 \
        -p "$PORT" root@127.0.0.1 "$@"; }

case "$CMD" in
up)
    for c in qemu-system-i386 ssh ssh-keyscan; do
        command -v "$c" >/dev/null || { echo "harness: $c not found" >&2; exit 1; }
    done
    # Home image: explicit D74_HOME wins; else a seeded copy from
    # tools/d74-seed-journal.py wins when present; else the factory home.
    if [ -n "${D74_HOME:-}" ]; then
        HOME_SRC=$D74_HOME
    elif [ -f "$HOME/d74/home-seeded.img" ]; then
        HOME_SRC="$HOME/d74/home-seeded.img"
    else
        HOME_SRC="$SRC/xo-home.ext4"
    fi
    ROOT_SRC=${D74_ROOTFS:-$SRC/input/xo1-rootfs.ext4}
    [ -f "$ROOT_SRC" ] && [ -f "$SRC/boot.vfat" ] && \
        [ -f "$HOME_SRC" ] && [ -f "$VAR618" ] || {
        echo "harness: missing image/kernel source" >&2; exit 1; }
    case "$ACCEL" in
        tcg) ;;
        kvm) [ -r /dev/kvm ] && [ -w /dev/kvm ] || { echo "harness: no access to /dev/kvm for $(id -un)" >&2; exit 1; }
             qemu-system-i386 -accel help 2>/dev/null | grep -qx kvm || { echo "harness: this QEMU was built without kvm" >&2; exit 1; } ;;
        *) echo "harness: D74_ACCEL is tcg or kvm" >&2; exit 1 ;;
    esac
    qemu_running && { echo "harness: VM already up (pid $(cat "$WORK/qemu.pid"))" >&2; exit 1; }
    nc -z 127.0.0.1 "$PORT" 2>/dev/null && { echo "harness: port $PORT busy" >&2; exit 1; }

    ssh-keygen -R "[127.0.0.1]:$PORT" >/dev/null 2>&1 || true
    rm -rf "$WORK"; mkdir -p "$WORK/run" "$WORK/shots"
    echo "== copying images into $WORK (sparse) =="
    cp --sparse=always "$ROOT_SRC" "$WORK/rootfs.img"
    cp --sparse=always "$SRC/boot.vfat" "$WORK/boot.img"
    cp --sparse=always "$HOME_SRC" "$WORK/home.img"

    # The image draws with the XO-1's geode driver, which QEMU has no chip for: Xorg says "no screens
    # found" and Sugar never starts. Do the image's own documented fallback on our copy, before the
    # first boot (A-305). The VM then draws at the fbdev driver's depth, not the XO's 16 bits.
    X=/etc/X11/xorg.conf.d
    DBG=$(PATH="$HB/sbin:$MT:$PATH:/usr/sbin:/sbin" command -v debugfs) || {
        echo "harness: debugfs not found" >&2; exit 1; }
    has() { "$DBG" -R "stat $1" "$WORK/rootfs.img" 2>/dev/null | grep -q '^Inode:'; }
    if has "$X/10-fbdev.conf.inactive" && ! has "$X/10-fbdev.conf"; then
        echo "== display: fbdev instead of geode, in the copy only =="
        "$DBG" -R "dump $X/10-fbdev.conf.inactive $WORK/run/10-fbdev.conf" "$WORK/rootfs.img" 2>/dev/null
        chmod 644 "$WORK/run/10-fbdev.conf"
        "$DBG" -w -R "write $WORK/run/10-fbdev.conf $X/10-fbdev.conf" "$WORK/rootfs.img" >/dev/null 2>&1
        ! has "$X/30-depth16.conf" || "$DBG" -w -R "rm $X/30-depth16.conf" "$WORK/rootfs.img" >/dev/null 2>&1
        if ! has "$X/10-fbdev.conf" || has "$X/30-depth16.conf"; then
            echo "harness: could not switch the display driver" >&2; exit 1
        fi
    fi

    echo "== variant 6.18 into the card's slot files; key injection =="
    "$MT/mdel" -i "$WORK/boot.img" "::boot/bzimage.xo1" >/dev/null 2>&1 || true
    "$MT/mdel" -i "$WORK/boot.img" "::boot/k618.xo1" >/dev/null 2>&1 || true
    "$MT/mcopy" -i "$WORK/boot.img" "$VAR618" "::boot/bzimage.xo1"
    "$MT/mcopy" -i "$WORK/boot.img" "$VAR618" "::boot/k618.xo1"
    # S49sshkeys OVERWRITES /root/.ssh/authorized_keys from ::sshkeys.pub at
    # every boot and installs every line of it -- inject both operator keys
    # ( smarty's own + any under ~/d74/pubkeys/, e.g. the Pi's ) so access
    # survives guest reboots from both ends.
    : > "$WORK/sshkeys-combined.pub"
    for k in "$HOME"/d74/pubkeys/*.pub "$HOME/.ssh/id_ed25519.pub"; do
        [ -f "$k" ] && cat "$k" >> "$WORK/sshkeys-combined.pub"
    done
    [ -s "$WORK/sshkeys-combined.pub" ] || { echo "harness: no pubkeys found" >&2; exit 1; }
    "$MT/mcopy" -i "$WORK/boot.img" "$WORK/sshkeys-combined.pub" "::sshkeys.pub"

    echo "== booting QEMU ($ACCEL i386, $MEM MB, port $PORT) =="
    nohup qemu-system-i386 -accel "$ACCEL" -M pc -cpu pentium2 -m "$MEM" -smp 1 \
        -kernel "$VAR618" \
        -append "console=ttyS0,115200 root=/dev/vda rw rootwait loglevel=4" \
        -drive file="$WORK/rootfs.img",format=raw,if=virtio \
        -drive file="$WORK/boot.img",format=raw,if=virtio \
        -drive file="$WORK/home.img",format=raw,if=virtio \
        -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$PORT-:22" \
        -device virtio-net-pci,netdev=n0 \
        -display none -serial "file:$WORK/console.log" \
        -monitor "unix:$WORK/run/mon.sock,server,nowait" \
        -pidfile "$WORK/qemu.pid" \
        > "$WORK/qemu-out.log" 2>&1 &
    echo $! > "$WORK/qemu.pid"

    echo "== waiting for the guest's SSH (first boot; <= 300 s) =="
    end=$(( $(date +%s) + 300 )); up=0
    while [ "$(date +%s)" -lt "$end" ]; do
        if vt true >/dev/null 2>&1; then up=1; break; fi
        sleep 5
    done
    [ "$up" = 1 ] || { echo "harness: guest SSH never came up (console: $WORK/console.log)" >&2; exit 1; }
    ssh-keyscan -p "$PORT" 127.0.0.1 >> "$WORK/known_hosts" 2>/dev/null || true
    echo "== SSH up. Guest: $(vt uname -r 2>/dev/null) =="
    echo "== D74 VM ready: work=$WORK port=$PORT pid=$(cat "$WORK/qemu.pid") =="
    ;;

status)
    if qemu_running; then
        echo "VM up: pid $(cat "$WORK/qemu.pid"), port $PORT"
        vt 'echo "guest: $(uname -r), up $(cat /proc/uptime | cut -d" " -f1)s"' 2>/dev/null || echo "(guest SSH not answering)"
        tail -3 "$WORK/console.log" 2>/dev/null || true
    else
        echo "VM not running (work dir: $WORK)"
    fi
    ;;

shot)
    NAME=${POS:?usage: d74-vm-harness.sh shot NAME}
    qemu_running || { echo "harness: VM not running" >&2; exit 1; }
    mkdir -p "$WORK/shots"
    python3 - "$WORK/run/mon.sock" "$WORK/shots/$NAME.ppm" <<'PYEOF'
import socket, sys, time
sock_path, out = sys.argv[1], sys.argv[2]
s = socket.socket(socket.AF_UNIX); s.connect(sock_path)
time.sleep(0.2)
try: s.recv(4096)
except OSError: pass
s.sendall(("screendump %s\n" % out).encode())
time.sleep(1.5)
try: print(s.recv(4096).decode(errors="replace").strip())
except OSError: pass
s.close()
PYEOF
    ls -l "$WORK/shots/$NAME.ppm" 2>/dev/null || echo "shot failed"
    ;;

down)
    if qemu_running; then
        kill "$(cat "$WORK/qemu.pid")" 2>/dev/null || true
        sleep 2
        qemu_running && kill -9 "$(cat "$WORK/qemu.pid")" 2>/dev/null || true
        echo "VM stopped (work dir kept: $WORK)"
    else
        echo "VM not running"
    fi
    ;;

*)
    sed -n '3,6p' "$0"; exit 2 ;;
esac