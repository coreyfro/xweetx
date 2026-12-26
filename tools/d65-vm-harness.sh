#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# d65-vm-harness.sh — D65 (A-142): card-harness rehearsals for K8 and K18,
# D64-style, so each card run works first time. Runs ON SMARTY.
#
# usage:  d65-vm-harness.sh k8           K8 rehearsal: k8-mem.sh matrix on a
#                                        VM copy of the N28 card image
#                                        (sdimage-v02zy-df34c341) with the
#                                        D62 variant 6.18 kernel.
#                                        Env: K8MEM_SRC overrides which
#                                        k8-mem.sh gets staged (default: the
#                                        mirror's tools/k8-mem.sh).
#        d65-vm-harness.sh k18 [boots]   K18 rehearsal: N cold boots of a VM
#                                        copy of the N32 card image
#                                        (sdimage-k18-ed871354), each:
#                                        power-on to Home (window-level, D35
#                                        method), F5 to Journal, zero shell
#                                        tracebacks. Default 3 boots.
#
# Method (every number labelled VM; the card lane is untouched):
#   * rootfs: throwaway sparse copies of the CARD images' own
#     input/xo1-rootfs.ext4 (vxo.sh makes the copy; -snapshot per boot =
#     identical cold state every boot; the source image is NEVER modified).
#   * kernel: ~/d62/kernels/var-618.xo1 — the shipped 6.18.68 config +
#     qemu-test.fragment (virtio built in; LOCALVERSION untouched so the
#     rootfs module tree loads — D35 lesson; sha-gated, same gate as
#     d62-partA.sh). The shipped card kernels carry NO virtio (N31 note).
#   * route: virtio, loglevel 6 (kernel phase on serial; D35/D62 precedent),
#     intro pre-seeded (D40: measurement boots go straight to Home), X via
#     Xvfb :17 + socat bridge, SSH 127.0.0.1:2222 (vxo.sh defaults).
#   * K8: stage k8-mem.sh + the five o12-session tools + xo-xtest.py into
#     the guest's /root/o12-tools (644/755 — D28 bug 3/8 lessons), wait for
#     a live session, run the FULL matrix with K8_LABEL=VM, pull the CSV +
#     evidence back. (D28 dry-run GREEN procedure, re-proven here on the
#     N28 rootfs D28 never saw.)
#   * K18: d35-inject the copy once (INIT-START marker, marked rcS, window
#     watcher — VM STOPPED, after vxo.sh's own injection), then per boot:
#     markers from /run|/tmp/d35-times.log, first jarabe window = first WNEW
#     matching main.pyc, Home = quiescence (no WNEW for 20 s after the first
#     window — the D35 rule), F5 via xo-xtest as the session user, Journal
#     window via win_count, tracebacks from /home/olpc/.sugar/shell.log* +
#     the serial console log.
# Evidence: ~/d65-results/<ts>-<lane>/ (driver.log, per-boot dirs, guest
# pulls). The harness stops its own VM at the end; exits non-zero on FAIL.
set -u
[ ! -x "$HOME/qemu-fixed/bin/qemu-system-i386" ] || PATH="$HOME/qemu-fixed/bin:$PATH"   # N74: the system QEMU damages guest memory

MIRROR=$HOME/Build/Apps/xweetx
VXO=$MIRROR/tools/vxo.sh
VXO_SHA=29816518ba2ad2e14741710d0ebdd6252f11b85802275ea3b24ac6f28947070d
VAR618=$HOME/d62/kernels/var-618.xo1
VAR618_SHA=3c7a5e807fa0ba622106dd83d9c9b7ac45dd3b3cd34980973c599b5273986c2b
K8_SRC=$HOME/Build/Apps/buildroot/output/sdimage-v02zy-df34c341/input/xo1-rootfs.ext4
K18_SRC=$HOME/Build/Apps/buildroot/output/sdimage-k18-ed871354/input/xo1-rootfs.ext4
D35=$HOME/d35-inject
EVBASE=${D65_EV:-$HOME/d65-results}
PORT=2222
DISPLAY_N=17

TS=$(date -u +%Y%m%dT%H%M%SZ)
CMD=${1:-}
case "$CMD" in
    k8)  EV=$EVBASE/$TS-k8  ;;
    k18) EV=$EVBASE/$TS-k18; BOOTN=${2:-3} ;;
    *) echo "usage: d65-vm-harness.sh k8 | k18 [boots]" >&2; exit 2 ;;
esac
mkdir -p "$EV"
LOG=$EV/driver.log
exec >> "$LOG" 2>&1
echo "[d65 $(date -u +%FT%TZ)] lane=$CMD ev=$EV"

die() { echo "[d65] FAIL: $*" | tee -a "$EV/summary.txt"; echo "D65 $CMD done: FAIL=1"; exit 1; }
info() { echo "[d65] $*"; }

# --- guards (fail fast, before any VM work) ----------------------------------
[ -x "$VXO" ] || die "no $VXO"
A=$(sha256sum "$VXO" | cut -d' ' -f1)
[ "$A" = "$VXO_SHA" ] || die "vxo.sh sha $A != pinned $VXO_SHA"
[ -f "$VAR618" ] || die "no kernel $VAR618"
A=$(sha256sum "$VAR618" | cut -d' ' -f1)
[ "$A" = "$VAR618_SHA" ] || die "var-618 sha $A != gated $VAR618_SHA"
[ "$CMD" = k8 ] && { [ -f "$K8_SRC" ] || die "no $K8_SRC"; }
[ "$CMD" = k18 ] && {
    [ -f "$K18_SRC" ] || die "no $K18_SRC"
    [ -f "$D35/d35-inject.sh" ] || die "no $D35/d35-inject.sh"
}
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

export VXO_DIR=$HOME/d65-$CMD
export VXO_SRC=$([ "$CMD" = k8 ] && echo "$K8_SRC" || echo "$K18_SRC")
export VXO_KERNEL=$VAR618
export VXO_LOGLEVEL=6
export VXO_SEED_INTRO=1
export VXO_DISPLAY=$DISPLAY_N
export VXO_SSH_PORT=$PORT
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=8 -p $PORT root@127.0.0.1"
# Same, with stdin redirected from /dev/null (-n BEFORE the destination -- after
# it would become part of the remote command). Use ONLY where nothing is piped
# INTO ssh: an ssh inside `while read ... done < list` otherwise eats the list
# after the first file (D65 runs 2-3 pulled exactly one file each time -- the
# twin of the d56 "never ssh -n when piping data" lesson).
GN="ssh -n -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=8 -p $PORT root@127.0.0.1"

vm_start() {  # bounded: vxo.sh start, then wait for guest SSH
    # NO cleanup here: vxo.sh reuses an existing copy when the source sha
    # matches (and re-copies when it does not) -- the K18 lane depends on the
    # d35-injected copy SURVIVING between boots. Lanes clean their own dir
    # once at start (the EV dir is timestamped regardless).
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
stage_file() {  # stage_file LOCAL REMOTE — pipe through ssh; verify size (D28 bug 3 lesson: no ssh -n!)
    local l=$1 r=$2
    [ -f "$l" ] || { info "MISSING local $l"; return 1; }
    cat "$l" | $G "umask 022; cat > '$r'" || { info "stage failed $r"; return 1; }
    local ls rs
    ls=$(wc -c < "$l"); rs=$($G "wc -c < '$r'" 2>/dev/null | tr -d ' \r')
    [ "$ls" = "$rs" ] || { info "stage size mismatch $r: $ls vs ${rs:-?}"; return 1; }
    return 0
}

# ================================ K8 =========================================
if [ "$CMD" = k8 ]; then
    info "k8 lane: N28 image ($K8_SRC), var-618, matrix on the VM copy"
    $G true >/dev/null 2>&1 && die "port $PORT already answers — stale VM?"
    vm_start || die "guest SSH never came up (console: $VXO_DIR/run/console.log)"
    cp "$VXO_DIR/source.txt" "$EV/source.txt" 2>/dev/null || true
    info "SSH up; waiting for the Sugar session (jarabe) to come up"
    end=$(( $(date +%s) + 300 )); ses=0
    while [ "$(date +%s)" -lt "$end" ]; do
        if $G 'ps w' 2>/dev/null | grep -q '[j]arabe'; then ses=1; break; fi
        sleep 5
    done
    [ "$ses" = 1 ] || { vm_stop; die "no jarabe process within 300 s"; }
    info "jarabe up; settling 90 s (TCG; Home burst + zygote starter)"
    sleep 90

    info "staging k8-mem tools into the guest (/root/o12-tools)"
    $G 'umask 022; mkdir -p /root/o12-tools; chmod 755 /root /root/o12-tools' 2>/dev/null
    FAIL=0
    stage_file "${K8MEM_SRC:-$MIRROR/tools/k8-mem.sh}"  /root/o12-tools/k8-mem.sh                || FAIL=1
    # pre-flight copies (session user reads these from /tmp — 644, world-readable)
    $G 'umask 022; mkdir -p /tmp/d65-tools; chmod 755 /tmp/d65-tools' 2>/dev/null
    stage_file "$MIRROR/tools/o12-session/py/session_env.py"     /tmp/d65-tools/session_env.py     || FAIL=1
    stage_file "$MIRROR/tools/o12-session/py/ensure_list_view.py" /tmp/d65-tools/ensure_list_view.py || FAIL=1
    for t in session_env.py win_count.py k16_launch_one.py ensure_list_view.py xshow.py; do
        stage_file "$MIRROR/tools/o12-session/py/$t"   "/root/o12-tools/$t"                     || FAIL=1
    done
    stage_file "$MIRROR/tools/xo-xtest.py"             /root/o12-tools/xo-xtest.py              || FAIL=1
    [ "$FAIL" = 0 ] || { vm_stop; die "tool staging failed"; }
    info "pre-flight: warming the AT-SPI tree (one ensure_list_view pass — D65 finding 1:"
    info "  the first View launch after boot can time out while the tree settles;"
    info "  run-2 showed the window can exceed a single 15 s retry, so warm first)"
    $G 'su - olpc -s /bin/sh -c "python3 /tmp/d65-tools/session_env.py /tmp/.d65-session.env"' > "$EV/preflight-env.log" 2>&1
    $G 'chmod 644 /tmp/.d65-session.env 2>/dev/null' 2>/dev/null
    $G 'su - olpc -s /bin/sh -c "set -a; . /tmp/.d65-session.env; set +a; python3 /tmp/d65-tools/ensure_list_view.py Calculate 45"' > "$EV/preflight-listview.log" 2>&1
    tail -2 "$EV/preflight-listview.log" | sed 's/^/[d65] preflight: /'

    info "running the full k8-mem matrix (K8_LABEL=VM)"
    $G 'K8_LABEL=VM sh /root/o12-tools/k8-mem.sh' > "$EV/k8-run.log" 2>&1
    KRC=$?
    info "k8-mem rc=$KRC (log: $EV/k8-run.log)"
    tail -25 "$EV/k8-run.log"

    info "pulling guest evidence (/root/k8-mem)"
    # D65 runs 1-3 lessons: (a) the guest busybox tar has NO gzip -- every
    # -z form failed; (b) an ssh cat inside `while read ... done < list` EATS
    # the list from stdin after the first file. Fix: find-based primary pull
    # with $GN (-n) cats, manifest count verified, loud PULL-FAIL lines.
    mkdir -p "$EV/guest"
    $G 'cd /root/k8-mem && find . -type f' > "$EV/guest-manifest.txt" 2>/dev/null
    NM=$(grep -c . "$EV/guest-manifest.txt" 2>/dev/null || echo 0)
    while read -r _f; do
        [ -n "$_f" ] || continue
        mkdir -p "$EV/guest/$(dirname "$_f")"
        if ! $GN "cat '/root/k8-mem/$_f'" > "$EV/guest/$_f" 2>/dev/null; then
            info "PULL-FAIL: $_f"
        fi
    done < "$EV/guest-manifest.txt"
    NL=$(find "$EV/guest" -type f 2>/dev/null | wc -l | tr -d ' ')
    info "pull: manifest=$NM local=$NL"
    { [ "$NM" -gt 0 ] 2>/dev/null && [ "$NL" -lt "$NM" ]; } && info "WARN: pull incomplete ($NL/$NM)"
    CSVF=$(ls -t "$EV"/guest/k8-mem-VM-*.csv 2>/dev/null | head -1)
    [ -n "$CSVF" ] && info "CSV: $CSVF ($(wc -l < "$CSVF") lines)"

    cp "$VXO_DIR/run/console.log" "$EV/console.log" 2>/dev/null || true
    vm_stop
    {
        echo "lane=k8 src=$K8_SRC"
        echo "k8-mem rc=$KRC"
        [ -n "$CSVF" ] && echo "csv=$CSVF rows=$(($(wc -l < "$CSVF") - 1))" || echo "csv=MISSING"
        grep -c 'scenario' "$EV/k8-run.log" 2>/dev/null | sed 's/^/scenario-lines=/'
    } >> "$EV/summary.txt"
    FAIL=0
    [ "$KRC" = 0 ] || { echo "FAIL: k8-mem exited $KRC"; FAIL=1; }
    [ -n "$CSVF" ] || { echo "FAIL: no CSV pulled back"; FAIL=1; }
    [ "$FAIL" = 0 ] && echo "D65 k8 done: FAIL=0" || { echo "D65 k8 done: FAIL=1"; exit 1; }
    echo "D65 k8 done: FAIL=0"
    exit 0
fi

# ================================ K18 =========================================
[ "$BOOTN" -ge 1 ] 2>/dev/null || die "boots must be a positive integer"
info "k18 lane: N32 image ($K18_SRC), var-618, $BOOTN cold boots, D35 method"
rm -rf "$VXO_DIR" 2>/dev/null || true   # one-time clean slate for this rehearsal (NOT between boots)

info "setup boot: create the copy + vxo.sh's own injection, then stop"
vm_start || die "setup boot: guest SSH never came up"
cp "$VXO_DIR/source.txt" "$EV/source.txt" 2>/dev/null || true
vm_stop
info "d35-injecting the copy (INIT-START marker, marked rcS, window watcher)"
D35_IMG=$VXO_DIR/rootfs.img sh "$D35/d35-inject.sh" >> "$EV/driver.log" 2>&1 \
    || die "d35-inject failed"
/sbin/debugfs -R "cat /etc/inittab" "$VXO_DIR/rootfs.img" 2>/dev/null | head -3 | grep -q 'INIT-START' \
    || die "copy lacks the INIT-START marker after d35-inject"

TIMES='/run/d35-times.log /tmp/d35-times.log'
WINLOG=/tmp/d35-windows.log
PASSBOOT=0
for i in $(seq 1 "$BOOTN"); do
    B=$EV/boot-$i
    mkdir -p "$B"
    info "boot $i/$BOOTN: starting"
    vm_start || { info "boot $i: SSH never came up"; continue; }
    cp "$VXO_DIR/run/console.log" "$B/console-pre.log" 2>/dev/null || true

    # -- boot-phase markers (guest clock) -------------------------------------
    end=$(( $(date +%s) + 240 )); mk=0
    while [ "$(date +%s)" -lt "$end" ]; do
        $G "cat $TIMES 2>/dev/null" > "$B/markers.log" 2>/dev/null && \
            grep -q 'SESSION-EXEC' "$B/markers.log" && { mk=1; break; }
        sleep 5
    done
    [ "$mk" = 1 ] || info "boot $i: WARN no SESSION-EXEC marker within 240 s"

    # -- first jarabe window, then Home = WNEW quiescence (D35 rule) ----------
    end=$(( $(date +%s) + 360 )); fw=0
    while [ "$(date +%s)" -lt "$end" ]; do
        $G "cat $WINLOG 2>/dev/null" > "$B/windows.log" 2>/dev/null
        grep -m1 'WNEW.*main\.pyc' "$B/windows.log" >/dev/null 2>&1 && { fw=1; break; }
        sleep 5
    done
    [ "$fw" = 1 ] || { info "boot $i: WARN no jarabe WNEW within 360 s"; }
    if [ "$fw" = 1 ]; then
        info "boot $i: first jarabe window seen; waiting Home quiescence (WNEW count stable 20 s — D35 rule)"
        end=$(( $(date +%s) + 300 )); home=0; prev=-1; stable=0
        while [ "$(date +%s)" -lt "$end" ]; do
            $G "cat $WINLOG 2>/dev/null" > "$B/windows.log" 2>/dev/null
            nl=$(grep -c 'WNEW' "$B/windows.log" 2>/dev/null || echo 0)
            if [ "$nl" = "$prev" ] && [ "$nl" -gt 0 ] 2>/dev/null; then
                stable=$((stable + 5))
                [ "$stable" -ge 20 ] && { home=1; break; }
            else
                stable=0
            fi
            prev=$nl
            sleep 5
        done
        [ "$home" = 1 ] || info "boot $i: WARN quiescence not reached within 300 s"
    fi

    # -- F5 to Journal ---------------------------------------------------------
    info "boot $i: staging F5 tools + session env"
    $G 'umask 022; mkdir -p /tmp/d65-tools; chmod 755 /tmp/d65-tools' 2>/dev/null
    stage_file "$MIRROR/tools/xo-xtest.py"            /tmp/d65-tools/xo-xtest.py || info "WARN: xo-xtest stage failed"
    stage_file "$MIRROR/tools/o12-session/py/session_env.py" /tmp/d65-tools/session_env.py || info "WARN: session_env stage failed"
    stage_file "$MIRROR/tools/o12-session/py/win_count.py"   /tmp/d65-tools/win_count.py   || info "WARN: win_count stage failed"
    # D65 run-1 lesson (D28 bug-1 family): the session user CANNOT write into
    # the root-owned tool dir -- session_env.py died with PermissionError on
    # /tmp/d65-tools/session.env, so every later `. session.env` failed and F5
    # was never pressed. The env file goes to /tmp directly (world-writable).
    $G 'su - olpc -s /bin/sh -c "python3 /tmp/d65-tools/session_env.py /tmp/.d65-session.env"' > "$B/session-env.log" 2>&1
    $G 'chmod 644 /tmp/.d65-session.env 2>/dev/null' 2>/dev/null
    # D65 run-2 lesson: session_env.py writes PLAIN KEY=VALUE lines (no export),
    # so the caller must source with allexport (the k8-mem as_user pattern) or
    # children see no DISPLAY (run 2: win_count NODISPLAY, xtest fell back to :0).
    $G 'su - olpc -s /bin/sh -c "set -a; . /tmp/.d65-session.env; set +a; python3 /tmp/d65-tools/win_count.py Journal"' > "$B/journal-pre.txt" 2>&1
    PREJ=$(sed -n 's/^COUNT //p' "$B/journal-pre.txt" | tail -1)
    F5EPOCH=$($G 'date +%s' 2>/dev/null)
    info "boot $i: pressing F5 (epoch $F5EPOCH; Journal windows before: ${PREJ:-?})"
    $G 'su - olpc -s /bin/sh -c "set -a; . /tmp/.d65-session.env; set +a; python3 /tmp/d65-tools/xo-xtest.py key F5"' > "$B/f5.log" 2>&1
    end=$(( $(date +%s) + 90 )); post=0
    while [ "$(date +%s)" -lt "$end" ]; do
        $G 'su - olpc -s /bin/sh -c "set -a; . /tmp/.d65-session.env; set +a; python3 /tmp/d65-tools/win_count.py Journal"' > "$B/journal-post.txt" 2>&1
        POSTJ=$(sed -n 's/^COUNT //p' "$B/journal-post.txt" | tail -1)
        NEWW=$($G "grep 'WNEW' $WINLOG 2>/dev/null | grep -i journal | wc -l" 2>/dev/null | tr -d ' \r')
        if { [ "${POSTJ:-0}" -ge 1 ] 2>/dev/null; } || [ "${NEWW:-0}" -ge 1 ] 2>/dev/null; then post=1; break; fi
        sleep 5
    done
    [ "$post" = 1 ] || info "boot $i: WARN Journal window not confirmed after F5"

    # -- tracebacks ------------------------------------------------------------
    sleep 10
    $G 'for f in /home/olpc/.sugar/shell.log*; do [ -f "$f" ] && { echo "== $f"; grep -n "Traceback" "$f" | head -5; }; done; true' > "$B/shelllog-tracebacks.txt" 2>&1
    TB=$($G 'c=0; for f in /home/olpc/.sugar/shell.log*; do [ -f "$f" ] && c=$((c+$(grep -c Traceback "$f" 2>/dev/null||echo 0))); done; echo $c' 2>/dev/null | tr -d ' \r')
    CPTB=$(grep -c 'Traceback' "$B/console-pre.log" 2>/dev/null || echo 0)
    cp "$VXO_DIR/run/console.log" "$B/console.log" 2>/dev/null || true
    sh "$VXO" shot "$B/screen.png" >> "$EV/driver.log" 2>&1 || true
    vm_stop
    {
        echo "boot=$i"
        echo "markers:"; grep -E 'INIT-START|RC-BEGIN|RC-DONE|SESSION-EXEC' "$B/markers.log" 2>/dev/null | head -8
        echo "first-jarabe-window=$(grep -m1 'WNEW.*main\.pyc' "$B/windows.log" 2>/dev/null | head -c 160)"
        echo "journal-pre=${PREJ:-?} journal-post=${POSTJ:-?} f5-confirmed=$post"
        echo "shelllog-tracebacks=${TB:-?} console-tracebacks=$CPTB"
    } > "$B/boot-summary.txt"
    cat "$B/boot-summary.txt"
    if [ "$fw" = 1 ] && [ "$post" = 1 ] && [ "${TB:-1}" = 0 ]; then
        PASSBOOT=$((PASSBOOT + 1))
    fi
done

# collect the D35 watcher's full log once at the end (last boot's is in place)
cp "$VXO_DIR/run/console.log" "$EV/console-last.log" 2>/dev/null || true
{
    echo "lane=k18 src=$K18_SRC boots=$BOOTN passed=$PASSBOOT"
    echo "kernel=var-618 ($VAR618_SHA)"
} >> "$EV/summary.txt"
cat "$EV/summary.txt"
echo "D65 k18 done: FAIL=$([ "$PASSBOOT" = "$BOOTN" ] && echo 0 || echo 1) (passed $PASSBOOT/$BOOTN)"
[ "$PASSBOOT" = "$BOOTN" ] || exit 1
exit 0