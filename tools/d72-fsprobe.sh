#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# d72-fsprobe.sh — D72 sub-step 4 (A-157 §3): the filesystem state at the
# moment the retry oopses. Reproduces ONE recipe cut (64 GiB disk, v6 retry
# script, cut +1 s into the grow), then on the cut-left disk: records the
# partition table, extracts p3, and runs e2fsck -fn on that extract (a COPY —
# the original is never checked or repaired), plus dumpe2fs -h.
#
# The question the draft must answer: is the kernel oopsing on a CORRUPT
# filesystem, or on a CONSISTENT one whose journal simply carries the
# interrupted resize? Standalone (own work dir + port) so it can run while
# the D72 suite chain builds kernels. Snippets are the proven d71-vm-harness
# ones (assemble/install_script/start_vm/wait_serial), trimmed to console-only.
set -u
[ ! -x "$HOME/qemu-fixed/bin/qemu-system-i386" ] || PATH="$HOME/qemu-fixed/bin:$PATH"   # N74: the system QEMU damages guest memory
export PATH=/usr/sbin:/usr/bin:/sbin:/bin:$PATH
D72=$HOME/d72
BUILT=$HOME/Build/Apps/buildroot/output/sdimage-v02chat/beetx-v02chat-xo1.img
VAR618=${D72_PROBE_KERNEL:-$HOME/d62/kernels/var-618.xo1}
V6=$HOME/d71-vm/S01growhome-v6
W=$D72/fsprobe
STAMP=$(date -u +%Y%m%dT%H%M%SZ)
R=$D72/results/fsprobe-$STAMP
PORT=2229
P2_START=270336
P3_START=3416064
DISK_SIG_LINE="label-id: 0x4f4c5043"
mkdir -p "$W" "$R"
LOG=$R/probe.log
exec >> "$LOG" 2>&1
echo "=== D72 fsprobe $STAMP on $(hostname) kernel=$VAR618 ==="
[ -f "$BUILT" ] || { echo "FAIL: no built image"; exit 1; }
[ -f "$VAR618" ] || { echo "FAIL: no probe kernel at $VAR618"; exit 1; }
[ -f "$V6" ] || { echo "FAIL: no v6 script"; exit 1; }
for t in qemu-system-i386 truncate sfdisk dd debugfs sha256sum /sbin/e2fsck /usr/sbin/dumpe2fs; do
    command -v "$t" >/dev/null 2>&1 || { echo "FAIL: $t missing"; exit 1; }
done

log() { echo "[$(date '+%H:%M:%S')] $*"; }
fail() { log "FAIL: $*"; exit 1; }

# ---- assemble (harness pattern) ---------------------------------------------
disk=$W/card-probe.img
rm -f "$disk"
cp --sparse=always "$BUILT" "$disk" || fail "copy of the built image failed"
truncate -s 64G "$disk" || fail "truncate failed"
sfdisk -d "$disk" > "$disk.sfdisk" || fail "sfdisk -d failed"
grep -q "$DISK_SIG_LINE" "$disk.sfdisk" || fail "disk signature mismatch"
grep -qE "start=[ ]*$P3_START, size=[ ]*524288," "$disk.sfdisk" || fail "p3 fingerprint changed"
# install the v6 retry script (harness install_script, exec-bit lesson included)
sha256sum "$V6" | tee "$R/script-override.sha256"
p2=$W/p2-script-extract.img
dd if="$disk" of="$p2" bs=512 skip=$P2_START count=$((P3_START - P2_START)) status=none || fail "extract p2"
debugfs -w -R "rm /etc/init.d/S01growhome" "$p2" >/dev/null 2>&1 || true
debugfs -w -R "write $V6 /etc/init.d/S01growhome" "$p2" >/dev/null 2>&1 || fail "script install"
debugfs -w -R "sif /etc/init.d/S01growhome mode 0100755" "$p2" >/dev/null 2>&1 || fail "exec bit"
imode=$(debugfs -R "stat /etc/init.d/S01growhome" "$p2" 2>/dev/null | awk '{ for (i = 1; i < NF; i++) if ($i == "Mode:") { print $(i + 1); exit } }')
[ "$imode" = "0755" ] || fail "installed script mode '$imode' != 0755"
dd if="$p2" of="$disk" bs=512 seek=$P2_START conv=notrunc status=none || fail "write p2 back"
rm -f "$p2"
log "assembled + v6 script installed"

# ---- boot, wait for the grow, cut +1 s ---------------------------------------
console=$R/console-cut.log
pidfile=$W/qemu.pid
qemu-system-i386 -M pc -cpu pentium2 -m 256 -smp 1 -no-reboot \
    -kernel "$VAR618" \
    -append "console=ttyS0,115200 root=PARTUUID=4f4c5043-02 rw rootwait loglevel=4" \
    -drive "file=$disk,format=raw,if=virtio" \
    -display none -serial "file:$console" -monitor none \
    -pidfile "$pidfile" > "$W/qemu-stderr.log" 2>&1 &
log "QEMU started (port $PORT unused here; console-only)"
t=0; ok=0
while [ "$t" -lt 300 ]; do
    grep -q "growing" "$console" 2>/dev/null && { ok=1; break; }
    sleep 2; t=$((t + 2))
done
if [ "$ok" != 1 ]; then
    log "FAIL: no 'growing' line within 300 s — console preserved"
    kill -9 "$(cat "$pidfile")" 2>/dev/null; rm -f "$pidfile"
    exit 1
fi
sleep 1
kill -9 "$(cat "$pidfile")" 2>/dev/null; rm -f "$pidfile"
pkill -9 -f "hostfwd=tcp:127.0.0.1:$PORT-" 2>/dev/null
log "cut done (+1 s after the 'growing' line; wait_serial-style poll is 2 s, real offset +1..+3 s)"
grep -m1 "Linux version" "$console" | tee "$R/kernel-banner.txt" || true

# ---- record the cut state -----------------------------------------------------
sfdisk -d "$disk" > "$R/table-after-cut.txt" 2>&1 || log "WARN: sfdisk -d failed"
p3size=$(sed -E 's/start=[ ]+/start=/; s/size=[ ]+/size=/' "$R/table-after-cut.txt" \
    | awk -v ps="$P3_START" '$0 ~ "start="ps"," { for(i=1;i<=NF;i++) if ($i ~ /^size=[0-9]+,/) { gsub(/[^0-9]/,"",$i); print $i } }' | head -1)
[ -n "${p3size:-}" ] || { p3size=524288; log "WARN: could not parse post-cut p3 size, using original 524288"; }
log "post-cut p3 size: $p3size sectors"

# ---- extract p3 (a copy; the disk itself is untouched from here on) ----------
ext=$R/p3-postcut.img
dd if="$disk" of="$ext" bs=512 skip=$P3_START count="$p3size" conv=sparse status=none || fail "extract p3"
sha256sum "$ext" > "$R/p3-postcut.sha256"
log "p3 extracted: $(du -h "$ext" | cut -f1) on disk, $(stat -c %s "$ext") bytes logical"

# ---- e2fsck -fn on the extract -------------------------------------------------
/sbin/e2fsck -V > "$R/e2fsck-version.txt" 2>&1 || true
/sbin/e2fsck -fn "$ext" > "$R/e2fsck-fn.txt" 2>&1
ecs=$?
echo "e2fsck -fn exit code: $ecs" >> "$R/e2fsck-fn.txt"
log "e2fsck -fn exit code: $ecs (0=clean, 1=errors corrected-if-run, 2..; see e2fsck-fn.txt)"
/usr/sbin/dumpe2fs -h "$ext" > "$R/dumpe2fs-head.txt" 2>&1 || log "WARN: dumpe2fs failed"
log "superblock state lines:"
grep -E "Filesystem state|Errors behavior|Block count|Free blocks|Journal backup|Filesystem features" "$R/dumpe2fs-head.txt" | tee -a "$R/superblock-summary.txt" || true

# ---- tidy the big intermediate, keep the evidence ------------------------------
rm -f "$disk" "$disk.sfdisk" "$W/qemu-stderr.log"
log "kept in $R: console-cut.log, table-after-cut.txt, p3-postcut.img(+sha256), e2fsck-fn.txt, dumpe2fs-head.txt, superblock-summary.txt"
log "=== fsprobe done ==="
exit 0