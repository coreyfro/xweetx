#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# d67-k12-rehearsal.sh -- D67 (A-144): K12 rehearsal, D65-style. ONE arm per
# invocation; runs ON SMARTY. The K12 procedure itself is
# tools/d67-k12-guest.sh (staged into the guest; the SAME script is the card
# instrument later -- that is the point of the rehearsal).
#
# usage:  d67-k12-rehearsal.sh base   the v0.1-candidate baseline rootfs
#                                    (sdimage-v02chat-199f048b input)
#         d67-k12-rehearsal.sh cy     the compiled-Sugar card image's rootfs
#                                    (sdimage-v02cy-9962eecd input)
#
# Method (every number labelled VM; the card lane is untouched):
#   * rootfs: throwaway sparse copies of the CARD images' own
#     input/xo1-rootfs.ext4 (vxo.sh makes the copy, sha-gated; -snapshot per
#     boot = identical cold state; the source image is NEVER modified).
#   * kernel: ~/d62/kernels/var-618.xo1 -- the shipped 6.18.68 config +
#     qemu-test.fragment (virtio built in; sha-gated, same gate as D65).
#   * route: virtio, loglevel 6, intro pre-seeded (D40), X via Xvfb :17 +
#     socat bridge, SSH 127.0.0.1:2222 (vxo.sh defaults).
#   * launches are DIRECT (k8-mem shape + D58 run-3/4 fixes); view-click is
#     NOT used (D58 F2: unsafe on this rootfs lineage). First-attempt
#     failures recorded per A-144 cond.
# Evidence: ~/d67-results/<ts>-<arm>/ (driver.log, guest pulls, console).
# The harness stops its own VM at the end; exits non-zero on FAIL.
set -u
[ ! -x "$HOME/qemu-fixed/bin/qemu-system-i386" ] || PATH="$HOME/qemu-fixed/bin:$PATH"   # N74: the system QEMU damages guest memory

MIRROR=$HOME/Build/Apps/xweetx
STAGE=${D67_STAGE:-$HOME/d67/stage}     # Pi pushes the d67 tools here first
VXO=$MIRROR/tools/vxo.sh
VXO_SHA=29816518ba2ad2e14741710d0ebdd6252f11b85802275ea3b24ac6f28947070d
VAR618=$HOME/d62/kernels/var-618.xo1
VAR618_SHA=3c7a5e807fa0ba622106dd83d9c9b7ac45dd3b3cd34980973c599b5273986c2b
BASE_SRC=$HOME/Build/Apps/buildroot/output/sdimage-v02chat-199f048b/input/xo1-rootfs.ext4
BASE_SHA=9f0dee0da23ab7132340f75017855d151d29ca13a0fb08f272faa7c9857268c7
CY_SRC=$HOME/Build/Apps/buildroot/output/sdimage-v02cy-9962eecd/input/xo1-rootfs.ext4
CY_SHA=3d4769a8f2bec9e9e484435d5a0cdeda554a41f335aea87ec6347fb79d775d54
EVBASE=${D67_EV:-$HOME/d67-results}
PORT=2222
DISPLAY_N=17

TS=$(date -u +%Y%m%dT%H%M%SZ)
ARM=${1:-}
case "$ARM" in
    base) EV=$EVBASE/$TS-base; SRC=$BASE_SRC; WANT_SHA=$BASE_SHA ;;
    cy)   EV=$EVBASE/$TS-cy;   SRC=$CY_SRC;   WANT_SHA=$CY_SHA ;;
    *) echo "usage: d67-k12-rehearsal.sh base | cy" >&2; exit 2 ;;
esac
mkdir -p "$EV"
LOG=$EV/driver.log
exec >> "$LOG" 2>&1
echo "[d67 $(date -u +%FT%TZ)] arm=$ARM ev=$EV"

die() { echo "[d67] FAIL: $*" | tee -a "$EV/summary.txt"; echo "D67 $ARM done: FAIL=1"; exit 1; }
info() { echo "[d67] $*"; }

# --- guards (fail fast, before any VM work) ----------------------------------
[ -x "$VXO" ] || die "no $VXO"
A=$(sha256sum "$VXO" | cut -d' ' -f1)
[ "$A" = "$VXO_SHA" ] || die "vxo.sh sha $A != pinned $VXO_SHA"
[ -f "$VAR618" ] || die "no kernel $VAR618"
A=$(sha256sum "$VAR618" | cut -d' ' -f1)
[ "$A" = "$VAR618_SHA" ] || die "var-618 sha $A != gated $VAR618_SHA"
[ -f "$SRC" ] || die "no rootfs $SRC"
A=$(sha256sum "$SRC" | cut -d' ' -f1)
[ "$A" = "$WANT_SHA" ] || die "rootfs sha $A != gated $WANT_SHA"
for f in session_env.py win_count.py d67-k12-guest.sh; do
    [ -f "$STAGE/$f" ] || die "no staged tool $STAGE/$f"
done
for c in qemu-system-i386 ssh ssh-keygen sha256sum; do
    command -v "$c" >/dev/null || die "$c not found"
done
if ps -eo args | grep -q 'qemu-system-i38[6]'; then
    die "a qemu-system-i386 is already running; stop it first (sole-worker)"
fi
[ -e "/tmp/.X11-unix/X$DISPLAY_N" ] && die "display :$DISPLAY_N busy"
if command -v nc >/dev/null && nc -z 127.0.0.1 "$PORT" 2>/dev/null; then
    die "port $PORT busy"
fi

export VXO_DIR=$HOME/d67-$ARM
export VXO_SRC=$SRC
export VXO_KERNEL=$VAR618
export VXO_LOGLEVEL=6
export VXO_SEED_INTRO=1
export VXO_DISPLAY=$DISPLAY_N
export VXO_SSH_PORT=$PORT
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=8 -p $PORT root@127.0.0.1"
# -n BEFORE the destination: use ONLY where nothing is piped INTO ssh (an ssh
# inside `while read ... done < list` otherwise eats the list -- D65 lesson).
GN="ssh -n -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=8 -p $PORT root@127.0.0.1"

vm_start() {  # bounded: vxo.sh start, then wait for guest SSH
    rm -rf "$VXO_DIR" 2>/dev/null   # clean slate: a fresh copy of THIS arm
    sh "$VXO" start >> "$EV/driver.log" 2>&1 || return 1
    local end=$(( $(date +%s) + 300 ))
    while [ "$(date +%s)" -lt "$end" ]; do
        $G true >/dev/null 2>&1 && return 0
        sleep 5
    done
    return 1
}
vm_stop() {
    sh "$VXO" stop >> "$EV/driver.log" 2>&1 || true
    sleep 2
    if [ -f "$VXO_DIR/run/qemu.pid" ]; then
        local p; p=$(cat "$VXO_DIR/run/qemu.pid" 2>/dev/null)
        [ -n "$p" ] && kill -0 "$p" 2>/dev/null && { kill "$p" 2>/dev/null; sleep 3; kill -9 "$p" 2>/dev/null || true; }
    fi
    rm -f "$VXO_DIR/run/qemu.pid" 2>/dev/null || true
}
stage_file() {  # stage_file LOCAL REMOTE -- pipe through ssh; verify size (D28 bug 3)
    local l=$1 r=$2
    [ -f "$l" ] || { info "MISSING local $l"; return 1; }
    cat "$l" | $G "umask 022; cat > '$r'" || { info "stage failed $r"; return 1; }
    local ls rs
    ls=$(wc -c < "$l"); rs=$($G "wc -c < '$r'" 2>/dev/null | tr -d ' \r')
    [ "$ls" = "$rs" ] || { info "stage size mismatch $r: $ls vs ${rs:-?}"; return 1; }
    return 0
}

info "arm=$ARM src=$SRC"
$G true >/dev/null 2>&1 && die "port $PORT already answers -- stale VM?"
vm_start || die "guest SSH never came up (console: $VXO_DIR/run/console.log)"
cp "$VXO_DIR/source.txt" "$EV/source.txt" 2>/dev/null || true
info "SSH up; waiting for the Sugar session (jarabe) to come up"
end=$(( $(date +%s) + 300 )); ses=0
while [ "$(date +%s)" -lt "$end" ]; do
    if $G 'ps w' 2>/dev/null | grep -q '[j]arabe'; then ses=1; break; fi
    sleep 5
done
[ "$ses" = 1 ] || { vm_stop; die "no jarabe process within 300 s"; }
info "jarabe up; settling 90 s (TCG; Home burst)"
sleep 90

info "staging the K12 tools into the guest"
$G 'umask 022; mkdir -p /root/d67-tools; chmod 755 /root /root/d67-tools' 2>/dev/null
FAIL=0
stage_file "$STAGE/session_env.py"   /root/d67-tools/session_env.py || FAIL=1
stage_file "$STAGE/win_count.py"     /root/d67-tools/win_count.py   || FAIL=1
stage_file "$STAGE/d67-k12-guest.sh" /root/d67-tools/d67-k12-guest.sh || FAIL=1
[ "$FAIL" = 0 ] || { vm_stop; die "tool staging failed"; }

info "running the K12 procedure in the guest (K12_LABEL=VM-$ARM)"
$G "K12_LABEL=VM-$ARM sh /root/d67-tools/d67-k12-guest.sh" > "$EV/k12-run.log" 2>&1
KRC=$?
info "guest rc=$KRC (log: $EV/k12-run.log)"
tail -25 "$EV/k12-run.log"

info "pulling guest evidence (/root/d67-k12)"
# D65 lessons: busybox tar has NO gzip; an ssh cat inside `while read ... done
# < list` eats the list -> find-based pull with $GN (-n) cats + manifest count.
mkdir -p "$EV/guest"
$G 'cd /root/d67-k12 && find . -type f' > "$EV/guest-manifest.txt" 2>/dev/null
NM=$(grep -c . "$EV/guest-manifest.txt" 2>/dev/null || echo 0)
while read -r _f; do
    [ -n "$_f" ] || continue
    mkdir -p "$EV/guest/$(dirname "$_f")"
    if ! $GN "cat '/root/d67-k12/$_f'" > "$EV/guest/$_f" 2>/dev/null; then
        info "PULL-FAIL: $_f"
    fi
done < "$EV/guest-manifest.txt"
NL=$(find "$EV/guest" -type f 2>/dev/null | wc -l | tr -d ' ')
info "pull: manifest=$NM local=$NL"
{ [ "$NM" -gt 0 ] 2>/dev/null && [ "$NL" -lt "$NM" ]; } && info "WARN: pull incomplete ($NL/$NM)"
CSVF=$(ls -t "$EV"/guest/k12-VM-$ARM-*.csv 2>/dev/null | head -1)
[ -n "$CSVF" ] && info "CSV: $CSVF ($(wc -l < "$CSVF") lines)"

cp "$VXO_DIR/run/console.log" "$EV/console.log" 2>/dev/null || true
vm_stop
{
    echo "arm=$ARM src=$SRC src_sha=$WANT_SHA"
    echo "guest rc=$KRC"
    [ -n "$CSVF" ] && echo "csv=$CSVF rows=$(($(wc -l < "$CSVF") - 1))" || echo "csv=MISSING"
    echo "pull=$NL/$NM"
} >> "$EV/summary.txt"
FAIL=0
[ "$KRC" = 0 ] || { echo "FAIL: guest exited $KRC"; FAIL=1; }
[ -n "$CSVF" ] || { echo "FAIL: no CSV pulled back"; FAIL=1; }
if [ "$FAIL" = 0 ]; then echo "D67 $ARM done: FAIL=0"; else echo "D67 $ARM done: FAIL=1"; exit 1; fi