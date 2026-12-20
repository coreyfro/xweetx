#!/bin/sh
# d71-vm-harness.sh - D71 (TASKS.md row, A-149 + A-150 ruling): VM proof of
# the first-boot /home auto-grow (S01growhome) on QEMU test disks.
# Runs on smarty.
#
# usage: d71-vm-harness.sh <scenario> [options]
#   scenario: a-grow-once | b-powercut | c-handgrown | d-smalltail |
#             e-kill-resize | all
#   --size 4|64      disk size in GiB for scenario a (default 4)
#   --port N         SSH hostfwd port (default 2223)
#   --keep           keep the work dir (test disks + artifacts) after the run
#
# Environment:
#   D71_SCRIPT_OVERRIDE  path to an S01growhome script file installed into
#                        every test disk's rootfs host-side (debugfs) before
#                        the first boot -- for proving a script version newer
#                        than the one baked into the built image (D71 v4
#                        proof, cron-0530). Its sha256 is logged per run.
#                        Unset = the image's own copy is used as-is.
#
# What this proves (D71 task text + A-150):
#   a  a 4 GiB and a 64 GiB test disk grow /home to the full card IN ONE BOOT
#      (sfdisk table write -> partx --update -> EXT4_IOC_RESIZE_FS issued on
#      the mount point via python3, A-151: fully online, /home never unmounted)
#      and the second boot is a logged no-op; the grow duration is
#      captured from the script's own elapsed-time logging
#   b  a hard power cut (kill -9 of QEMU = pull the card) right after the
#      table write leaves a bootable system that finishes the grow at
#      the next boot (phase-2 fallback)
#   c  a card already grown by hand (the release-notes known issue 7
#      procedure, executed here with host sfdisk + resize2fs) is left alone:
#      no marker, no table change, /home untouched, boot succeeds
#   d  a card with less than 512 MiB of unpartitioned space beyond /home is
#      skipped by the guard (table untouched, /home stays 256 MB)
#   e  (A-150/A-151) a kill INTO THE RESIZE IOCTL on a 64 GiB disk whose /home carries a
#      2000-entry D41-style Journal seed: the next boot mounts /home cleanly,
#      the seed is intact (2000/2000 entry dirs) and the grow completes.
#      Two cuts: +1 s and +5 s after the "growing" console line.
#
# Everything is throwaway: the built image is copied first and never touched.
# Test disks are sparse files truncated past the image end, so the tail is
# unpartitioned space exactly like a real card (K22's 27.9 GiB finding).
# Boot: the D62 virtio-capable variant kernel (LOCALVERSION preserved, per
# the D35 module lesson) with root=PARTUUID=4f4c5043-02 -- the same root=
# mechanism the card's olpc.fth uses -- on -M pc -cpu pentium2 -m 256
# (vxo.sh-proven QEMU settings). Serial goes to a log file; the operator
# pubkey rides the extracted p1 FAT partition so the image's own
# S49sshkeys opens dropbear for the guest-side checks. Scenario e seeds the
# p3 partition host-side with a generated N=2000 variant of
# reports/d41-evidence/harness/d41-seed.py (paths rebased for a /home-rooted
# filesystem) and pre-writes the completion marker via debugfs so boot 1 is a
# no-op; the marker is then removed host-side before the kill runs.
# Results from this harness are VM results, never card results.

set -u
trap 'kill_vm_quiet 2>/dev/null' EXIT   # never leave an orphan QEMU behind on a FAIL path

SBIN=/usr/sbin:/usr/bin:/sbin:/bin
export PATH="$SBIN:$HOME/.local/bin"

BUILT=$HOME/Build/Apps/buildroot/output/sdimage-v02chat/beetx-v02chat-xo1.img
VAR618=$HOME/d62/kernels/var-618.xo1
MCOPY=$HOME/Build/Apps/buildroot/output/xo1-v02chat/host/bin/mcopy
PUBKEY=$HOME/.ssh/id_ed25519.pub
SEED_SRC=$HOME/Build/Apps/xweetx/reports/d41-evidence/harness/d41-seed.py
SCRIPT_OVERRIDE=${D71_SCRIPT_OVERRIDE:-}
WORK=$HOME/d71-vm
PORT=2223
SIZE_A=4
KEEP=0
SCENARIO=${1:-}
shift 2>/dev/null || true

while [ $# -gt 0 ]; do
	case "$1" in
	--size) SIZE_A=$2; shift 2 ;;
	--port) PORT=$2; shift 2 ;;
	--keep) KEEP=1; shift ;;
	*) echo "unknown option $1" >&2; exit 2 ;;
	esac
done

# geometry asserted against the built image before any run (genimage-v02chat.cfg)
P1_START=8192
P1_SECTORS=262144
P2_START=270336
P3_START=3416064
P3_SECTORS=524288          # the genimage 256 MiB fingerprint
IMG_SECTORS=3940352        # built image ends exactly at p3's end
DISK_SIG_LINE="label-id: 0x4f4c5043"

log() { echo "[$(date '+%H:%M:%S')] $*"; }

fail() { log "FAIL: $*"; exit 1; }

need_tools() {
	for t in qemu-system-i386 truncate sfdisk resize2fs dumpe2fs debugfs sha256sum dd ssh awk grep sed python3; do
		command -v "$t" >/dev/null 2>&1 || fail "$t missing on this host"
	done
	[ -x "$MCOPY" ] || fail "mcopy missing: $MCOPY (build the v02chat flavour first)"
	[ -f "$BUILT" ] || fail "built image missing: $BUILT"
	[ -f "$VAR618" ] || fail "variant kernel missing: $VAR618"
	[ -f "$PUBKEY" ] || fail "operator pubkey missing: $PUBKEY"
	[ -f "$SEED_SRC" ] || fail "d41 seeder missing: $SEED_SRC (scenario e)"
}

# ---------- disk assembly ---------------------------------------------------

assemble() { # $1 = size in GiB (or bytes when suffix M), $2 = output file
	local src=$1 out=$2
	[ -f "$out" ] && rm -f "$out"
	cp --sparse=always "$BUILT" "$out" || fail "copy of the built image failed"
	truncate -s "$src" "$out" || fail "truncate to $src failed"
	# the layout below must be exactly what genimage wrote (sfdisk pads its
	# fields right-aligned, so match with flexible spaces)
	sfdisk -d "$out" 2>/dev/null > "$out.sfdisk" || fail "sfdisk -d on $out failed"
	grep -q "$DISK_SIG_LINE" "$out.sfdisk" || fail "disk signature not $DISK_SIG_LINE in $out"
	grep -qE "start=[ ]*$P1_START, size=[ ]*$P1_SECTORS," "$out.sfdisk" || fail "p1 layout changed"
	grep -qE "start=[ ]*$P2_START," "$out.sfdisk" || fail "p2 layout changed"
	grep -qE "start=[ ]*$P3_START, size=[ ]*$P3_SECTORS," "$out.sfdisk" || fail "p3 fingerprint changed"
	sha256sum "$out" > "$out.sha256"
	install_script "$out"
	log "assembled $out ($src): $(grep -c 'start=' "$out.sfdisk") partitions, sig ok"
}

inject_key() { # $1 = disk file: put the operator pubkey on p1 (FAT) via mcopy
	local disk=$1
	local p1=$WORK/p1-extract.img
	dd if="$disk" of="$p1" bs=512 skip=$P1_START count=$P1_SECTORS status=none || fail "extract p1 failed"
	"$MCOPY" -i "$p1" "$PUBKEY" ::sshkeys.pub || fail "mcopy of the pubkey failed"
	dd if="$p1" of="$disk" bs=512 seek=$P1_START conv=notrunc status=none || fail "write p1 back failed"
	rm -f "$p1"
	log "pubkey injected on p1 of $disk (S49sshkeys installs it at boot)"
}

install_script() { # $1 = disk: replace the rootfs copy of S01growhome with $SCRIPT_OVERRIDE (when set)
	local disk=$1
	[ -n "$SCRIPT_OVERRIDE" ] || return 0
	[ -f "$SCRIPT_OVERRIDE" ] || fail "D71_SCRIPT_OVERRIDE not found: $SCRIPT_OVERRIDE"
	sha256sum "$SCRIPT_OVERRIDE" | tee "$WORK/script-override.sha256"
	local p2=$WORK/p2-script-extract.img
	dd if="$disk" of="$p2" bs=512 skip=$P2_START count=$((P3_START - P2_START)) status=none \
		|| fail "extract p2 for script install failed"
	debugfs -w -R "rm /etc/init.d/S01growhome" "$p2" >/dev/null 2>&1 || true
	debugfs -w -R "write $SCRIPT_OVERRIDE /etc/init.d/S01growhome" "$p2" >/dev/null 2>&1 \
		|| fail "script install into p2 failed"
	# debugfs write does NOT carry the exec bit (the inode lands 0664/0644
	# regardless of the source file's mode -- proven 2026-12-20: a 0644
	# override made the guest's rcS say "Permission denied" and the whole
	# suite fail with empty logs); force 0755 and verify by inode.
	debugfs -w -R "sif /etc/init.d/S01growhome mode 0100755" "$p2" >/dev/null 2>&1 \
		|| fail "could not set the exec bit on the installed script"
	local imode
	# stat prints "Inode: N Type: regular Mode: MMMM ..." on ONE line -- find the Mode: token wherever it sits
	imode=$(debugfs -R "stat /etc/init.d/S01growhome" "$p2" 2>/dev/null | awk '{ for (i = 1; i < NF; i++) if ($i == "Mode:") { print $(i + 1); exit } }')
	[ "$imode" = "0755" ] || fail "installed script mode is '$imode', want 0755"
	local want got
	want=$(sha256sum "$SCRIPT_OVERRIDE" | cut -d" " -f1)
	got=$(debugfs -R "cat /etc/init.d/S01growhome" "$p2" 2>/dev/null | sha256sum | cut -d" " -f1)
	[ "$got" = "$want" ] || fail "installed script not byte-identical in p2 (want $want, got $got)"
	dd if="$p2" of="$disk" bs=512 seek=$P2_START conv=notrunc status=none \
		|| fail "write p2 back failed"
	rm -f "$p2"
	log "S01growhome installed into $disk from $SCRIPT_OVERRIDE (host-side override)"
}

# ---------- VM control ------------------------------------------------------

QEMU_PIDFILE=$WORK/qemu.pid
CONSOLE=$WORK/console.log

start_vm() { # $1 = disk file; fresh console log per invocation
	kill_vm_quiet
	CONSOLE=$WORK/console-$(date +%s%N).log
	rm -f "$WORK/qemu-stderr.log"
	qemu-system-i386 -M pc -cpu pentium2 -m 256 -smp 1 -no-reboot \
		-kernel "$VAR618" \
		-append "console=ttyS0,115200 root=PARTUUID=4f4c5043-02 rw rootwait loglevel=4" \
		-drive "file=$1,format=raw,if=virtio" \
		-netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$PORT-:22" \
		-device virtio-net-pci,netdev=n0 \
		-display none -serial "file:$CONSOLE" -monitor none \
		-pidfile "$QEMU_PIDFILE" >>"$WORK/qemu-stderr.log" 2>&1 &
	log "QEMU started (disk=$1, port=$PORT, console=$CONSOLE)"
}

kill_vm_quiet() {
	if [ -f "$QEMU_PIDFILE" ]; then
		kill -9 "$(cat "$QEMU_PIDFILE")" 2>/dev/null
		rm -f "$QEMU_PIDFILE"
	fi
	# make sure nothing lingers on the port
	pkill -9 -f "hostfwd=tcp:127.0.0.1:$PORT-" 2>/dev/null
	return 0
}

wait_serial() { # $1 = pattern, $2 = timeout seconds
	local pat=$1 t=0
	while [ "$t" -lt "$2" ]; do
		grep -q "$pat" "$CONSOLE" 2>/dev/null && return 0
		sleep 2
		t=$((t + 2))
	done
	return 1
}

wait_ssh() { # $1 = timeout seconds
	local t=0
	while [ "$t" -lt "$1" ]; do
		if ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
			-o ConnectTimeout=5 -p "$PORT" root@127.0.0.1 true >/dev/null 2>&1; then
			return 0
		fi
		sleep 5
		t=$((t + 5))
	done
	return 1
}

guest() { # $1 = remote command
	ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
		-o ConnectTimeout=10 -p "$PORT" root@127.0.0.1 "$1" 2>/dev/null
}

table_of() { # $1 = disk file -> normalized partition lines on stdout
	sfdisk -d "$1" 2>/dev/null | awk '/start=/ { gsub(/start=[ ]+/, "start="); gsub(/size=[ ]+/, "size="); sub(/^[^ ]+ :/, "PART"); print }'
}

guest_home_kb() { # -> /home size in 1K blocks (busybox df default)
	guest "df -k /home | tail -1 | awk '{print \$2}'"
}

# ---------- scenarios -------------------------------------------------------

scenario_a() { # $1 = size label (4 or 64)
	local size=$1 tag="a${1}g"
	local disk=$WORK/card-$tag.img
	local art=$WORK/artifacts/$tag
	mkdir -p "$art"
	log "=== scenario $tag: ONE boot grows to the full card ($size GiB disk; A-150) ==="
	assemble "${size}G" "$disk"
	inject_key "$disk"
	table_of "$disk" > "$art/table-pre.txt"

	# ---- boot 1: table write + partx + online ioctl resize ---
	start_vm "$disk"
	wait_ssh 420 || { cp -f "$CONSOLE" "$art/console-boot1.log" 2>/dev/null; fail "$tag boot1: SSH never came up"; }
	guest_home_kb > "$art/home-kb-boot1.txt"
	guest "cat /var/log/growhome.log 2>/dev/null" > "$art/growhome-boot1.log"
	guest "cat /home/.growhome-done 2>/dev/null" > "$art/marker-boot1.txt"
	grep -q "grown in one boot" "$art/growhome-boot1.log" || { cp -f "$CONSOLE" "$art/console-boot1.log"; fail "$tag: the one-boot grow did not complete on boot 1"; }
	grep -q "one boot, no reboot needed" "$art/marker-boot1.txt" || fail "$tag: marker does not record the one-boot grow"
	grep -o "online resize took [0-9]* s" "$art/growhome-boot1.log" > "$art/resize-took.txt" || fail "$tag: no elapsed-time line in the log"
	log "$tag boot1 grow time: $(cat "$art/resize-took.txt")"
	# conservative floor: the grown /home must be far bigger than 256 MB
	# 4 GiB -> ~2.37 GiB home; 64 GiB -> ~62.5 GiB home
	local min_kb
	if [ "$size" = "4" ]; then min_kb=2000000; else min_kb=60000000; fi
	[ "$(cat "$art/home-kb-boot1.txt")" -ge "$min_kb" ] || { fail "$tag: /home did not grow (home-kb=$(cat "$art/home-kb-boot1.txt"), want >= $min_kb)"; }
	table_of "$disk" > "$art/table-boot1.txt"
	grep -qE "size=[ ]*$((size * 2097152 - P3_START))," "$art/table-boot1.txt" \
		|| { fail "$tag: p3 was not grown on disk after boot 1"; }
	head -2 "$art/table-boot1.txt" > "$art/.p12-boot1"
	head -2 "$art/table-pre.txt" > "$art/.p12-pre"
	diff "$art/.p12-boot1" "$art/.p12-pre" >/dev/null 2>&1 \
		|| fail "$tag: a partition other than p3 changed after boot 1"
	log "$tag boot1 ok: /home = $(cat "$art/home-kb-boot1.txt") KiB"
	kill_vm_quiet

	# ---- boot 2: marker -> logged no-op (A-150: "second boot does nothing")
	start_vm "$disk"
	wait_ssh 420 || { cp -f "$CONSOLE" "$art/console-boot2.log" 2>/dev/null; fail "$tag boot2: SSH never came up"; }
	guest "tail -1 /var/log/growhome.log" > "$art/growhome-boot2.log"
	guest_home_kb > "$art/home-kb-boot2.txt"
	grep -q "already grown (marker" "$art/growhome-boot2.log" || { cp -f "$CONSOLE" "$art/console-boot2.log"; fail "$tag: boot 2 did not take the marker no-op path"; }
	[ "$(cat "$art/home-kb-boot2.txt")" = "$(cat "$art/home-kb-boot1.txt")" ] || fail "$tag: /home size changed on boot 2"
	table_of "$disk" > "$art/table-boot2.txt"
	diff "$art/table-boot1.txt" "$art/table-boot2.txt" >/dev/null || fail "$tag: the table changed during boot 2"
	kill_vm_quiet
	cp -f "$CONSOLE" "$art/console-boot2.log" 2>/dev/null
	log "=== scenario $tag PASS ($(cat "$art/resize-took.txt"); /home = $(cat "$art/home-kb-boot2.txt") KiB) ==="
}

scenario_b() {
	local disk=$WORK/card-b.img
	local art=$WORK/artifacts/b
	mkdir -p "$art"
	log "=== scenario b: hard power cut right after the table write (4 GiB disk) ==="
	assemble 4G "$disk"
	inject_key "$disk"
	table_of "$disk" > "$art/table-pre.txt"

	# ---- boot 1: wait until the table write is verified, then cut power ---
	start_vm "$disk"
	wait_serial "table written" 420 || { cp -f "$CONSOLE" "$art/console-boot1.log" 2>/dev/null; fail "b: the table write never completed"; }
	sleep 2
	kill -9 "$(cat "$QEMU_PIDFILE" 2>/dev/null)" 2>/dev/null
	rm -f "$QEMU_PIDFILE"
	log "b: power cut issued right after the table write (QEMU killed -9, no shutdown)"
	table_of "$disk" > "$art/table-after-cut.txt"
	grep -qE "size=$((4 * 2097152 - P3_START))," "$art/table-after-cut.txt" || fail "b: the MBR write did not survive the cut"

	# ---- boot 2: the grow completes ONLINE (phase-2 fallback) -------------
	start_vm "$disk"
	wait_ssh 420 || { cp -f "$CONSOLE" "$art/console-boot2.log" 2>/dev/null; fail "b boot2: the cut-left system did not boot"; }
	guest_home_kb > "$art/home-kb-boot2.txt"
	guest "cat /var/log/growhome.log 2>/dev/null" > "$art/growhome-boot2.log"
	guest "cat /home/.growhome-done 2>/dev/null" > "$art/marker-boot2.txt"
	# normal case: phase 2 finished the grow. Degenerate case (the
	# 4 GiB grow finished before the cut, i.e. within the 2 s window): the
	# filesystem already fills the partition -> "left alone", no marker, but
	# /home is still grown and the system boots. Both are safe states.
	if grep -q "recovery complete" "$art/growhome-boot2.log"; then
		[ -s "$art/marker-boot2.txt" ] || fail "b: recovery ran but the marker is missing"
	elif grep -q "hand-grown card is left alone" "$art/growhome-boot2.log"; then
		log "b: NOTE - the grow finished before the cut landed (degenerate but safe: fs fills partition, left alone, no marker)"
	else
		cp -f "$CONSOLE" "$art/console-boot2.log"
		fail "b: boot 2 neither recovered nor recognised a complete filesystem"
	fi
	[ "$(cat "$art/home-kb-boot2.txt")" -ge 2000000 ] || fail "b: /home did not end up grown (home-kb=$(cat "$art/home-kb-boot2.txt"))"
	kill_vm_quiet
	cp -f "$CONSOLE" "$art/console-boot2.log" 2>/dev/null
	log "=== scenario b PASS (/home = $(cat "$art/home-kb-boot2.txt") KiB) ==="
}

scenario_c() {
	local disk=$WORK/card-c.img
	local art=$WORK/artifacts/c
	local newsec=$((4 * 2097152 - P3_START))
	mkdir -p "$art"
	log "=== scenario c: hand-grown card is left alone (4 GiB disk) ==="
	# grow the disk exactly like the release-notes known issue 7 procedure,
	# with host tools, before the first boot of the new image
	assemble 4G "$disk"
	sfdisk -d "$disk" > "$art/handgrow.orig"
	awk -v st=$P3_START -v sz=$newsec '
		$0 ~ "start= *" st "," && !d { sub(/size=[ ]*[0-9]+/, "size=" sz); d = 1 }
		{ print } END { exit !d }' "$art/handgrow.orig" > "$art/handgrow.new"
	sfdisk --no-reread "$disk" < "$art/handgrow.new" >>"$art/handgrow.log" 2>&1 || fail "c: host sfdisk grow failed"
	dd if="$disk" of="$WORK/c-p3.img" bs=512 skip=$P3_START count=$newsec status=none || fail "c: extract p3 failed"
	resize2fs "$WORK/c-p3.img" >>"$art/handgrow.log" 2>&1 || fail "c: host resize2fs failed"
	dd if="$WORK/c-p3.img" of="$disk" bs=512 seek=$P3_START conv=notrunc status=none || fail "c: write p3 back failed"
	rm -f "$WORK/c-p3.img"
	inject_key "$disk"
	table_of "$disk" > "$art/table-pre.txt"

	start_vm "$disk"
	wait_ssh 420 || { cp -f "$CONSOLE" "$art/console-boot1.log" 2>/dev/null; fail "c: boot failed on a hand-grown card"; }
	guest_home_kb > "$art/home-kb-boot1.txt"
	guest "cat /var/log/growhome.log 2>/dev/null" > "$art/growhome-boot1.log"
	guest "ls -la /home/.growhome-done 2>&1" > "$art/marker-check.txt"
	grep -q "hand-grown card is left alone" "$art/growhome-boot1.log" || { cp -f "$CONSOLE" "$art/console-boot1.log"; fail "c: the script did not recognise the hand-grown card"; }
	grep -q "No such file" "$art/marker-check.txt" || fail "c: the script wrote a marker on a hand-grown card"
	table_of "$disk" > "$art/table-post.txt"
	diff "$art/table-pre.txt" "$art/table-post.txt" >/dev/null || fail "c: the script touched the table of a hand-grown card"
	[ "$(cat "$art/home-kb-boot1.txt")" -ge 2000000 ] || fail "c: the hand-grow itself did not take (home-kb=$(cat "$art/home-kb-boot1.txt"))"
	kill_vm_quiet
	cp -f "$CONSOLE" "$art/console-boot1.log" 2>/dev/null
	log "=== scenario c PASS (/home = $(cat "$art/home-kb-boot1.txt") KiB, untouched by the script) ==="
}

scenario_d() {
	local disk=$WORK/card-d.img
	local art=$WORK/artifacts/d
	mkdir -p "$art"
	log "=== scenario d: card with < 512 MiB tail is skipped (2300 MB total) ==="
	# 2300 MB total -> tail beyond p3 = 4744192 - 3940352 = 803840 sectors = 392 MiB < 512 MiB
	[ -f "$disk" ] && rm -f "$disk"
	cp --sparse=always "$BUILT" "$disk" || fail "d: copy failed"
	truncate -s 2300M "$disk" || fail "d: truncate failed"
	install_script "$disk"
	inject_key "$disk"
	table_of "$disk" > "$art/table-pre.txt"

	start_vm "$disk"
	wait_ssh 420 || { cp -f "$CONSOLE" "$art/console-boot1.log" 2>/dev/null; fail "d: boot failed"; }
	guest "cat /var/log/growhome.log 2>/dev/null" > "$art/growhome-boot1.log"
	guest "df -h /home | tail -1" > "$art/df-boot1.txt"
	grep -q "skip: only" "$art/growhome-boot1.log" || { cp -f "$CONSOLE" "$art/console-boot1.log"; fail "d: the small-tail guard did not fire"; }
	table_of "$disk" > "$art/table-post.txt"
	diff "$art/table-pre.txt" "$art/table-post.txt" >/dev/null || fail "d: the table changed on a skipped card"
	grep -q "size=$P3_SECTORS," "$art/table-post.txt" || fail "d: p3 was grown despite the guard"
	kill_vm_quiet
	cp -f "$CONSOLE" "$art/console-boot1.log" 2>/dev/null
	log "=== scenario d PASS ($(cat "$art/df-boot1.txt")) ==="
}

# ---------- scenario e: kill INTO THE RESIZE IOCTL with a seeded journal ----------

make_seeder() { # -> $WORK/d71-seed2000.py : d41-seed.py rebased for a
	# /home-rooted partition image (paths /olpc/...) with N=2000
	python3 - "$SEED_SRC" "$WORK/d71-seed2000.py" <<'PYEOF'
import sys
src, dst = sys.argv[1], sys.argv[2]
s = open(src).read()
subs = [
    ("N = 200\n", "N = 2000\n"),
    ("DS = '/home/olpc/.sugar/default/datastore'", "DS = '/olpc/.sugar/default/datastore'"),
    ("HOME_DS_PARENT = '/home/olpc/.sugar/default'", "HOME_DS_PARENT = '/olpc/.sugar/default'"),
    ("mkdir('/home/olpc')", "mkdir('/olpc')"),
    ("mkdir('/home/olpc/.sugar')", "mkdir('/olpc/.sugar')"),
    ("DBFS = '/sbin/debugfs'", "DBFS = '/usr/sbin/debugfs'"),
    ("if zc != 20:", "if zc != N // 10:"),
    # the message still says "expect 20" after the check above became N//10 -- fix the text too
    ("titles = %d (expect 20)' % zc)", "titles = %d (expect %d)' % (zc, N // 10))"),
]
for old, new in subs:
    assert old in s, "seeder transformation target missing: %r" % old
    s = s.replace(old, new, 1)
open(dst, 'w').write(s)
print("seeder generated:", dst)
PYEOF
	[ -f "$WORK/d71-seed2000.py" ] || fail "e: seeder generation failed"
}

p3_extract() { # $1 = disk, $2 = out file -> extract the (current) p3 contents
	dd if="$1" of="$2" bs=512 skip=$P3_START count=$P3_SECTORS status=none || fail "e: extract p3 failed"
}

p3_writeback() { # $1 = p3 file, $2 = disk
	dd if="$1" of="$2" bs=512 seek=$P3_START conv=notrunc status=none || fail "e: write p3 back failed"
}

e_verify_boot() { # $1 = tag, $2 = expected completion phrase (recovery complete|grown in one boot)
	local tag=$1 want=$2
	local art=$WORK/artifacts/e
	guest "grep -E ' /home ' /proc/mounts" > "$art/mounts-$tag.txt"
	grep -q " /home " "$art/mounts-$tag.txt" || { cp -f "$CONSOLE" "$art/console-$tag.log" 2>/dev/null; fail "e/$tag: /home did not mount cleanly after the cut"; }
	if ! grep -qi "ext4-fs error\|EXT4-fs warning" "$CONSOLE" 2>/dev/null; then :; else
		cp -f "$CONSOLE" "$art/console-$tag.log"; fail "e/$tag: kernel reported ext4 errors on /home"
	fi
	guest "cat /var/log/growhome.log 2>/dev/null" > "$art/growhome-$tag.log"
	grep -q "$want" "$art/growhome-$tag.log" || { cp -f "$CONSOLE" "$art/console-$tag.log"; fail "e/$tag: the grow did not complete ($want not in the log)"; }
	guest "cat /home/.growhome-done 2>/dev/null" > "$art/marker-$tag.txt"
	[ -s "$art/marker-$tag.txt" ] || fail "e/$tag: completion marker missing"
	guest_home_kb > "$art/home-kb-$tag.txt"
	[ "$(cat "$art/home-kb-$tag.txt")" -ge 60000000 ] || fail "e/$tag: /home did not end up grown (home-kb=$(cat "$art/home-kb-$tag.txt"))"
	# 36-char (uuid) entry dirs only -- see the note in scenario_e (checksums/queue is not an entry)
	guest "find /home/olpc/.sugar/default/datastore -mindepth 2 -maxdepth 2 -type d | awk -F/ 'length(\$NF) == 36' | wc -l" > "$art/seed-count-$tag.txt"
	[ "$(cat "$art/seed-count-$tag.txt")" = "2000" ] || { cp -f "$CONSOLE" "$art/console-$tag.log"; fail "e/$tag: journal seed NOT intact ($(cat "$art/seed-count-$tag.txt")/2000 entry dirs)"; }
	log "e/$tag: /home mounted cleanly, grow completed ($want), seed intact 2000/2000, /home = $(cat "$art/home-kb-$tag.txt") KiB"
}

scenario_e() {
	local disk=$WORK/card-e.img
	local p3e=$WORK/e-p3.img
	local art=$WORK/artifacts/e
	mkdir -p "$art"
	log "=== scenario e: kill into the resize ioctl, 2000-entry journal seed (64 GiB; A-150/A-151) ==="
	assemble 64G "$disk"

	# --- seed /home (p3) host-side: 2000 D41-style journal entries ---
	make_seeder
	p3_extract "$disk" "$p3e"
	python3 "$WORK/d71-seed2000.py" "$p3e" || fail "e: seeding failed"
	# pre-write the completion marker so boot 1 is a logged no-op (the seed
	# must exist BEFORE the cut, and the cut must land DURING a grow)
	echo "pre-seeded marker for D71 scenario e (removed before the kill runs)" > "$WORK/e-marker.txt"
	debugfs -w -R "write $WORK/e-marker.txt /.growhome-done" "$p3e" >/dev/null 2>&1 || fail "e: marker write failed"
	[ "$(debugfs -R "cat /.growhome-done" "$p3e" 2>/dev/null | sha256sum | cut -d" " -f1)" = "$(sha256sum "$WORK/e-marker.txt" | cut -d" " -f1)" ] \
		|| fail "e: marker not visible in p3"
	p3_writeback "$p3e" "$disk"
	inject_key "$disk"
	table_of "$disk" > "$art/table-pre.txt"

	# --- boot 1: marker suppresses the grow; verify the seed lives in the guest
	start_vm "$disk"
	wait_ssh 420 || { cp -f "$CONSOLE" "$art/console-boot1-seed.log" 2>/dev/null; fail "e: boot 1 (seeded, marked) failed"; }
	guest "cat /var/log/growhome.log 2>/dev/null" > "$art/growhome-boot1-seed.log"
	grep -q "already grown (marker" "$art/growhome-boot1-seed.log" || { cp -f "$CONSOLE" "$art/console-boot1-seed.log"; fail "e: boot 1 did not take the marker no-op path (the grow would race the seed check)"; }
	# count ONLY 36-char (uuid) entry dirs -- the seed also creates
	# datastore/checksums/queue, which a bare -mindepth 2 -maxdepth 2 count
	# picks up as a phantom 2001st "entry" (run 6 proved it); the seeder's
	# own verify uses the same 36-char semantics.
	SC=$(guest "find /home/olpc/.sugar/default/datastore -mindepth 2 -maxdepth 2 -type d | awk -F/ 'length(\$NF) == 36' | wc -l")
	[ "$SC" = "2000" ] || fail "e: seed count wrong before the cut ($SC/2000)"
	log "e: boot 1 ok - grow suppressed by the pre-written marker, seed 2000/2000 visible in the guest"
	kill_vm_quiet
	# snapshot the seeded+marked state (run-2 restores from it)
	cp --sparse=always "$disk" "$WORK/e-disk-seeded-marked.img" || fail "e: snapshot failed"

	# --- unmark host-side (extract p3, rm the marker, write back) ---
	unmark() {
		p3_extract "$disk" "$p3e" || fail "e: unmark extract failed"
		debugfs -w -R "rm /.growhome-done" "$p3e" >/dev/null 2>&1 || fail "e: marker removal failed"
		[ "$(debugfs -R "cat /.growhome-done" "$p3e" 2>/dev/null | sha256sum | cut -d" " -f1)" != "$(sha256sum "$WORK/e-marker.txt" | cut -d" " -f1)" ] \
			|| fail "e: marker still present after rm"
		p3_writeback "$p3e" "$disk"
	}
	unmark

	# --- run-1: cut +1 s after the grow starts ---
	start_vm "$disk"
	wait_serial "growing" 420 || { cp -f "$CONSOLE" "$art/console-r1-cut.log" 2>/dev/null; fail "e/run-1: the grow never started"; }
	R1_LINE_TS=$(date +%s)
	sleep 1
	kill -9 "$(cat "$QEMU_PIDFILE" 2>/dev/null)" 2>/dev/null
	rm -f "$QEMU_PIDFILE"
	log "e/run-1: power cut +1 s after the 'growing' line (wait_serial polls at 2 s, so the real offset is +1..+3 s)"
	start_vm "$disk"
	wait_ssh 420 || { cp -f "$CONSOLE" "$art/console-r1-recovery.log" 2>/dev/null; fail "e/run-1: the cut-left system did not boot"; }
	e_verify_boot r1-recovery "recovery complete"
	grep -q "phase 2:" "$art/growhome-r1-recovery.log" && log "e/run-1: the cut landed mid-resize (phase 2 recovery ran)" || log "e/run-1: NOTE - the grow finished before the cut (see resize-took in the log)"
	kill_vm_quiet

	# --- run-2: restore the seeded+marked snapshot, unmark, cut +5 s ---
	cp --sparse=always "$WORK/e-disk-seeded-marked.img" "$disk" || fail "e/run-2: restore failed"
	p3_extract "$disk" "$p3e"
	debugfs -w -R "rm /.growhome-done" "$p3e" >/dev/null 2>&1 || fail "e/run-2: marker removal failed"
	p3_writeback "$p3e" "$disk"
	start_vm "$disk"
	wait_serial "growing" 420 || { cp -f "$CONSOLE" "$art/console-r2-cut.log" 2>/dev/null; fail "e/run-2: the grow never started"; }
	sleep 5
	kill -9 "$(cat "$QEMU_PIDFILE" 2>/dev/null)" 2>/dev/null
	rm -f "$QEMU_PIDFILE"
	log "e/run-2: power cut +5 s after the 'growing' line"
	start_vm "$disk"
	wait_ssh 420 || { cp -f "$CONSOLE" "$art/console-r2-recovery.log" 2>/dev/null; fail "e/run-2: the cut-left system did not boot"; }
	e_verify_boot r2-recovery "recovery complete"
	kill_vm_quiet
	cp -f "$CONSOLE" "$art/console-r2-recovery.log" 2>/dev/null
	rm -f "$WORK/e-disk-seeded-marked.img" "$p3e" "$WORK/e-marker.txt"
	log "=== scenario e PASS (both cuts: clean mount, seed 2000/2000, grow completed) ==="
}

# ---------- main ------------------------------------------------------------

mkdir -p "$WORK/artifacts"
need_tools

# one assertion up front: the built image carries the expected geometry
sfdisk -d "$BUILT" 2>/dev/null | awk '/start=/ { gsub(/start=[ ]+/, "start="); gsub(/size=[ ]+/, "size="); sub(/^[^ ]+ :/, "PART"); print }' > "$WORK/artifacts/built-table.txt"
grep -q "start=$P3_START," "$WORK/artifacts/built-table.txt" || fail "the built image's p3 does not start at sector $P3_START - update the harness geometry"

case "$SCENARIO" in
a-grow-once) scenario_a "$SIZE_A" ;;
b-powercut) scenario_b ;;
c-handgrown) scenario_c ;;
d-smalltail) scenario_d ;;
e-kill-resize) scenario_e ;;
all)
	scenario_a "$SIZE_A"
	[ "$SIZE_A" = "64" ] || scenario_a 64
	scenario_b
	scenario_c
	scenario_d
	scenario_e
	log "=== ALL SCENARIOS PASS ==="
	;;
*) echo "usage: $0 <a-grow-once|b-powercut|c-handgrown|d-smalltail|e-kill-resize|all> [--size 4|64] [--port N] [--keep]" >&2; exit 2 ;;
esac

kill_vm_quiet
if [ "$KEEP" -eq 0 ]; then
	rm -f "$WORK"/card-*.img "$WORK"/card-*.sha256 "$WORK"/e-p3.img 2>/dev/null
fi
log "artifacts in $WORK/artifacts/"
exit 0