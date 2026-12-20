#!/bin/sh
# d71-vm-harness.sh - D71 (TASKS.md row, A-149): VM proof of the first-boot
# /home auto-grow (S01growhome) on QEMU test disks. Runs on smarty.
#
# usage: d71-vm-harness.sh <scenario> [options]
#   scenario: a-grow-once | b-powercut | c-handgrown | d-smalltail | all
#   --size 4|64      disk size in GiB for scenario a (default 4; 64 also run by "all")
#   --port N         SSH hostfwd port (default 2223)
#   --keep           keep the work dir (test disks + artifacts) after the run
#
# What this proves (per the D71 task text):
#   a  a 4 GiB and a 64 GiB test disk grow /home exactly once and survive a
#      reboot (phase 1 writes the MBR on boot 1; phase 2 resizes on boot 2;
#      boot 3 is a logged no-op)
#   b  a hard power cut (kill -9 of QEMU = pull the card) right after phase 1
#      leaves a bootable system that completes the grow at the next boot
#   c  a card already grown by hand (the release-notes known issue 7
#      procedure, executed here with host sfdisk + resize2fs) is left alone:
#      no marker, no table change, /home untouched, boot succeeds
#   d  a card with less than 512 MiB of unpartitioned space beyond /home is
#      skipped by the guard (table untouched, /home stays 256 MB)
#
# Everything is throwaway: the built image is copied first and never touched.
# Test disks are sparse files truncated past the image end, so the tail is
# unpartitioned space exactly like a real card (K22's 27.9 GiB finding).
# Boot: the D62 virtio-capable variant kernel (LOCALVERSION preserved, per
# the D35 module lesson) with root=PARTUUID=4f4c5043-02 -- the same root=
# mechanism the card's olpc.fth uses -- on -M pc -cpu pentium2 -m 256
# (vxo.sh-proven QEMU settings). Serial goes to a log file; the operator
# pubkey rides the extracted p1 FAT partition so the image's own
# S49sshkeys opens dropbear for the guest-side checks.
# Results from this harness are VM results, never card results.

set -u
trap 'kill_vm_quiet 2>/dev/null' EXIT   # never leave an orphan QEMU behind on a FAIL path

SBIN=/usr/sbin:/usr/bin:/sbin:/bin
export PATH="$SBIN:$HOME/.local/bin"

BUILT=$HOME/Build/Apps/buildroot/output/sdimage-v02chat/beetx-v02chat-xo1.img
VAR618=$HOME/d62/kernels/var-618.xo1
MCOPY=$HOME/Build/Apps/buildroot/output/xo1-v02chat/host/bin/mcopy
PUBKEY=$HOME/.ssh/id_ed25519.pub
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
	for t in qemu-system-i386 truncate sfdisk resize2fs dumpe2fs sha256sum dd ssh ssh-keyscan awk grep sed; do
		command -v "$t" >/dev/null 2>&1 || fail "$t missing on this host"
	done
	[ -x "$MCOPY" ] || fail "mcopy missing: $MCOPY (build the v02chat flavour first)"
	[ -f "$BUILT" ] || fail "built image missing: $BUILT"
	[ -f "$VAR618" ] || fail "variant kernel missing: $VAR618"
	[ -f "$PUBKEY" ] || fail "operator pubkey missing: $PUBKEY"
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

# ---------- scenarios -------------------------------------------------------

scenario_a() { # $1 = size label (4 or 64)
	local size=$1 tag="a${1}g"
	local disk=$WORK/card-$tag.img
	local art=$WORK/artifacts/$tag
	mkdir -p "$art"
	log "=== scenario $tag: grow once, survive reboots ($size GiB disk) ==="
	assemble "${size}G" "$disk"
	inject_key "$disk"
	table_of "$disk" > "$art/table-pre.txt"

	# ---- boot 1: phase 1 (write the MBR entry) -------------------------
	start_vm "$disk"
	wait_ssh 420 || { cp -f "$CONSOLE" "$art/console-boot1.log" 2>/dev/null; fail "$tag boot1: SSH never came up"; }
	guest "df -h /home | tail -1" > "$art/df-boot1.txt"
	guest "cat /var/log/growhome.log 2>/dev/null" > "$art/growhome-boot1.log"
	grep -q "phase 1 done" "$art/growhome-boot1.log" || { cp -f "$CONSOLE" "$art/console-boot1.log"; fail "$tag: phase 1 did not run on boot 1"; }
	table_of "$disk" > "$art/table-boot1.txt"
	grep -qE "size=[ ]*$((size * 2097152 - P3_START))," "$art/table-boot1.txt" \
		|| { fail "$tag: p3 was not grown on disk after boot 1"; }
	# p1/p2 lines must be untouched
	head -2 "$art/table-boot1.txt" > "$art/.p12-boot1"
	head -2 "$art/table-pre.txt" > "$art/.p12-pre"
	diff "$art/.p12-boot1" "$art/.p12-pre" >/dev/null 2>&1 \
		|| fail "$tag: a partition other than p3 changed after boot 1"
	log "$tag boot1 ok: $(cat "$art/df-boot1.txt")"
	kill_vm_quiet

	# ---- boot 2: phase 2 (resize the filesystem) ------------------------
	start_vm "$disk"
	wait_ssh 420 || { cp -f "$CONSOLE" "$art/console-boot2.log" 2>/dev/null; fail "$tag boot2: SSH never came up"; }
	guest "df -h /home | tail -1" > "$art/df-boot2.txt"
	guest "cat /home/.growhome-done 2>/dev/null" > "$art/marker-boot2.txt"
	guest "cat /var/log/growhome.log 2>/dev/null" > "$art/growhome-boot2.log"
	grep -q "phase 2 done" "$art/growhome-boot2.log" || { cp -f "$CONSOLE" "$art/console-boot2.log"; fail "$tag: phase 2 did not complete on boot 2"; }
	grep -q "phase 1 done" "$art/growhome-boot2.log" || fail "$tag: boot 1's log line did not survive (the /var/log persistence assumption is wrong!)"
	[ -s "$art/marker-boot2.txt" ] || fail "$tag: completion marker missing after boot 2"
	table_of "$disk" > "$art/table-boot2.txt"
	diff "$art/table-boot1.txt" "$art/table-boot2.txt" >/dev/null || fail "$tag: the table changed during boot 2 (phase 2 must not touch it)"
	log "$tag boot2 ok: $(cat "$art/df-boot2.txt")"
	kill_vm_quiet

	# ---- boot 3: marker -> logged no-op ----------------------------------
	start_vm "$disk"
	wait_ssh 420 || { cp -f "$CONSOLE" "$art/console-boot3.log" 2>/dev/null; fail "$tag boot3: SSH never came up"; }
	guest "df -h /home | tail -1" > "$art/df-boot3.txt"
	guest "tail -1 /var/log/growhome.log" > "$art/growhome-boot3.log"
	grep -q "already grown" "$art/growhome-boot3.log" || fail "$tag: boot 3 did not take the marker fast path"
	diff "$art/df-boot2.txt" "$art/df-boot3.txt" >/dev/null || fail "$tag: /home size changed on boot 3"
	kill_vm_quiet
	cp -f "$CONSOLE" "$art/console-boot3.log" 2>/dev/null
	log "=== scenario $tag PASS ==="
}

scenario_b() {
	local disk=$WORK/card-b.img
	local art=$WORK/artifacts/b
	mkdir -p "$art"
	log "=== scenario b: hard power cut right after phase 1 (4 GiB disk) ==="
	assemble 4G "$disk"
	inject_key "$disk"
	table_of "$disk" > "$art/table-pre.txt"

	# ---- boot 1: wait until phase 1 is on the card, then cut power -------
	start_vm "$disk"
	wait_serial "phase 1 done" 420 || { cp -f "$CONSOLE" "$art/console-boot1.log" 2>/dev/null; fail "b: phase 1 never ran"; }
	sleep 2
	kill -9 "$(cat "$QEMU_PIDFILE" 2>/dev/null)" 2>/dev/null
	rm -f "$QEMU_PIDFILE"
	log "b: power cut issued right after phase 1 (QEMU killed -9, no shutdown)"
	table_of "$disk" > "$art/table-after-cut.txt"
	grep -qE "size=$((4 * 2097152 - P3_START))," "$art/table-after-cut.txt" || fail "b: the MBR write did not survive the cut"

	# ---- boot 2: the grow completes ---------------------------------------
	start_vm "$disk"
	wait_ssh 420 || { cp -f "$CONSOLE" "$art/console-boot2.log" 2>/dev/null; fail "b boot2: the cut-left system did not boot"; }
	guest "df -h /home | tail -1" > "$art/df-boot2.txt"
	guest "cat /home/.growhome-done 2>/dev/null" > "$art/marker-boot2.txt"
	guest "cat /var/log/growhome.log 2>/dev/null" > "$art/growhome-boot2.log"
	grep -q "phase 2 done" "$art/growhome-boot2.log" || { cp -f "$CONSOLE" "$art/console-boot2.log"; fail "b: the grow did not complete after the cut"; }
	[ -s "$art/marker-boot2.txt" ] || fail "b: marker missing after the cut recovery"
	kill_vm_quiet
	cp -f "$CONSOLE" "$art/console-boot2.log" 2>/dev/null
	log "=== scenario b PASS ($(cat "$art/df-boot2.txt")) ==="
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
	guest "df -h /home | tail -1" > "$art/df-boot1.txt"
	guest "cat /var/log/growhome.log 2>/dev/null" > "$art/growhome-boot1.log"
	guest "ls -la /home/.growhome-done 2>&1" > "$art/marker-check.txt"
	grep -q "hand-grown card is left alone" "$art/growhome-boot1.log" || { cp -f "$CONSOLE" "$art/console-boot1.log"; fail "c: the script did not recognise the hand-grown card"; }
	grep -q "No such file" "$art/marker-check.txt" || fail "c: the script wrote a marker on a hand-grown card"
	table_of "$disk" > "$art/table-post.txt"
	diff "$art/table-pre.txt" "$art/table-post.txt" >/dev/null || fail "c: the script touched the table of a hand-grown card"
	kill_vm_quiet
	cp -f "$CONSOLE" "$art/console-boot1.log" 2>/dev/null
	log "=== scenario c PASS ($(cat "$art/df-boot1.txt")) ==="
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
	inject_key "$disk"
	table_of "$disk" > "$art/table-pre.txt"

	start_vm "$disk"
	wait_ssh 420 || { cp -f "$CONSOLE" "$art/console-boot1.log" 2>/dev/null; fail "d: boot failed"; }
	guest "df -h /home | tail -1" > "$art/df-boot1.txt"
	guest "cat /var/log/growhome.log 2>/dev/null" > "$art/growhome-boot1.log"
	grep -q "skip: only" "$art/growhome-boot1.log" || { cp -f "$CONSOLE" "$art/console-boot1.log"; fail "d: the small-tail guard did not fire"; }
	table_of "$disk" > "$art/table-post.txt"
	diff "$art/table-pre.txt" "$art/table-post.txt" >/dev/null || fail "d: the table changed on a skipped card"
	grep -q "size=$P3_SECTORS," "$art/table-post.txt" || fail "d: p3 was grown despite the guard"
	kill_vm_quiet
	cp -f "$CONSOLE" "$art/console-boot1.log" 2>/dev/null
	log "=== scenario d PASS ($(cat "$art/df-boot1.txt")) ==="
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
all)
	scenario_a "$SIZE_A"
	[ "$SIZE_A" = "64" ] || scenario_a 64
	scenario_b
	scenario_c
	scenario_d
	log "=== ALL SCENARIOS PASS ==="
	;;
*) echo "usage: $0 <a-grow-once|b-powercut|c-handgrown|d-smalltail|all> [--size 4|64] [--port N] [--keep]" >&2; exit 2 ;;
esac

kill_vm_quiet
if [ "$KEEP" -eq 0 ]; then
	rm -f "$WORK"/card-*.img "$WORK"/card-*.sha256 2>/dev/null
fi
log "artifacts in $WORK/artifacts/"
exit 0