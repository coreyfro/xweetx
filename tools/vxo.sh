#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# vxo.sh — a persistent virtual XO-1 on smarty (D24 / architect note A-88).
#
# usage: vxo.sh start | stop | status | shot [out.png] | ssh [command...]
#
# VXO_SEED_INTRO=1 on start: pre-seed the first-boot intro as done for the
# session user (D40) — writes the intro's own end state (GSettings keyfile +
# owner keypair) into the throwaway copy, so measurement boots go straight
# to Home. Harness only; no built image changes. See seed_intro below.
#
# Unprivileged by design: no libvirt, no KVM, no sudo. QEMU TCG, -cpu pentium2
# (closest QEMU model to the Geode LX — it has the CMOV the Geode has), -m 256,
# -smp 1, under `nice`. Never touches the model server or MemoryMax (warns if
# one is up, never stops it).
#
# The guest boots a throwaway SPARSE COPY of the v02chat rootfs with -snapshot
# (the source image is never modified; the copy lives in $VXO_DIR and may be
# deleted at any time — every boot starts from the same pristine state).
# Public keys go ONLY into the copy, at /boot/sshkeys.pub: the image's own
# S49sshkeys installs them for root at every boot, exactly like on the card.
# Nothing listens beyond localhost:
#   * X: Xvfb :N -nolisten tcp (UNIX socket only; 1200x900x16 = XO panel).
#     The guest reaches it through a socat bridge bound to 127.0.0.1 that
#     connects to the UNIX socket (fork = one bridge process per X connection;
#     Sugar opens several). A-88 asked for a QEMU guestfwd here: QEMU 11
#     dropped the legacy guestfwd targets (chardev-id only, one connection —
#     X's many-client model does not fit), so the socat bridge keeps the exact
#     security posture with nothing on TCP beyond loopback. Flagged to the
#     architect in the status.
#   * SSH: QEMU hostfwd on 127.0.0.1:$VXO_SSH_PORT -> guest :22 (dropbear,
#     which the image starts itself via S50dropbear; -snapshot means host keys
#     regenerate every boot, so `vxo.sh ssh` does not pin known_hosts).
# The image's own session chain is used unmodified (S90xweetx-session ->
# /usr/bin/xweetx-session). The only shim is an APPENDED block in the copy's
# /etc/default/xweetx-session (later assignments win when the file is sourced):
# XWEETX_DISPLAY points at the bridge (xweetx-session "just uses" a remote
# display, no local-socket wait) and SESSION_xweetx waits for the guest's
# default route first (slirp DHCP can lag S90). Everything else — dropbear,
# S49sshkeys, the session-choice and fallback logic — is the image's real
# boot chain, the same one the card runs.
#
# State: $VXO_DIR (default ~/vxo): rootfs.img (the copy), source.txt
# (provenance: source path + sha256), run/ (pids, qmp.sock, console.log,
# display, ssh port), shots/. Drive it with the card's own tools
# (tools/xo-xtest.py, tools/xwaitwin.py) against the Xvfb display; capture
# with `vxo.sh shot` (xwd). Acceptance (A-88): Calculate launches from the
# home view and a screenshot shows it. Label every result "VM", never "card":
# timings, geode accel, touchpad, Wi-Fi, audio and suspend are NOT represented.
set -eu
[ ! -x "$HOME/qemu-fixed/bin/qemu-system-i386" ] || PATH="$HOME/qemu-fixed/bin:$PATH"   # N74: the system QEMU damages guest memory

VXO_DIR=${VXO_DIR:-$HOME/vxo}
RUN=$VXO_DIR/run
SHOTS=$VXO_DIR/shots
IMG=$VXO_DIR/rootfs.img
VXO_SRC=${VXO_SRC:-$HOME/Build/Apps/buildroot/output/sdimage-v02chat-c1ddc867/input/xo1-rootfs.ext4}
VXO_KERNEL=${VXO_KERNEL:-$HOME/Build/Apps/xweetx/output/qemu-xo1-kernel/arch/x86/boot/bzImage}
VXO_DISPLAY=${VXO_DISPLAY:-17}
VXO_SSH_PORT=${VXO_SSH_PORT:-2222}
# N31 (two-kernel VM proof): the shipped bzimage.xo1/k73d61.xo1 carry NO virtio (they target
# the card's USB boot), so VXO_IF=usb feeds the same rootfs through QEMU's usb-storage instead
# (the shipped kernels have USB_STORAGE + EHCI_PCI). VXO_ROOT overrides root= -- use
# LABEL=xo1-root when a second disk is attached, so enumeration order cannot matter.
# VXO_BOOTUSB: optional second USB disk (the card's boot.vfat, label XOBOOT: the image's own
# fstab mounts it at /boot by label). Defaults reproduce the pre-N31 behaviour exactly.
VXO_IF=${VXO_IF:-virtio}
VXO_ROOT=${VXO_ROOT:-/dev/vda}
VXO_BOOTUSB=${VXO_BOOTUSB:-}
VXO_SEED_INTRO=${VXO_SEED_INTRO:-0}   # D40: pre-seed the first-boot intro as done (see seed_intro)
# D62: optional served serial socket. When set, the guest's serial becomes a UNIX socket QEMU
# serves (server,nowait) instead of the console.log file, so an external driver can talk to the
# console interactively. Needed for measurement boots of kernels with no virtio-net (no guest
# SSH): markers are read back over the same socket. Default empty = file capture, unchanged.
VXO_SER_SOCK=${VXO_SER_SOCK:-}
# D62 Part B (A-133 shipped-bytes timing): VXO_NOINJECT=1 skips the sshkeys/display-shim/vxo-session
# injection phase, so the measurement runs on the rootfs copy's unmodified bytes (the copy is still
# made; -snapshot still protects it). The image's own boot chain stays intact. Default 0 = inject,
# every earlier behaviour byte-for-byte unchanged.
VXO_NOINJECT=${VXO_NOINJECT:-0}
# D62 Part B: kernel console loglevel on the serial. 4 (the N31-proven default) shows only
# err+; 6 (the D35 test-kernel default) also puts "Run /sbin/init" and the rest of the kernel
# phase on serial, which is what serial-timestamped boot phases need. Default unchanged.
VXO_LOGLEVEL=${VXO_LOGLEVEL:-4}
VXO_SSH_DIR=${VXO_SSH_DIR:-$HOME/.ssh}
VXO_PUBKEY=${VXO_PUBKEY:-$VXO_SSH_DIR/id_ed25519.pub}
VXO_PUBKEY_FILES=${VXO_PUBKEY_FILES:-}
HOST_IP=10.0.2.2   # slirp: the guest reaches host services here

DBFS=$(command -v debugfs 2>/dev/null || true)
[ -n "$DBFS" ] || DBFS=/sbin/debugfs

die() { echo "vxo: $*" >&2; exit 1; }
info() { echo "vxo: $*"; }

alive() { [ -n "$1" ] && kill -0 "$1" 2>/dev/null; }
pidof_run() {
    [ -f "$RUN/$1.pid" ] || return 0
    p=$(cat "$RUN/$1.pid" 2>/dev/null) || return 0
    alive "$p" && echo "$p"
    return 0
}

# qmp CMD — talk to the QMP socket; prints the replies (best effort).
qmp() {
    [ -S "$RUN/qmp.sock" ] || return 0
    python3 - "$RUN/qmp.sock" "$1" <<'PY'
import json, socket, sys, time
path, execute = sys.argv[1], sys.argv[2]
try:
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(3)
    s.connect(path)
except OSError as e:
    print("qmp: connect failed: %s" % e)
    sys.exit(0)
s.sendall(b'{"execute":"qmp_capabilities"}\n')
time.sleep(0.2)
s.sendall((json.dumps({"execute": execute}) + "\n").encode())
out, end = [], time.time() + 2
s.settimeout(0.4)
while time.time() < end:
    try:
        d = s.recv(65536)
    except socket.timeout:
        continue
    except OSError:
        break
    if not d:
        break
    out.append(d.decode(errors="replace"))
print("".join(out).strip())
PY
}

cleanup_partial() {
    for f in socat xvfb; do
        p=$(pidof_run "$f")
        [ -n "$p" ] && kill "$p" 2>/dev/null
        rm -f "$RUN/$f.pid"
    done
}

# dwrite LOCAL REMOTE — overwrite-safe debugfs write: `write` refuses existing
# files, so `rm` first (ignore "not there"). debugfs exits 0 even on some
# errors, so verify with stat at the call sites (D17 pattern).
dwrite() {
    "$DBFS" -w -R "rm $2" "$IMG" >/dev/null 2>&1 || true
    "$DBFS" -w -R "write $1 $2" "$IMG" >/dev/null 2>&1 || die "debugfs write failed: $2"
}

# D40 (VXO_SEED_INTRO=1): pre-seed the first-boot intro as done for the
# session user, in the COPY only. Writes exactly the state jarabe's own
# intro writes (source of truth, sugar3/jarabe 0.122 — do not guess):
#   * jarabe/intro/__init__.py check_profile() -> Profile.is_valid():
#       non-empty nick + color (GSettings org.sugarlabs.user) AND a
#       parseable owner.key.pub + owner.key under env.get_profile_path()
#       (= $SUGAR_HOME/$SUGAR_PROFILE, default ~/.sugar/default).
#       _load_pubkey/_hash_private_key accept OpenSSH ed25519/RSA keys.
#   * main.py _check_group_label() -> check_group_label(): non-empty
#       GSettings group-label (else the age page still shows).
#   * GSettings storage: this image ships NO dconf; glib's keyfile backend
#     default file is $XDG_CONFIG_HOME/glib-2.0/settings/keyfile, section =
#     schema path minus the "/" prefix -> [org/sugarlabs/user]. The export
#     appended to /etc/default/xweetx-session pins GSETTINGS_BACKEND=keyfile
#     for the session process tree (su without - preserves the environment),
#     so the seed is read deterministically whatever the runtime default
#     would be, and survives the D35-inject vxo-session overwrite.
# nick/color/gender/birth-timestamp/group-label use the intro's own value
# shapes (color "#stroke,#fill" per the schema; age 7 <-> '2nd Grade' per
# jarabe/intro/agepicker.py + data/group-labels.defaults).
# Harness only: every write lands in the throwaway copy; no built image
# changes. Idempotent per copy (the injected marker gates re-runs).
seed_intro() {
    local T=$1 uid=1000
    command -v ssh-keygen >/dev/null 2>&1 || die "ssh-keygen not found (needed by seed_intro)"
    info "seeding the intro as done (D40): keyfile + owner keypair, copy only"

    # the GSettings keyfile (olpc's home; XDG_CONFIG_HOME defaults to ~/.config)
    local bt=$(python3 -c 'import time; print(int(time.time() - 7 * 365 * 24 * 60 * 60))')
    cat > "$T/keyfile" <<EOF
# D40 seed (tools/vxo.sh VXO_SEED_INTRO) — the intro's own end state.
[org/sugarlabs/user]
nick='Hermes'
color='#AC32FF,#9A5200'
gender=''
birth-timestamp=$bt
group-label='2nd Grade'
EOF

    # the profile keypair is_valid() requires (ed25519: DSA is gone, see profile.py)
    ssh-keygen -q -t ed25519 -N "" -C "d40-seed@vxo" -f "$T/owner.key" >/dev/null || die "seed_intro: ssh-keygen failed"

    # directories (debugfs mkdir is one level at a time; existing is fine)
    local d
    for d in /home/olpc/.config /home/olpc/.config/glib-2.0 /home/olpc/.config/glib-2.0/settings \
             /home/olpc/.sugar /home/olpc/.sugar/default; do
        "$DBFS" -w -R "mkdir $d" "$IMG" >/dev/null 2>&1 || true
        "$DBFS" -w -R "set_inode_field $d uid $uid" "$IMG" >/dev/null 2>&1 || true
        "$DBFS" -w -R "set_inode_field $d gid $uid" "$IMG" >/dev/null 2>&1 || true
        "$DBFS" -R "stat $d" "$IMG" 2>/dev/null | grep -q "Type: directory" || die "seed_intro: mkdir $d failed"
    done

    # the two files, owned by the session user
    dwrite "$T/keyfile"    /home/olpc/.config/glib-2.0/settings/keyfile
    "$DBFS" -w -R "sif /home/olpc/.config/glib-2.0/settings/keyfile mode 0100644" "$IMG" >/dev/null
    dwrite "$T/owner.key"    /home/olpc/.sugar/default/owner.key
    "$DBFS" -w -R "sif /home/olpc/.sugar/default/owner.key mode 0100600" "$IMG" >/dev/null
    dwrite "$T/owner.key.pub" /home/olpc/.sugar/default/owner.key.pub
    "$DBFS" -w -R "sif /home/olpc/.sugar/default/owner.key.pub mode 0100644" "$IMG" >/dev/null
    for f in /home/olpc/.config/glib-2.0/settings/keyfile \
             /home/olpc/.sugar/default/owner.key /home/olpc/.sugar/default/owner.key.pub; do
        "$DBFS" -w -R "set_inode_field $f uid $uid" "$IMG" >/dev/null 2>&1 || true
        "$DBFS" -w -R "set_inode_field $f gid $uid" "$IMG" >/dev/null 2>&1 || true
        "$DBFS" -R "stat $f" "$IMG" 2>/dev/null | grep -q "Inode:" || die "seed_intro: verify $f"
    done

    # pin the keyfile backend for the session process tree (see comment above)
    "$DBFS" -R "cat /etc/default/xweetx-session" "$IMG" > "$T/xs" 2>/dev/null || : > "$T/xs"
    grep -q "GSETTINGS_BACKEND" "$T/xs" || {
        {
            echo ""
            echo "# --- D40 intro seed: pin the keyfile backend (tools/vxo.sh) ---"
            echo "export GSETTINGS_BACKEND=keyfile"
        } >> "$T/xs"
        dwrite "$T/xs" /etc/default/xweetx-session
        "$DBFS" -w -R "sif /etc/default/xweetx-session mode 0100644" "$IMG" >/dev/null
    }
    "$DBFS" -R "cat /etc/default/xweetx-session" "$IMG" 2>/dev/null | grep -q "GSETTINGS_BACKEND=keyfile" \
        || die "seed_intro: backend export not visible"
    info "seeded: keyfile (nick=Hermes, 2nd Grade) + owner.key pair + GSETTINGS_BACKEND=keyfile"
}

do_start() {
    for c in qemu-system-i386 Xvfb socat xwd ssh nc python3; do
        command -v "$c" >/dev/null 2>&1 || die "$c not found"
    done
    [ -x "$DBFS" ] || die "debugfs not found (needed to inject into the rootfs copy)"
    [ -f "$VXO_KERNEL" ] || die "no test kernel at $VXO_KERNEL (build one with scripts/qemu-test-xo1.sh)"
    P=$(pidof_run qemu)
    [ -z "$P" ] || die "already running (pid $P); vxo.sh stop first"

    # A-88: never near the model server — warn, never stop it.
    if pgrep -f 'llama-server|llama\.cpp|vllm' >/dev/null 2>&1; then
        info "WARNING: a model server is running; the VM is small (256 MB, nice'd) but mind it"
    fi

    # ports and display must be free (the shim bakes the display number in)
    N=$VXO_DISPLAY
    [ -S "/tmp/.X11-unix/X$N" ] && die "display :$N busy (set VXO_DISPLAY)"
    XPORT=$((6000 + N))
    nc -z 127.0.0.1 "$XPORT" 2>/dev/null && die "port $XPORT busy (set VXO_DISPLAY)"
    nc -z 127.0.0.1 "$VXO_SSH_PORT" 2>/dev/null && die "port $VXO_SSH_PORT busy (set VXO_SSH_PORT)"

    mkdir -p "$RUN" "$SHOTS"

    # --- the throwaway rootfs copy ---------------------------------------
    need_copy=1
    if [ -f "$IMG" ] && [ -f "$VXO_DIR/source.txt" ] && [ -f "$VXO_SRC" ]; then
        want=$(sha256sum "$VXO_SRC" | cut -d' ' -f1)
        have=$(sed -n 2p "$VXO_DIR/source.txt")
        if [ "$want" = "$have" ]; then need_copy=0; else
            info "rootfs source changed; re-copying"
        fi
    fi
    if [ "$need_copy" = 1 ]; then
        [ -f "$VXO_SRC" ] || die "no rootfs source at $VXO_SRC (set VXO_SRC)"
        rm -f "$IMG"
        cp --sparse=always "$VXO_SRC" "$IMG"
        { echo "src: $VXO_SRC"; sha256sum "$VXO_SRC" | cut -d' ' -f1; date -u +%FT%TZ; } > "$VXO_DIR/source.txt"
        rm -f "$RUN/injected"
        info "rootfs copy made (sparse) from $VXO_SRC"
    fi

    # --- injections: public key + display shim (copy only, never an image) ---
    # Any value but empty or 0 means "skip" (A-137: an agent's output redaction once wrote the value as ***).
    if [ -n "$VXO_NOINJECT" ] && [ "$VXO_NOINJECT" != 0 ]; then
        info "VXO_NOINJECT set — skipping injections (D62 Part B: measurement on unmodified bytes)"
    elif [ ! -f "$RUN/injected" ]; then
        T=$(mktemp -d)
        : > "$T/sshkeys.pub"
        if [ -f "$VXO_PUBKEY" ]; then
            cat "$VXO_PUBKEY" >> "$T/sshkeys.pub"
        else
            info "no pubkey at $VXO_PUBKEY (set VXO_PUBKEY) — guest SSH will stay off"
        fi
        for f in $VXO_PUBKEY_FILES; do
            [ -f "$f" ] && cat "$f" >> "$T/sshkeys.pub"
        done
        if [ -s "$T/sshkeys.pub" ]; then
            dwrite "$T/sshkeys.pub" /boot/sshkeys.pub
            "$DBFS" -w -R "sif /boot/sshkeys.pub mode 0100644" "$IMG" >/dev/null
        fi
        # display shim: APPEND overrides to the image's own settings file
        "$DBFS" -R "cat /etc/default/xweetx-session" "$IMG" > "$T/xs" 2>/dev/null || : > "$T/xs"
        {
            echo ""
            echo "# --- VXO transport shim appended by tools/vxo.sh (D24/A-88) ---"
            echo "XWEETX_DISPLAY=$HOST_IP:$N"
            echo "SESSION_xweetx=\"/usr/bin/vxo-session\""
        } >> "$T/xs"
        dwrite "$T/xs" /etc/default/xweetx-session
        "$DBFS" -w -R "sif /etc/default/xweetx-session mode 0100644" "$IMG" >/dev/null
        # session shim: ONE process chain — xweetx-session's su line prefixes
        # the command with `exec`, so a helper that RETURNS would end the
        # session: wait for the route, then hand the process over to Sugar.
        cat > "$T/vxo-session" <<'EOF'
#!/bin/sh
# VXO shim (tools/vxo.sh, D24/A-88): wait for a default route (QEMU user-net
# needs no configuration, but slirp DHCP can take a few seconds and S90 can
# beat it; max 90 s, then proceed anyway), then exec the real session command.
# The final exec matters: this script IS the session process chain until
# Sugar takes over (xweetx-session runs `exec $cmd` as the user).
i=0
while ! awk '$2 == "00000000" { f = 1 } END { exit !f }' /proc/net/route && [ "$i" -lt 90 ]; do
    sleep 1; i=$((i + 1))
done
echo "vxo-session: default route after ${i}s"
exec dbus-launch --exit-with-session sugar
EOF
        dwrite "$T/vxo-session" /usr/bin/vxo-session
        "$DBFS" -w -R "sif /usr/bin/vxo-session mode 0100755" "$IMG" >/dev/null
        # verify, fail loud (D17 pattern)
        "$DBFS" -R "stat /usr/bin/vxo-session" "$IMG" 2>/dev/null | grep -q "Mode:.*0755" || die "injection failed (vxo-session)"
        "$DBFS" -R "stat /etc/default/xweetx-session" "$IMG" 2>/dev/null | grep -q "Mode:" || die "injection failed (xweetx-session shim)"
        [ ! -s "$T/sshkeys.pub" ] || "$DBFS" -R "stat /boot/sshkeys.pub" "$IMG" 2>/dev/null | grep -q "Mode:" || die "injection failed (sshkeys.pub)"
        # D40: optional intro pre-seed (same once-per-copy phase)
        [ "$VXO_SEED_INTRO" = 1 ] && seed_intro "$T"
        rm -rf "$T"; touch "$RUN/injected"
        info "injected: /boot/sshkeys.pub + xweetx-session shim + vxo-session (copy only)"
    fi

    # --- Xvfb + socat bridge ----------------------------------------------
    Xvfb ":$N" -screen 0 1200x900x16 -nolisten tcp > "$RUN/xvfb.log" 2>&1 &
    echo $! > "$RUN/xvfb.pid"
    sleep 1
    [ -S "/tmp/.X11-unix/X$N" ] || { cleanup_partial; die "Xvfb :$N did not come up (run/xvfb.log)"; }
    socat TCP-LISTEN:$XPORT,bind=127.0.0.1,fork,reuseaddr "UNIX-CONNECT:/tmp/.X11-unix/X$N" > "$RUN/socat.log" 2>&1 &
    echo $! > "$RUN/socat.pid"
    sleep 1
    nc -z 127.0.0.1 "$XPORT" 2>/dev/null || { cleanup_partial; die "socat bridge not listening on $XPORT (run/socat.log)"; }

    # --- QEMU ---------------------------------------------------------------
    # N31: the drive interface is selectable (VXO_IF) because the shipped kernels have no
    # virtio; the usb branch uses if=none + -device usb-storage (the modern spelling). The
    # unquoted $VDRV/$VDEV/$VBOOT expansions word-split into arguments -- safe while no path
    # in them contains spaces (smarty's build paths do not).
    case "$VXO_IF" in
      virtio) VDRV="-drive file=$IMG,format=raw,if=virtio"; VDEV="" ;;
      usb)    VDRV="-drive file=$IMG,format=raw,if=none,id=vxoroot"; VDEV="-device usb-storage,drive=vxoroot" ;;
      *) die "VXO_IF must be virtio or usb" ;;
    esac
    VBOOT=""
    if [ -n "$VXO_BOOTUSB" ]; then
      VBOOT="-drive file=$VXO_BOOTUSB,format=raw,if=none,id=vxoboot -device usb-storage,drive=vxoboot"
    fi
    # A USB bus for the storage devices above: -M pc does not instantiate one by default in
    # this QEMU ("No 'usb-bus' bus found"), and the shipped kernels carry EHCI_PCI (not UHCI),
    # so the controller is EHCI.
    VUSBCTL=""
    if [ "$VXO_IF" = usb ] || [ -n "$VXO_BOOTUSB" ]; then VUSBCTL="-device usb-ehci"; fi
    # Guard: every usb-storage drive= reference must match a -drive id= (a mistyped id only
    # surfaces at QEMU startup as a confusing property error; fail here instead).
    _ids=" $(printf '%s\n%s' "$VDRV" "$VBOOT" | grep -o 'id=[^,]*' | cut -d= -f2 | tr '\n' ' ') "
    for _ref in $(printf '%s\n%s' "$VDEV" "$VBOOT" | grep -o 'usb-storage,drive=[^ ]*' | cut -d= -f2); do
      case "$_ids" in *" $_ref "*) ;; *) die "no -drive id=$_ref for a usb-storage device" ;; esac
    done
    [ ! -f "$RUN/console.log" ] || mv "$RUN/console.log" "$RUN/console.prev.log"
    # D62: serial backend selection (file by default; served UNIX socket when VXO_SER_SOCK is set)
    if [ -n "$VXO_SER_SOCK" ]; then
        rm -f "$VXO_SER_SOCK"
        VSER="-serial unix:$VXO_SER_SOCK,server,nowait"
    else
        VSER="-serial file:$RUN/console.log"
    fi
    nice -n 10 qemu-system-i386 -M pc -cpu pentium2 -m 256 -smp 1 -no-reboot \
        -kernel "$VXO_KERNEL" \
        -append "console=ttyS0,115200 root=$VXO_ROOT rw rootwait loglevel=$VXO_LOGLEVEL" \
        $VDRV $VUSBCTL $VDEV $VBOOT -snapshot \
        -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$VXO_SSH_PORT-:22" \
        -device virtio-net-pci,netdev=n0 \
        -display none $VSER -monitor none \
        -qmp unix:"$RUN/qmp.sock",server,nowait \
        -pidfile "$RUN/qemu.pid" -daemonize
    sleep 2
    P=$(pidof_run qemu)
    [ -n "$P" ] || { cleanup_partial; tail -5 "$RUN/console.log" >&2 2>/dev/null; die "qemu died at startup"; }
    echo "$N" > "$RUN/display"
    echo "$VXO_SSH_PORT" > "$RUN/sshport"
    info "started: qemu pid $P, display :$N (bridge 127.0.0.1:$XPORT), ssh 127.0.0.1:$VXO_SSH_PORT"
    info "watch: tail -f $RUN/console.log"
    info "drive: tools/xo-xtest.py against :$N   capture: vxo.sh shot"
}

do_stop() {
    P=$(pidof_run qemu)
    if [ -n "$P" ]; then
        qmp system_powerdown >/dev/null 2>&1 || true
        i=0
        while [ $i -lt 20 ] && kill -0 "$P" 2>/dev/null; do sleep 1; i=$((i + 1)); done
        if kill -0 "$P" 2>/dev/null; then
            info "power-down timed out; TERM"
            kill "$P" 2>/dev/null || true
            i=0
            while [ $i -lt 5 ] && kill -0 "$P" 2>/dev/null; do sleep 1; i=$((i + 1)); done
            if kill -0 "$P" 2>/dev/null; then info "KILL"; kill -9 "$P" 2>/dev/null || true; fi
        fi
    fi
    for f in socat xvfb; do
        p=$(pidof_run "$f")
        [ -n "$p" ] && kill "$p" 2>/dev/null
        rm -f "$RUN/$f.pid"
    done
    rm -f "$RUN/qmp.sock" "$RUN/qemu.pid"
    info "stopped (rootfs copy kept in $VXO_DIR; rm -rf $VXO_DIR for a clean slate)"
}

do_status() {
    P=$(pidof_run qemu)
    if [ -z "$P" ]; then
        info "not running"
        return 0
    fi
    N=$(cat "$RUN/display" 2>/dev/null || echo "?")
    UP=$(ps -o etime= -p "$P" 2>/dev/null | tr -d ' ')
    ST=$(qmp query-status 2>/dev/null | tr -d '\n' | grep -o '"status":"[a-z-]*"' || echo "qmp: no answer")
    CSZ=$(wc -c < "$RUN/console.log" 2>/dev/null || echo 0)
    OK=$(grep -cE "^Starting .*OK" "$RUN/console.log" 2>/dev/null || true)
    FL=$(grep -cE "^Starting .*FAIL" "$RUN/console.log" 2>/dev/null || true)
    info "running: qemu pid $P (up $UP), display :$N, $ST"
    info "ssh: 127.0.0.1:$(cat "$RUN/sshport" 2>/dev/null || echo "?")   bridge: 127.0.0.1:$((6000 + N))"
    info "console: ${CSZ} B, init OK=$OK FAIL=$FL   (tail: $RUN/console.log)"
    LATEST=$(ls -t "$SHOTS"/*.png 2>/dev/null | head -1 || true)
    [ -n "$LATEST" ] && info "latest shot: $LATEST"
    return 0
}

do_shot() {
    OUT=${1:-$SHOTS/vxo-$(date +%Y%m%d-%H%M%S).png}
    [ -f "$RUN/display" ] || die "no session state (start first?)"
    N=$(cat "$RUN/display")
    P=$(pidof_run xvfb)
    [ -n "$P" ] || die "Xvfb :$N is not running"
    mkdir -p "$(dirname "$OUT")"
    xwd -root -display ":$N" -silent > "$RUN/shot.xwd"
    if command -v convert >/dev/null 2>&1; then
        convert "$RUN/shot.xwd" "$OUT"
    else
        python3 -I -c 'import sys; from PIL import Image; Image.open(sys.argv[1]).save(sys.argv[2])' "$RUN/shot.xwd" "$OUT"
    fi
    echo "$OUT"
}

do_ssh() {
    [ -f "$RUN/sshport" ] || die "no session state (start first?)"
    PORT=$(cat "$RUN/sshport")
    # -snapshot: the guest regenerates its dropbear host keys every boot, and
    # this is a localhost-only throwaway — no known_hosts pinning.
    exec ssh -p "$PORT" -o StrictHostKeyChecking=no -o UserKnownHostsFile="$RUN/known_hosts" \
        -o ConnectTimeout=8 root@127.0.0.1 "$@"
}

case "${1:-}" in
    start)  shift; do_start ;;
    stop)   do_stop ;;
    status) do_status ;;
    shot)   shift; do_shot "${1:-}" ;;
    ssh)    shift; do_ssh "$@" ;;
    *) echo "usage: vxo.sh start|stop|status|shot [out.png]|ssh [command...]" >&2; exit 1 ;;
esac