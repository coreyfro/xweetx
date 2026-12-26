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
#   D71_KERNEL           path to the kernel image to boot (default: the D62
#                        6.18.68 variant kernel). A-152 §2 runs the same
#                        trials on the 7.3.9 variant with this knob.
#
# What this proves (D71 task text + A-150):
#   a  a 4 GiB and a 64 GiB test disk grow /home to the full card IN ONE BOOT
#      (sfdisk table write -> partx --update -> EXT4_IOC_RESIZE_FS issued on
#      the mount point via python3, A-151: fully online, /home never unmounted)
#      and the second boot is a logged no-op; the grow duration is
#      captured from the script's own elapsed-time logging
#   b  a hard power cut (kill -9 of QEMU = pull the card) right after the
#      table write leaves a bootable system with /home mounted; under A-152
#      the cut may land after the started marker, in which case no boot ever
#      retries the ioctl (/home stays part-grown -- the goal state)
#   c  a card already grown by hand (the release-notes known issue 7
#      procedure, executed here with host sfdisk + resize2fs) is left alone:
#      no marker, no table change, /home untouched, boot succeeds
#   d  a card with less than 512 MiB of unpartitioned space beyond /home is
#      skipped by the guard (table untouched, /home stays 256 MB)
#   e  (A-150/A-151, re-specified by A-152 §1) kills INTO THE RESIZE IOCTL
#      (+1 s and +5 s after the "growing" console line) on a 64 GiB disk
#      whose /home carries a 2000-entry D41-style Journal seed, then THREE
#      boots after each cut. Every recovery boot must: come up, mount /home,
#      keep the seed 2000/2000, log "grow interrupted; /home stays at its
#      current size; grow it by hand (release notes)" (the A-152 started-
#      marker gate), never retry the ioctl (no completion marker, at most
#      one "growing" line in the accumulated log), and show NO kernel oops
#      (the 6.18.68 ext4_resize_fs -> ext4_bg_num_gdb crash A-152 rules on).
#      If a cut lands after the grow already finished, that boot is recorded
#      as degenerate-but-safe (full /home, marker present) instead.
#   f  (A-152 §2) oops-rate MEASUREMENT, not a proof: runs the ORIGINAL v6
#      retry path (no started marker, no gate) for D71_TRIALS trials (default
#      10) on the kernel named by D71_KERNEL -- cut +1 s into the 64 GiB
#      grow, one retry boot per trial, verdict from the console (oops /
#      clean-resume / inconclusive). Results: artifacts/f/summary.txt.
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
# workshop/reports/d41-evidence/harness/d41-seed.py (paths rebased for a /home-rooted
# filesystem); the first boot is the grow attempt itself (A-152: no marker
# pre-write -- the cut must land during a REAL grow).
# Results from this harness are VM results, never card results.

set -u
[ ! -x "$HOME/qemu-fixed/bin/qemu-system-i386" ] || PATH="$HOME/qemu-fixed/bin:$PATH"   # N74: the system QEMU damages guest memory
trap 'kill_vm_quiet 2>/dev/null' EXIT   # never leave an orphan QEMU behind on a FAIL path

SBIN=/usr/sbin:/usr/bin:/sbin:/bin
export PATH="$SBIN:$HOME/.local/bin"

BUILT=$HOME/Build/Apps/buildroot/output/sdimage-v02chat/beetx-v02chat-xo1.img
# D71_KERNEL override (A-152 §2: the same trials on the 7.3.9 variant kernel)
VAR618=${D71_KERNEL:-$HOME/d62/kernels/var-618.xo1}
# D72 (A-157 sub-step 2) ADDITIVE knobs for the x86_64 leg -- the defaults
# reproduce the D71 command line byte-for-byte (pentium2 / 256 MB / i386).
QEMU_BIN=${D71_QEMU:-qemu-system-i386}
QEMU_CPU=${D71_CPU:-pentium2}
QEMU_MEM=${D71_MEM:-256}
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
	for t in "$QEMU_BIN" truncate sfdisk resize2fs dumpe2fs debugfs sha256sum dd ssh awk grep sed python3; do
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
	"$QEMU_BIN" -M pc -cpu "$QEMU_CPU" -m "$QEMU_MEM" -smp 1 -no-reboot \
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

# ---------- A-152 oops detection ---------------------------------------------
# The crash A-152 rules on: "Fatal exception in interrupt" with EIP in
# ext4_bg_num_gdb (workshop/reports/d71-evidence-2026-12-20/). Any of these patterns
# on a console or in a guest dmesg fails the scenario.
OOPS_PAT="Oops|panic|Call Trace|RIP: |general protection fault|Fatal exception|kernel BUG"

oops_console() { # $1 = console log file, $2 = label
	if grep -Eq "$OOPS_PAT" "$1" 2>/dev/null; then
		fail "A-152 violation: kernel oops/panic pattern in $2 ($1)"
	fi
	return 0
}

oops_dmesg() { # $1 = label: fail if the guest's dmesg shows a kernel crash
	local n
	n=$(guest "dmesg 2>/dev/null | grep -Ec '$OOPS_PAT'")
	[ "$n" = "0" ] || fail "A-152 violation: $1 guest dmesg has ${n:-?} crash line(s)"
	return 0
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
	local HK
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
	cp -f "$CONSOLE" "$art/console-boot1-cut.log" 2>/dev/null
	oops_console "$art/console-boot1-cut.log" "b/boot1"
	log "b: power cut issued right after the table write (QEMU killed -9, no shutdown)"
	table_of "$disk" > "$art/table-after-cut.txt"
	grep -qE "size=$((4 * 2097152 - P3_START))," "$art/table-after-cut.txt" || fail "b: the MBR write did not survive the cut"

	# ---- boot 2: classify the A-152 outcome -------------------------------
	start_vm "$disk"
	wait_ssh 420 || { cp -f "$CONSOLE" "$art/console-boot2.log" 2>/dev/null; fail "b boot2: the cut-left system did not boot (panic?)"; }
	oops_dmesg "b/boot2"
	guest "grep -E ' /home ' /proc/mounts" > "$art/mounts-boot2.txt"
	grep -q " /home " "$art/mounts-boot2.txt" || { cp -f "$CONSOLE" "$art/console-boot2.log"; fail "b: /home did not mount on the cut-left system"; }
	guest_home_kb > "$art/home-kb-boot2.txt"
	guest "cat /var/log/growhome.log 2>/dev/null" > "$art/growhome-boot2.log"
	guest "cat /home/.growhome-done 2>/dev/null" > "$art/marker-boot2.txt"
	# A-152 safe outcomes:
	#  - "grow interrupted": the cut landed AFTER the started marker went
	#    down; no boot ever retries the ioctl; /home stays part-grown. THE
	#    GOAL STATE (the retry is what oopsed 6.18.68).
	#  - "recovery complete": the cut landed BEFORE the marker; boot 2's
	#    phase-2 ioctl was the card's one attempt and it finished.
	#  - "hand-grown card is left alone" / "already grown" / "nothing to
	#    do": the grow finished before the cut landed (degenerate but safe).
	if grep -qF "grow interrupted" "$art/growhome-boot2.log"; then
		[ -s "$art/marker-boot2.txt" ] && fail "b: completion marker despite the interrupted grow"
		log "b: A-152 gate held - cut landed after the started marker; no retry; /home stays at $(cat "$art/home-kb-boot2.txt") KiB (part-grown, working)"
	elif grep -q "recovery complete" "$art/growhome-boot2.log"; then
		[ -s "$art/marker-boot2.txt" ] || fail "b: recovery ran but the marker is missing"
	elif grep -qE "hand-grown card is left alone|already grown|nothing to do" "$art/growhome-boot2.log"; then
		log "b: NOTE - the grow finished before the cut landed (degenerate but safe)"
	else
		cp -f "$CONSOLE" "$art/console-boot2.log"
		fail "b: boot 2 produced no recognised A-152 safe outcome"
	fi
	HK=$(cat "$art/home-kb-boot2.txt")
	[ "$HK" -ge 200000 ] || fail "b: /home not usable (home-kb=$HK)"
	kill_vm_quiet
	cp -f "$CONSOLE" "$art/console-boot2.log" 2>/dev/null
	log "=== scenario b PASS (/home = $HK KiB) ==="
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

e_verify_interrupted() { # $1 = tag: the A-152 interrupted state (a recovery boot)
	local tag=$1
	local art=$WORK/artifacts/e
	local hk GROWS
	guest "grep -E ' /home ' /proc/mounts" > "$art/mounts-$tag.txt"
	grep -q " /home " "$art/mounts-$tag.txt" || { cp -f "$CONSOLE" "$art/console-$tag.log" 2>/dev/null; fail "e/$tag: /home did not mount after the cut"; }
	if ! grep -qi "ext4-fs error\|EXT4-fs warning" "$CONSOLE" 2>/dev/null; then :; else
		cp -f "$CONSOLE" "$art/console-$tag.log"; fail "e/$tag: kernel reported ext4 errors on /home"
	fi
	oops_console "$CONSOLE" "e/$tag"
	oops_dmesg "e/$tag"
	guest "cat /var/log/growhome.log 2>/dev/null" > "$art/growhome-$tag.log"
	grep -qF "grow interrupted; /home stays at its current size; grow it by hand (release notes)" "$art/growhome-$tag.log" \
		|| { cp -f "$CONSOLE" "$art/console-$tag.log"; fail "e/$tag: the A-152 interrupted line is missing from the log"; }
	# no retry on this boot: the completion marker must be absent, and the
	# accumulated log may carry at most ONE "growing ... online" line (the
	# cut boot's; a recovery boot that retried the ioctl would add another)
	guest "cat /home/.growhome-done 2>/dev/null" > "$art/marker-$tag.txt"
	[ -s "$art/marker-$tag.txt" ] && { cp -f "$CONSOLE" "$art/console-$tag.log" 2>/dev/null; fail "e/$tag: completion marker exists although the grow was interrupted"; }
	GROWS=$(grep -c " growing .*online" "$art/growhome-$tag.log" 2>/dev/null)
	[ "${GROWS:-0}" -le 1 ] || fail "e/$tag: the resize ioctl was attempted more than once ($GROWS 'growing' lines in the log)"
	# the started marker must be on the ROOTFS (the gate fired for the right reason)
	guest "ls -la /var/lib/growhome/started 2>/dev/null" > "$art/started-$tag.txt"
	grep -q "started" "$art/started-$tag.txt" || { cp -f "$CONSOLE" "$art/console-$tag.log" 2>/dev/null; fail "e/$tag: the A-152 started marker is missing on the rootfs"; }
	# the seed: 36-char (uuid) entry dirs only -- the seeder also creates
	# datastore/checksums/queue, which a bare count picks up as a phantom 2001st
	guest "find /home/olpc/.sugar/default/datastore -mindepth 2 -maxdepth 2 -type d | awk -F/ 'length(\$NF) == 36' | wc -l" > "$art/seed-count-$tag.txt"
	[ "$(cat "$art/seed-count-$tag.txt")" = "2000" ] || { cp -f "$CONSOLE" "$art/console-$tag.log"; fail "e/$tag: journal seed NOT intact ($(cat "$art/seed-count-$tag.txt")/2000 entry dirs)"; }
	guest_home_kb > "$art/home-kb-$tag.txt"
	hk=$(cat "$art/home-kb-$tag.txt")
	[ "$hk" -ge 200000 ] || fail "e/$tag: /home not usable after the cut (home-kb=$hk)"
	log "e/$tag: INTERRUPTED STATE PROVEN - /home mounted at $hk KiB, seed 2000/2000, A-152 line logged, no retry, no oops"
}

e_verify_complete() { # $1 = tag: the grow finished BEFORE the cut landed (degenerate but safe)
	local tag=$1
	local art=$WORK/artifacts/e
	guest "grep -E ' /home ' /proc/mounts" > "$art/mounts-$tag.txt"
	grep -q " /home " "$art/mounts-$tag.txt" || { cp -f "$CONSOLE" "$art/console-$tag.log" 2>/dev/null; fail "e/$tag: /home did not mount"; }
	if ! grep -qi "ext4-fs error\|EXT4-fs warning" "$CONSOLE" 2>/dev/null; then :; else
		cp -f "$CONSOLE" "$art/console-$tag.log"; fail "e/$tag: kernel reported ext4 errors on /home"
	fi
	oops_console "$CONSOLE" "e/$tag"
	oops_dmesg "e/$tag"
	guest "cat /var/log/growhome.log 2>/dev/null" > "$art/growhome-$tag.log"
	guest "cat /home/.growhome-done 2>/dev/null" > "$art/marker-$tag.txt"
	# The completion marker may legitimately be MISSING when the cut landed
	# just after the ioctl returned but before the marker write reached disk
	# (only the A-152 STARTED marker is synced; the completion marker is not).
	# The started marker then keeps every later boot off the ioctl forever, so
	# the state is still safe: accept marker-present OR a logged no-op path.
	if [ ! -s "$art/marker-$tag.txt" ]; then
		grep -qE "nothing to do|left alone|already grown" "$art/growhome-$tag.log" \
			|| { cp -f "$CONSOLE" "$art/console-$tag.log"; fail "e/$tag: neither the completion marker nor a logged no-op path"; }
		log "e/$tag: NOTE - the completion marker was lost to the cut (written after the grow, not synced); the started marker keeps the card off the ioctl; the logged no-op path confirms safety"
	fi
	# the A-152 started marker must be present (it was synced before the ioctl)
	guest "ls -la /var/lib/growhome/started 2>/dev/null" > "$art/started-$tag.txt"
	grep -q "started" "$art/started-$tag.txt" || { cp -f "$CONSOLE" "$art/console-$tag.log" 2>/dev/null; fail "e/$tag: the A-152 started marker is missing"; }
	guest_home_kb > "$art/home-kb-$tag.txt"
	[ "$(cat "$art/home-kb-$tag.txt")" -ge 60000000 ] || fail "e/$tag: /home did not end up grown (home-kb=$(cat "$art/home-kb-$tag.txt"))"
	guest "find /home/olpc/.sugar/default/datastore -mindepth 2 -maxdepth 2 -type d | awk -F/ 'length(\$NF) == 36' | wc -l" > "$art/seed-count-$tag.txt"
	[ "$(cat "$art/seed-count-$tag.txt")" = "2000" ] || { cp -f "$CONSOLE" "$art/console-$tag.log"; fail "e/$tag: journal seed NOT intact ($(cat "$art/seed-count-$tag.txt")/2000)"; }
	log "e/$tag: DEGENERATE-BUT-SAFE - the grow finished before the cut landed (/home full); seed 2000/2000, no oops"
}

scenario_e() {
	local disk=$WORK/card-e.img
	local p3e=$WORK/e-p3.img
	local art=$WORK/artifacts/e
	local snap=$WORK/e-disk-seeded.img
	mkdir -p "$art"
	log "=== scenario e (A-152 §1): cuts +1 s / +5 s into the resize ioctl, THREE boots each; the started-marker gate must refuse every retry ==="
	assemble 64G "$disk"

	# --- seed /home (p3) host-side: 2000 D41-style journal entries ---
	make_seeder
	p3_extract "$disk" "$p3e"
	python3 "$WORK/d71-seed2000.py" "$p3e" || fail "e: seeding failed"
	p3_writeback "$p3e" "$disk"
	inject_key "$disk"
	table_of "$disk" > "$art/table-pre.txt"
	cp --sparse=always "$disk" "$snap" || fail "e: snapshot failed"
	log "e: seeded disk ready (2000 entries; the first boot IS the grow attempt -- A-152)"

	e_cut_and_boot() { # $1 = cut seconds, $2 = run tag, $3 = require interrupted (1/0)
		local cutsec=$1 rt=$2 require=$3 b tag
		start_vm "$disk"
		wait_serial "growing" 420 || { cp -f "$CONSOLE" "$art/console-$rt-cut.log"; fail "e/$rt: the grow never started"; }
		sleep "$cutsec"
		kill -9 "$(cat "$QEMU_PIDFILE" 2>/dev/null)" 2>/dev/null
		rm -f "$QEMU_PIDFILE"
		cp -f "$CONSOLE" "$art/console-$rt-cut.log" 2>/dev/null
		oops_console "$art/console-$rt-cut.log" "e/$rt cut boot"
		log "e/$rt: power cut +$cutsec s after the 'growing' line (wait_serial polls at 2 s, so the real offset is +${cutsec}..+$((cutsec + 2)) s)"
		for b in 2 3 4; do
			tag="$rt-boot$b"
			start_vm "$disk"
			wait_ssh 420 || { cp -f "$CONSOLE" "$art/console-$tag.log" 2>/dev/null; fail "e/$tag: the cut-left system did not boot (panic?)"; }
			guest "cat /var/log/growhome.log 2>/dev/null" > "$art/growhome-$tag.log"
			if grep -qF "grow interrupted; /home stays at its current size; grow it by hand (release notes)" "$art/growhome-$tag.log"; then
				e_verify_interrupted "$tag"
			elif [ "$require" = "1" ]; then
				cp -f "$CONSOLE" "$art/console-$tag.log" 2>/dev/null
				fail "e/$tag: DEGENERATE - the grow beat the +${cutsec} s cut; rerun to exercise the interrupted path (A-152 proof incomplete)"
			else
				e_verify_complete "$tag"
			fi
			kill_vm_quiet
			cp -f "$CONSOLE" "$art/console-$tag.log" 2>/dev/null
		done
	}

	# --- run 1: cut +1 s after the grow starts; interruption REQUIRED ---
	e_cut_and_boot 1 r1 1
	# restore the fresh seeded disk for run 2 (run 1 left it interrupted)
	cp --sparse=always "$snap" "$disk" || fail "e/run-2: restore failed"
	# --- run 2: cut +5 s; classify each boot (a ~4 s grow can beat +5 s) ---
	e_cut_and_boot 5 r2 0

	rm -f "$snap" "$p3e"
	log "=== scenario e PASS (A-152 §1: both cuts leave the interrupted-or-complete safe state on all 3 boots; no oops anywhere; seed 2000/2000 intact) ==="
}

# ---------- scenario f: A-152 §2 oops-rate MEASUREMENT (not a proof) ----------
# Runs the ORIGINAL v6 retry path (no started marker, no gate -- the path that
# oopsed in run 7) and measures how often the post-cut RETRY boot crashes the
# kernel. Console-only verdicts (no SSH): crash patterns => OOPS; the v6
# resume completing on the console => CLEAN; a missed grow window or a
# timeout => INCONCLUSIVE. Env: D71_TRIALS (default 10), D71_KERNEL picks the
# kernel (VAR618), D71_CUT_TIMEOUT / D71_RETRY_TIMEOUT (seconds).
scenario_f() {
	local n=${D71_TRIALS:-10}
	local disk=$WORK/card-f.img
	local snap=$WORK/f-disk.img
	local art=$WORK/artifacts/f
	local i oops=0 clean=0 incon=0 verdict kline t
	mkdir -p "$art"
	log "=== scenario f (A-152 §2): oops-rate measurement -- ORIGINAL v6 retry path, $n trials ==="
	log "=== scenario f: kernel: $VAR618; script override: ${D71_SCRIPT_OVERRIDE:-<none>} ==="
	assemble 64G "$disk"
	cp --sparse=always "$disk" "$snap" || fail "f: snapshot failed"
	for i in $(seq 1 "$n"); do
		verdict=""; kline=""; t=0
		cp --sparse=always "$snap" "$disk" || fail "f/$i: restore failed"
		# --- cut boot: wait for the grow to start, then cut +1 s in ---
		start_vm "$disk"
		if ! wait_serial "growing" "${D71_CUT_TIMEOUT:-180}"; then
			cp -f "$CONSOLE" "$art/console-$i-cut.log" 2>/dev/null
			kill_vm_quiet
			log "f/$i: INCONCLUSIVE - the grow never started within the timeout"
			incon=$((incon+1))
			continue
		fi
		sleep 1
		kill -9 "$(cat "$QEMU_PIDFILE" 2>/dev/null)" 2>/dev/null
		rm -f "$QEMU_PIDFILE"
		cp -f "$CONSOLE" "$art/console-$i-cut.log" 2>/dev/null
		# --- retry boot: verdict from the console ---
		start_vm "$disk"
		while [ "$t" -lt "${D71_RETRY_TIMEOUT:-150}" ]; do
			if grep -Eq "$OOPS_PAT" "$CONSOLE" 2>/dev/null; then verdict="OOPS"; break; fi
			if grep -Eq "recovery complete|online resize took" "$CONSOLE" 2>/dev/null; then verdict="CLEAN"; break; fi
			if grep -Eq "already grown|left alone|nothing to do" "$CONSOLE" 2>/dev/null; then verdict="INCONCLUSIVE(no-grow-window)"; break; fi
			sleep 2; t=$((t+2))
		done
		[ -n "$verdict" ] || verdict="INCONCLUSIVE(timeout)"
		kill_vm_quiet
		cp -f "$CONSOLE" "$art/console-$i-retry.log" 2>/dev/null
		kline=$(grep -m1 -o "Linux version [^ ]*" "$art/console-$i-retry.log" 2>/dev/null)
		case "$verdict" in
			OOPS) oops=$((oops+1)) ;;
			CLEAN) clean=$((clean+1)) ;;
			*) incon=$((incon+1)) ;;
		esac
		log "f/$i: $verdict | ${kline:-kernel banner not captured}"
	done
	rm -f "$snap"
	printf 'kernel=%s script_override=%s trials=%d oops=%d clean=%d inconclusive=%d\n' \
		"$VAR618" "${D71_SCRIPT_OVERRIDE:-image}" "$n" "$oops" "$clean" "$incon" >> "$art/summary.txt"
	log "=== scenario f done: oops=$oops clean=$clean inconclusive=$incon of $n trials ($VAR618) ==="
}

scenario_selftest() { # D72 sub-step 2 gate: can the (x86_64) kernel boot the
	# i386 test rootfs under IA32 emulation far enough to reach the grow
	# script? Console-only, nothing appended to summary.txt, disk deleted.
	disk=$WORK/selftest.img
	assemble 64G "$disk"
	start_vm "$disk"
	log "waiting up to 240 s for the grow marker ($QEMU_BIN/$QEMU_CPU/${QEMU_MEM}MB)..."
	if wait_serial "growing" 240; then
		log "SELFTEST: PASS — kernel reached the grow path"
	else
		log "SELFTEST: FAIL — no 'growing' within 240 s; console preserved at $CONSOLE"
	fi
	kill_vm_quiet
	rm -f "$disk"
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
f-oops-rate) scenario_f ;;
selftest-x86) scenario_selftest ;;
all)
	scenario_a "$SIZE_A"
	[ "$SIZE_A" = "64" ] || scenario_a 64
	scenario_b
	scenario_c
	scenario_d
	scenario_e
	log "=== ALL SCENARIOS PASS ==="
	;;
*) echo "usage: $0 <a-grow-once|b-powercut|c-handgrown|d-smalltail|e-kill-resize|f-oops-rate|selftest-x86|all> [--size 4|64] [--port N] [--keep]  (f: D71_TRIALS=N D71_KERNEL=path D71_SCRIPT_OVERRIDE=path; x86_64: D71_QEMU/D71_CPU/D71_MEM)" >&2; exit 2 ;;
esac

kill_vm_quiet
if [ "$KEEP" -eq 0 ]; then
	rm -f "$WORK"/card-*.img "$WORK"/card-*.sha256 "$WORK"/e-p3.img 2>/dev/null
fi
log "artifacts in $WORK/artifacts/"
exit 0