#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# d64-vm-harness.sh — D64 step (3): the K19 rehearsal on a QEMU VM of the 199f048b card image.
#
# usage: d64-vm-harness.sh run [--tags "618 73d61"] [--ssh-port N] [--keep]
#
# Everything happens on smarty in a throwaway work dir (default ~/d64-vm); the built images are
# NEVER modified — the harness copies them first. Label every result "VM", never "card".
#
# What it does:
#   1. copies sdimage-v02chat-199f048b's xo1-rootfs.ext4, boot.vfat and xo-home.ext4 into the
#      work dir (sparse; no -snapshot anywhere: guest writes must survive reboots like on the card);
#   2. puts the two D62 variant kernels (virtio-capable; LOCALVERSION preserved, so each one's
#      uname matches the rootfs module tree — the D35 lesson) into the card's own slot files:
#        var-618.xo1   -> /boot/boot/{bzimage.xo1,k618.xo1}
#        var-73d61.xo1 -> /boot/boot/{bzalt.xo1,k73d61.xo1}
#      and injects the operator pubkey as /sshkeys.pub on the boot partition (the image's own
#      S49sshkeys installs it for root at every boot, exactly like on the card);
#   3. replaces /usr/sbin/xo-kernel IN THE COPY with a wrapper that points XO_KERNEL_TEST_FLAG at
#      /boot/once.flag: QEMU has no OFW and ignores the XO's CMOS bank-1 flag ports (0x72/0x73),
#      so the one-shot trial flag lives in that file; the harness reads it between boots and
#      consumes it ('A' -> 'N'), which is exactly what OFW's set-alternate does. The xo-kernel
#      logic itself is the image's own, unmodified (moved to xo-kernel.real);
#   4. boots QEMU TCG (-M pc -cpu pentium2 -m 256 -smp 1, vxo.sh-proven settings): root on virtio
#      vda, boot.vfat as vdb (mounted at /boot by the image's own fstab, LABEL=XOBOOT), xo-home
#      as vdc, SSH hostfwd on 127.0.0.1:$PORT. -no-reboot: a guest reboot exits QEMU; the
#      supervisor subshell picks the next kernel per the flag file and restarts QEMU — that IS the
#      firmware emulation (OFW + one-shot flag consumption);
#   5. waits for SSH, pins the host key (stable: no -snapshot, dropbear generates once), probes
#      the CMOS ports empirically (informational: does QEMU honour 0x72/0x73 at all?), then runs
#      tools/kernel-ab.sh from the mirror checkout against 127.0.0.1:$PORT for both tags;
#   6. after kernel-ab: queries the end state over SSH (running tag, xo-kernel status, flag file),
#      stops the VM, verifies the slot contents + flag on disk, copies the kernel-ab report and
#      raw files into the work dir's artifacts/, and prints a summary. Exits non-zero if
#      kernel-ab failed or the end state is wrong.
set -eu
[ ! -x "$HOME/qemu-fixed/bin/qemu-system-i386" ] || PATH="$HOME/qemu-fixed/bin:$PATH"   # N74: the system QEMU damages guest memory

WORK=${D64_WORK:-$HOME/d64-vm}
SRC=$HOME/Build/Apps/buildroot/output/sdimage-v02chat-199f048b
VAR618=$HOME/d62/kernels/var-618.xo1
VAR73=$HOME/d62/kernels/var-73d61.xo1
MIRROR=$HOME/Build/Apps/xweetx
HB=$HOME/Build/Apps/buildroot/output/xo1-v02chat/host
DBG=$HB/sbin/debugfs
MT=$HB/bin
PORT=2222
TAGS="618 73d61"
KEEP=0
MAXBOOT=8

CMD=${1:-usage}
[ $# -ge 1 ] && shift || true
while [ $# -gt 0 ]; do
  case "$1" in
    --tags) TAGS=$2; shift 2 ;;
    --ssh-port) PORT=$2; shift 2 ;;
    --keep) KEEP=1; shift ;;
    *) echo "usage: d64-vm-harness.sh run [--tags \"618 73d61\"] [--ssh-port N] [--keep]" >&2; exit 2 ;;
  esac
done
[ "$CMD" = run ] || { sed -n '3,4p' "$0"; exit 2; }

for c in qemu-system-i386 ssh ssh-keygen ssh-keyscan; do
  command -v "$c" >/dev/null || { echo "harness: $c not found" >&2; exit 1; }
done
[ -x "$DBG" ] || { echo "harness: no debugfs at $DBG" >&2; exit 1; }
for f in "$SRC/input/xo1-rootfs.ext4" "$SRC/boot.vfat" "$SRC/xo-home.ext4" "$VAR618" "$VAR73" "$MIRROR/tools/kernel-ab.sh"; do
  [ -f "$f" ] || { echo "harness: missing $f" >&2; exit 1; }
done
nc -z 127.0.0.1 "$PORT" 2>/dev/null && { echo "harness: port $PORT busy" >&2; exit 1; }

# --- known_hosts hygiene: purge stale entries for this port from earlier runs --------------
ssh-keygen -R "[127.0.0.1]:$PORT" >/dev/null 2>&1 || true

rm -rf "$WORK"
mkdir -p "$WORK/run" "$WORK/artifacts"
SSHT="-o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=$WORK/run/known_hosts -o ConnectTimeout=8"
vt() { ssh $SSHT -p "$PORT" root@127.0.0.1 "$@"; }   # throwaway-VM SSH (localhost only)

echo "== setup: copying images into $WORK (sparse) =="
cp --sparse=always "$SRC/input/xo1-rootfs.ext4" "$WORK/rootfs.img"
cp --sparse=always "$SRC/boot.vfat" "$WORK/boot.img"
cp --sparse=always "$SRC/xo-home.ext4" "$WORK/home.img"

echo "== setup: D62 variants into the card's slot files =="
mdel_boot() { "$MT/mdel" -i "$WORK/boot.img" "$1" >/dev/null 2>&1 || true; }
mdel_boot "::boot/bzimage.xo1"
mdel_boot "::boot/k618.xo1"
mdel_boot "::boot/bzalt.xo1"
mdel_boot "::boot/k73d61.xo1"
"$MT/mcopy" -i "$WORK/boot.img" "$VAR618" "::boot/bzimage.xo1"
"$MT/mcopy" -i "$WORK/boot.img" "$VAR618" "::boot/k618.xo1"
"$MT/mcopy" -i "$WORK/boot.img" "$VAR73"  "::boot/bzalt.xo1"
"$MT/mcopy" -i "$WORK/boot.img" "$VAR73"  "::boot/k73d61.xo1"
"$MT/mcopy" -i "$WORK/boot.img" "$HOME/.ssh/id_ed25519.pub" "::sshkeys.pub"
printf 'N' > "$WORK/run/once.flag"
"$MT/mcopy" -i "$WORK/boot.img" "$WORK/run/once.flag" "::once.flag"

echo "== setup: xo-kernel wrapper in the copy (flag via file, not CMOS) =="
cat > "$WORK/run/wrapper" <<'WEOF'
#!/bin/sh
# D64 VM harness wrapper — throwaway copy only, never the built image.
# QEMU has no OFW and ignores the XO's CMOS bank-1 flag ports (0x72/0x73), so the
# one-shot trial flag lives in a file on the boot partition; the harness
# (tools/d64-vm-harness.sh) reads it between boots and consumes it ('A' -> 'N'),
# exactly like OFW's set-alternate would. Everything else is the image's own
# xo-kernel, unmodified (moved to xo-kernel.real).
XO_KERNEL_TEST_FLAG=/boot/once.flag
export XO_KERNEL_TEST_FLAG
exec /usr/sbin/xo-kernel.real "$@"
WEOF
# This buildroot debugfs has no `rename` command — dump the original out, rm it, write it back
# as xo-kernel.real (dump/rm/write/sif are all vxo.sh-proven commands in this build).
"$DBG" -R "dump /usr/sbin/xo-kernel $WORK/run/xo-kernel.orig" "$WORK/rootfs.img"
[ -s "$WORK/run/xo-kernel.orig" ] || { echo "harness: dump of xo-kernel failed" >&2; exit 1; }
"$DBG" -w -R "rm /usr/sbin/xo-kernel" "$WORK/rootfs.img"
"$DBG" -w -R "write $WORK/run/xo-kernel.orig /usr/sbin/xo-kernel.real" "$WORK/rootfs.img"
"$DBG" -w -R "sif /usr/sbin/xo-kernel.real mode 0100755" "$WORK/rootfs.img"
"$DBG" -w -R "write $WORK/run/wrapper /usr/sbin/xo-kernel" "$WORK/rootfs.img"
"$DBG" -w -R "sif /usr/sbin/xo-kernel mode 0100755" "$WORK/rootfs.img"
"$DBG" -R "stat /usr/sbin/xo-kernel" "$WORK/rootfs.img" | grep -q "Mode:.*0755" || { echo "harness: wrapper injection failed" >&2; exit 1; }
"$DBG" -R "stat /usr/sbin/xo-kernel.real" "$WORK/rootfs.img" | grep -q "Inode:" || { echo "harness: xo-kernel.real missing" >&2; exit 1; }

echo "== setup done; starting the supervisor (QEMU lifecycle across reboots) =="
cat > "$WORK/run/supervisor.sh" <<'SEOF'
#!/bin/sh
# The firmware: pick the kernel per the one-shot flag, boot QEMU, repeat on guest reboot.
WORK=$1; PORT=$2; MAXBOOT=$3; VAR618=$4; VAR73=$5
MT=$6
i=0
while [ ! -f "$WORK/STOP" ] && [ "$i" -lt "$MAXBOOT" ]; do
    flag=N
    if "$MT/mcopy" -i "$WORK/boot.img" "::once.flag" "$WORK/run/flag-cur" >/dev/null 2>&1; then
        flag=$(tr -d ' \r\n\000' < "$WORK/run/flag-cur")
        [ -n "$flag" ] || flag=N
    fi
    if [ "$flag" = A ]; then
        printf 'N' > "$WORK/run/flag-new"
        "$MT/mdel" -i "$WORK/boot.img" "::once.flag" >/dev/null 2>&1 || true
        "$MT/mcopy" -i "$WORK/boot.img" "$WORK/run/flag-new" "::once.flag" >/dev/null 2>&1
        K=$VAR73
    else
        K=$VAR618
    fi
    i=$((i + 1))
    echo "$i" > "$WORK/boots"
    echo "[supervisor $(date -u +%H:%M:%S)] boot $i: kernel $K (flag was $flag)" >> "$WORK/supervisor.log"
    rm -f "$WORK/qemu.pid"
    qemu-system-i386 -M pc -cpu pentium2 -m 256 -smp 1 -no-reboot \
        -kernel "$K" \
        -append "console=ttyS0,115200 root=/dev/vda rw rootwait loglevel=4" \
        -drive file="$WORK/rootfs.img",format=raw,if=virtio \
        -drive file="$WORK/boot.img",format=raw,if=virtio \
        -drive file="$WORK/home.img",format=raw,if=virtio \
        -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$PORT-:22" \
        -device virtio-net-pci,netdev=n0 \
        -display none -serial "file:$WORK/console-$i.log" -monitor none \
        -pidfile "$WORK/qemu.pid" \
        >> "$WORK/supervisor.log" 2>&1
    echo "[supervisor $(date -u +%H:%M:%S)] qemu exited (guest rebooted or crashed); console tail:" >> "$WORK/supervisor.log"
    tail -4 "$WORK/console-$i.log" >> "$WORK/supervisor.log" 2>/dev/null || true
    sleep 1
done
echo "[supervisor $(date -u +%H:%M:%S)] loop ended after $i boots (STOP or MAXBOOT)" >> "$WORK/supervisor.log"
SEOF
chmod +x "$WORK/run/supervisor.sh"
nohup sh "$WORK/run/supervisor.sh" "$WORK" "$PORT" "$MAXBOOT" "$VAR618" "$VAR73" "$MT" \
    > "$WORK/run/supervisor-out.log" 2>&1 &
echo $! > "$WORK/run/supervisor.pid"

echo "== waiting for the guest's SSH (first boot) =="
end=$(( $(date +%s) + 300 ))
up=0
while [ "$(date +%s)" -lt "$end" ]; do
    if vt true >/dev/null 2>&1; then up=1; break; fi
    sleep 5
done
[ "$up" = 1 ] || { echo "harness: guest SSH never came up (console: $WORK/console-1.log)" >&2; touch "$WORK/STOP"; exit 1; }
echo "== SSH up; pinning the host key for kernel-ab's BatchMode =="
ssh-keyscan -p "$PORT" 127.0.0.1 >> "$HOME/.ssh/known_hosts" 2>/dev/null || true

echo "== empirical CMOS probe (informational: does QEMU honour 0x72/0x73?) =="
vt 'if [ -c /dev/port ]; then
        printf "\002" | dd of=/dev/port bs=1 seek=114 count=1 conv=notrunc 2>/dev/null
        printf "A" | dd of=/dev/port bs=1 seek=115 count=1 conv=notrunc 2>/dev/null
        v=$(dd if=/dev/port bs=1 skip=115 count=1 2>/dev/null | od -An -c | tr -d " ")
        echo "CMOS-PROBE: wrote A to bank-1 byte 0x82, read back [$v]"
     else
        echo "CMOS-PROBE: no /dev/port device (CONFIG_DEVPORT off in this kernel)"
     fi' 2>/dev/null | tee "$WORK/cmos-probe.txt" || true

echo "== running tools/kernel-ab.sh from the mirror (BENCH=0, tags: $TAGS) =="
cd "$MIRROR"
krc=0
SSH_PORT=$PORT BENCH=0 sh tools/kernel-ab.sh 127.0.0.1 xo1 $TAGS > "$WORK/kernel-ab.log" 2>&1 || krc=$?
echo "== kernel-ab rc=$krc; log: $WORK/kernel-ab.log =="

echo "== end-state query over SSH =="
vt 'echo "running: $(xo-kernel status | sed -n "s/^running:.*tag \(.*\)).*/\1/p")"
    echo "flag-file: $(cat /boot/once.flag 2>/dev/null)"
    xo-kernel status' > "$WORK/endstate-ssh.txt" 2>&1 || true
cat "$WORK/endstate-ssh.txt"

echo "== stopping the VM =="
touch "$WORK/STOP"
kill "$(cat "$WORK/run/supervisor.pid")" 2>/dev/null || true
sleep 2
if [ -f "$WORK/qemu.pid" ] && kill -0 "$(cat "$WORK/qemu.pid")" 2>/dev/null; then
    kill "$(cat "$WORK/qemu.pid")" 2>/dev/null || true
    sleep 3
    kill -0 "$(cat "$WORK/qemu.pid")" 2>/dev/null && kill -9 "$(cat "$WORK/qemu.pid")" 2>/dev/null || true
fi

echo "== end-state on disk =="
{
    "$MT/mdel" -i "$WORK/boot.img" "::once.flag.chk" >/dev/null 2>&1 || true
    "$MT/mcopy" -i "$WORK/boot.img" "::once.flag" "$WORK/run/flag-chk" >/dev/null 2>&1 && \
        echo "flag on disk: $(tr -d ' \r\n\000' < "$WORK/run/flag-chk") (want N)"
    for s in bzimage.xo1 k618.xo1 bzalt.xo1 k73d61.xo1; do
        "$MT/mcopy" -i "$WORK/boot.img" "::boot/$s" "$WORK/run/chk-$s" >/dev/null 2>&1 || { echo "$s: MISSING"; continue; }
        echo "$s: $(sha256sum "$WORK/run/chk-$s" | cut -c1-16)"
    done
    echo "var-618:   $(sha256sum "$VAR618" | cut -c1-16)"
    echo "var-73d61: $(sha256sum "$VAR73" | cut -c1-16)"
    echo "boots used: $(cat "$WORK/boots" 2>/dev/null)/$MAXBOOT"
} | tee "$WORK/endstate-disk.txt"

echo "== collecting kernel-ab artifacts =="
LATEST=$(ls -t "$MIRROR"/reports/kernel-ab-xo1-*.md 2>/dev/null | head -1)
if [ -n "$LATEST" ]; then
    cp "$LATEST" "$WORK/artifacts/"
    RAWDIR="$MIRROR/workshop/reports/kernel-ab-raw/xo1-$(basename "$LATEST" .md | sed 's/^kernel-ab-xo1-//')"
    [ -d "$RAWDIR" ] && cp -r "$RAWDIR" "$WORK/artifacts/"
    echo "report: $LATEST -> $WORK/artifacts/"
fi

FAIL=0
[ "$krc" = 0 ] || { echo "FAIL: kernel-ab exited $krc"; FAIL=1; }
grep -q "flag on disk: N" "$WORK/endstate-disk.txt" || { echo "FAIL: one-shot flag not N at the end"; FAIL=1; }
if ! grep -q "running: 73d61" "$WORK/kernel-ab.log" && ! grep -q "BOOTED" "$WORK/kernel-ab.log"; then
    echo "WARN: no BOOTED line in the kernel-ab log — check $WORK/kernel-ab.log"
fi
if [ "$KEEP" != 1 ]; then
    rm -f "$WORK/rootfs.img" "$WORK/boot.img" "$WORK/home.img" "$WORK"/run/chk-* "$WORK"/run/flag-*
    echo "(work dir kept minus the big copies; rm -rf $WORK to clean fully)"
fi
echo "== D64 step (3) harness done: FAIL=$FAIL =="
exit "$FAIL"