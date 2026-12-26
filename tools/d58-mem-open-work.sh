#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# d58-mem-open-work.sh — D58 (A-120): WP-19 memory with work open, VM-labelled.
# Runs ON SMARTY. Model: d57-mem.sh (capture set) + d65-vm-harness.sh (staging
# lessons) + the K15/A-79 Read-with-PDF recipe (o12 step 04).
#
# Scenario: ONE D40-seeded boot. Baseline at Home (S0), then open Write, then
# Read with a PDF (Journal ShowObject), then Terminal — one after another
# WITHOUT closing. Write/Terminal open via DIRECT launch (k8-mem.sh's D26-proven
# shape: the bundle's own exec line + SUGAR_* env, detached in-guest) — run 1
# proved the name-driven view-click path unsafe on this rootfs (stray F4/radio
# clicks closed an open activity and double-launched another; see
# workshop/reports/d58-wp19-memory-open-work-2026-12-19.md). Full memory capture after
# each stage (S0..S3): d44-mem.py PSS table + meminfo/free/swaps/zram/vmstat/
# loadavg/ps + window tree + screenshot. Headline: at which activity does swap
# start, against the SPEC's 150 MB idle figure and 256 MB total?
#
# ROOTFS CHOICE (deviation, disclosed in the report): the D56/D57/D44 baseline
# rootfs (xo1-v02chat/images/rootfs.ext4 @ 234ec37f) is GONE — the 2026-12-19
# ~15:33 PST k18 build overwrote the unsuffixed v02chat output dir (RELEASE §1:
# the next build overwrites it; the path now holds an 11-byte stub). D58
# measures on the PRESERVED v0.1-candidate input rootfs
# (sdimage-v02chat-199f048b/input/xo1-rootfs.ext4) — the production artifact
# O16 will write. S0 is re-measured in-run, so the swap-onset answer is
# internally consistent; D44/D57 idle figures are prior-run context only.
#
# Kernel: the D35/D56/D57 test kernel (qemu-d35-src bzImage) — same kernel the
# baseline measurements ran on.
#
# usage:  d58-mem-open-work.sh            (evidence under $D58_EV/<TS>/)
# Env:    D58_SRC / D58_KERNEL / D58_EV overrides; T=/tmp/d58-tools in-guest.
# Exit:   0 = all four stages captured AND all three launches opened;
#         1 = a stage or a launch failed (summary.txt says which).
set -u
[ ! -x "$HOME/qemu-fixed/bin/qemu-system-i386" ] || PATH="$HOME/qemu-fixed/bin:$PATH"   # N74: the system QEMU damages guest memory

HERE=$(cd "$(dirname "$0")" && pwd)          # ~/d58/tools
SRC=${D58_SRC:-$HOME/Build/Apps/buildroot/output/sdimage-v02chat-199f048b/input/xo1-rootfs.ext4}
KERNEL=${D58_KERNEL:-$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage}
EVBASE=${D58_EV:-$HOME/d58-results}
PORT=2222
DISPLAY_N=17
ENVF=/tmp/.d58-session.env                    # session.env in-guest (world-writable /tmp — D65 run-1)
GT=/tmp/d58-tools                             # session-user tool dir in-guest (644)
RT=/root/o12-tools                            # root tool dir in-guest (journal_open.py hardcodes it)

TS=$(date -u +%Y%m%dT%H%M%SZ)
EV=$EVBASE/d58-$TS
mkdir -p "$EV"
echo "$EV" > "$HOME/d58/current-ev.txt" 2>/dev/null || true
LOG=$EV/driver.log
exec >> "$LOG" 2>&1
echo "[d58 $(date -u +%FT%TZ)] start ev=$EV src=$SRC kernel=$KERNEL"

die() { echo "[d58] FAIL: $*" | tee -a "$EV/summary.txt"; echo "D58 done: FAIL=1"; exit 1; }
info() { echo "[d58] $*"; }

# --- guards (fail fast, before any VM work) ----------------------------------
for f in "$HERE/vxo.sh" "$HERE/xo-xtest.py" "$HERE/xwaitwin.py" \
         "$HERE/o12-session/py/session_env.py" "$HERE/o12-session/py/ensure_list_view.py" \
         "$HERE/o12-session/py/k16_launch_one.py" "$HERE/o12-session/py/win_count.py" \
         "$HERE/o12-session/py/xshow.py" "$HERE/o12-session/py/find_node.py" \
         "$HERE/o12-session/py/click_xy.py" "$HERE/o12-session/py/make_pdf.py" \
         "$HERE/o12-session/py/journal_add.py" "$HERE/o12-session/py/journal_confirm.py" \
         "$HERE/o12-session/py/journal_open.py" "$HERE/d44-mem.py" \
         "$HERE/d58-guest-read-pdf.sh"; do
    [ -f "$f" ] || die "missing staged tool $f"
done
[ -f "$SRC" ] || die "no rootfs source $SRC"
[ -f "$KERNEL" ] || die "no kernel $KERNEL"
for c in qemu-system-i386 ssh sha256sum xwd; do
    command -v "$c" >/dev/null || die "$c not found"
done
if ps -eo args | grep -q 'qemu-system-i38[6]'; then
    die "a qemu-system-i386 is already running; stop it first (sole-worker)"
fi
[ -e "/tmp/.X11-unix/X$DISPLAY_N" ] && die "display :$DISPLAY_N busy"
if command -v nc >/dev/null && nc -z 127.0.0.1 "$PORT" 2>/dev/null; then
    die "port $PORT busy"
fi

# provenance: sha every input (both ends verified at transfer time on the Pi)
{
    echo "D58 WP-19 memory-with-work-open — $(date -u) UTC (VM; TCG, no geode/touchpad/Wi-Fi/audio)"
    echo "rootfs src: $SRC"
    sha256sum "$SRC"
    echo "kernel:     $KERNEL"
    sha256sum "$KERNEL"
    echo "tool shas:"
    sha256sum "$HERE/vxo.sh" "$HERE/d44-mem.py" "$HERE/d58-guest-read-pdf.sh" \
              "$HERE"/o12-session/py/*.py "$HERE/xo-xtest.py" "$HERE/xwaitwin.py" 2>/dev/null
} > "$EV/context.txt" 2>&1

export VXO_DIR=$HOME/d58-vm
export VXO_SRC=$SRC
export VXO_KERNEL=$KERNEL
export VXO_LOGLEVEL=6
export VXO_SEED_INTRO=1
export VXO_DISPLAY=$DISPLAY_N
export VXO_SSH_PORT=$PORT
V="$HERE/vxo.sh"
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=8 -p $PORT root@127.0.0.1"
# -n BEFORE the destination: an ssh inside `while read ... done < list` otherwise
# eats the list after the first file (D65 runs 2-3 lesson). Only where nothing
# is piped INTO ssh.
GN="ssh -n -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=8 -p $PORT root@127.0.0.1"

rm -rf "$VXO_DIR" 2>/dev/null || true   # fresh VM dir for this run (in-script; the harness owns it)

vm_start() {  # vxo.sh start (copy+inject+D40 seed), then wait for guest SSH
    sh "$V" start >> "$EV/driver.log" 2>&1 || return 1
    local end=$(( $(date +%s) + 300 ))
    while [ "$(date +%s)" -lt "$end" ]; do
        $G true >/dev/null 2>&1 && return 0
        sleep 5
    done
    return 1
}
vm_stop() {
    sh "$V" stop >> "$EV/driver.log" 2>&1 || true
    sleep 2
    if [ -f "$VXO_DIR/run/qemu.pid" ]; then
        local p; p=$(cat "$VXO_DIR/run/qemu.pid" 2>/dev/null)
        [ -n "$p" ] && kill -0 "$p" 2>/dev/null && { kill "$p" 2>/dev/null; sleep 3; kill -9 "$p" 2>/dev/null || true; }
    fi
    rm -f "$VXO_DIR/run/qemu.pid" 2>/dev/null || true
}
trap 'vm_stop' EXIT

stage_file() {  # stage_file LOCAL REMOTE — pipe through ssh; verify size (D28 bug 3: no ssh -n here)
    local l=$1 r=$2 ls rs
    [ -f "$l" ] || { info "MISSING local $l"; return 1; }
    cat "$l" | $G "umask 022; cat > '$r'" || { info "stage failed $r"; return 1; }
    ls=$(wc -c < "$l"); rs=$($G "wc -c < '$r'" 2>/dev/null | tr -d ' \r')
    [ "$ls" = "$rs" ] || { info "stage size mismatch $r: $ls vs ${rs:-?}"; return 1; }
    return 0
}

# ================================ boot =========================================
info "booting: fresh sparse copy of $SRC + vxo.sh injection + D40 seed"
$G true >/dev/null 2>&1 && die "port $PORT already answers — stale VM?"
vm_start || die "guest SSH never came up (console: $VXO_DIR/run/console.log)"
cp "$VXO_DIR/source.txt" "$EV/source.txt" 2>/dev/null || true
info "guest SSH up; waiting for the Sugar session (jarabe)"
end=$(( $(date +%s) + 300 )); ses=0
while [ "$(date +%s)" -lt "$end" ]; do
    if $G 'ps w' 2>/dev/null | grep -q '[j]arabe'; then ses=1; break; fi
    sleep 5
done
[ "$ses" = 1 ] || die "no jarabe process within 300 s"
info "jarabe up; settle gate (d57 method: >=55 s, load1 < 0.5 twice >=10 s apart, datastore index quiescent)"

# settle gate (d57-mem.sh, verbatim method)
t0=$SECONDS
prev_idx=-1; idx_stable=0; low_load=0; prev_load=""; prev_t=0; el=0; l1=""
while [ $((SECONDS - t0)) -lt 420 ]; do
    el=$((SECONDS - t0))
    l1=$($G "cat /proc/loadavg" 2>/dev/null | awk '{print $1}')
    ix=$($G "grep -c 'Index updating' /home/olpc/.sugar/default/logs/datastore.log 2>/dev/null || echo 0" 2>/dev/null)
    now=$(date +%s)
    if [ -n "$prev_load" ] && [ $((now - prev_t)) -ge 10 ]; then
        if awk "BEGIN{exit !($l1 < 0.5 && $prev_load < 0.5)}"; then low_load=1; else low_load=0; fi
        prev_load=$l1; prev_t=$now
    else
        prev_load=$l1; prev_t=$now
    fi
    if [ "$ix" = "$prev_idx" ]; then idx_stable=$((idx_stable + 3)); else idx_stable=0; prev_idx=$ix; fi
    if [ $el -ge 55 ] && [ "$low_load" = 1 ] && [ "$idx_stable" -ge 15 ]; then
        info "settle gate MET at +${el}s (load1=$l1, index lines=$ix stable ${idx_stable}s)"
        break
    fi
    sleep 3
done
[ $el -lt 420 ] || info "WARN: settle gate timeout at 420s (load1=$l1 idx=$ix) — capturing anyway"
echo "settle: el=${el}s load1=$l1 idx_lines=$ix stable=${idx_stable}s" >> "$EV/context.txt"

# ============================ stage the tools ==================================
info "staging tools into the guest ($RT root dir + $GT session-user dir)"
$G "umask 022; mkdir -p $RT $GT /tmp/d58-ev; chmod 755 /root $RT $GT; chmod 644 $ENVF 2>/dev/null; true" 2>/dev/null
FAIL=0
for t in session_env ensure_list_view k16_launch_one win_count xshow find_node click_xy make_pdf journal_add journal_confirm journal_open; do
    stage_file "$HERE/o12-session/py/$t.py" "$RT/$t.py" || FAIL=1
    stage_file "$HERE/o12-session/py/$t.py" "$GT/$t.py" || FAIL=1
done
stage_file "$HERE/xo-xtest.py"  "$RT/xo-xtest.py" || FAIL=1
stage_file "$HERE/xwaitwin.py"  "$RT/xwaitwin.py" || FAIL=1
stage_file "$HERE/d58-guest-read-pdf.sh" "$GT/d58-guest-read-pdf.sh" || FAIL=1
# d44-mem.py: sha-verified both ends (d57 pattern — it produces the headline numbers)
src_sha=$(sha256sum "$HERE/d44-mem.py" | awk '{print $1}')
cat "$HERE/d44-mem.py" | $G "cat > /tmp/d44-mem.py"
dst_sha=$($G "sha256sum /tmp/d44-mem.py" 2>/dev/null | awk '{print $1}')
[ "$src_sha" = "$dst_sha" ] || { info "d44-mem.py staging sha mismatch ($src_sha vs $dst_sha)"; FAIL=1; }
$G "chmod 755 $GT/*.py $RT/*.py $GT/d58-guest-read-pdf.sh 2>/dev/null; chmod 644 $GT/*.py; true" 2>/dev/null
[ "$FAIL" = 0 ] || die "tool staging failed"
info "tools staged (d44-mem.py sha ${src_sha:0:16}... OK both ends)"

# session env (root -> /tmp, world-readable; session_env.py output is plain
# plain KEY-then-VALUE lines so callers MUST source with set -a — D65 run-2 lesson)
$G "su - olpc -s /bin/sh -c 'python3 $GT/session_env.py $ENVF'" > "$EV/session-env.log" 2>&1
$G "chmod 644 $ENVF 2>/dev/null" 2>/dev/null
$G "test -s $ENVF" 2>/dev/null || die "session_env.py produced no env (session-env.log)"
info "session env captured"

# NO AT-SPI/view pre-flight in run 2 (run-1 finding): ensure_list_view's F4 +
# "List view" radio hunt misbehaved on this rootfs — it landed the Frame on the
# EMPTY Journal view (screenshot evidence; a stale-extents click left the Sort
# dropdown open), every name-driven launch NOTFOUNDed, and the stray clicks then
# CLOSED the ShowObject-opened Read window and DOUBLE-launched Terminal (two
# TerminalActivity processes, run-1 PSS table). Direct launch (below) is
# view-independent and cannot disturb the Frame. The run-1 evidence stays under
# the previous EV dir; both runs are reported.

# ============================== capture function ===============================
# capture STAGE — the full d57 capture set + epochs, into $EV/<stage>-*.
capture() {
    st=$1
    info "capture $st"
    $G "python3 /tmp/d44-mem.py" > "$EV/pss-$st.txt" 2> "$EV/pss-$st.err"
    $G 'echo ==MEMINFO==; cat /proc/meminfo; echo ==FREE==; free; echo ==SWAPS==; cat /proc/swaps; echo ==ZRAM==; for f in orig_data_size compr_data_size mem_used_total num_pages; do echo -n "$f: "; cat /sys/block/zram0/$f 2>/dev/null || echo n/a; done; echo ==ZRAMSYS==; ls /sys/block/zram0/ 2>/dev/null; cat /sys/block/zram0/mm_stat 2>/dev/null; echo ==VMSTAT==; grep -E "^pswp(in|out) " /proc/vmstat; echo ==LOADAVG==; cat /proc/loadavg' > "$EV/caps-$st.txt" 2>&1
    $G 'ps auxww 2>/dev/null || ps' > "$EV/ps-$st.txt" 2>&1
    DISPLAY=:$DISPLAY_N xwininfo -root -tree > "$EV/windows-$st.txt" 2>&1
    sh "$V" shot "$EV/$st.png" >> "$EV/driver.log" 2>&1 || info "WARN: screenshot $st failed"
    { echo "host_utc=$(date -u +%FT%TZ)"; echo "guest_epoch=$($G 'date +%s' 2>/dev/null | tr -d ' \r')"; } > "$EV/epoch-$st.txt"
    echo "[$(date -u +%H:%M:%S)] captured $st"
}

# direct_launch DN BD — reproduce activityfactory._create_activity (the D26-proven
# shape k8-mem.sh's direct path uses): cwd=bundle, SUGAR_* env, the bundle's own
# exec line + -b <bundle_id> + -a <generated dot-free aid>, detached in-guest
# (setsid+nohup, output to a pulled log), client PID found via /proc cmdline,
# window confirmed by win_count on the bundle id. View-independent — run 1 proved
# the view-click path unsafe on this rootfs (see the pre-flight note above).
# Two attempts; every attempt logged (A-144 §2: per-attempt, first-attempt
# failures counted as a result). Sets nothing global; returns the window count.
direct_launch() {
    DN=$1; BD=$2; A=1
    BUNDLE="/usr/share/sugar/activities/$BD.activity"
    $G "test -d '$BUNDLE'" 2>/dev/null || { info "direct $DN: no bundle at $BUNDLE"; return 1; }
    BID=$($G "sed -n 's/^bundle_id[[:space:]]*=[[:space:]]*//p' '$BUNDLE/activity/activity.info' | head -1" 2>/dev/null | tr -d ' \r')
    EXEC=$($G "sed -n 's/^exec[[:space:]]*=[[:space:]]*//p' '$BUNDLE/activity/activity.info' | head -1" 2>/dev/null | tr -d ' \r')
    ARGS=$(printf '%s' "$EXEC" | sed 's/^sugar-activity3[[:space:]]*//')
    [ -n "$BID" ] && [ -n "$ARGS" ] || { info "direct $DN: cannot parse activity.info (bid='$BID' exec='$EXEC')"; return 1; }
    # -a: a dotted activity id kills the child (dbus path elements reject '.',
    # D28 dry-run finding 5) — generate a dot-free one like k8-mem does.
    AID=$(printf '%s%s' "$(date +%s)" "$RANDOM" | sha1sum | cut -d' ' -f1)
    AROOT="/home/olpc/.sugar/default/$BID"
    $G "mkdir -p '$AROOT/instance' '$AROOT/data' '$AROOT/tmp'; chown -R olpc '$AROOT' 2>/dev/null; true" 2>/dev/null
    while [ $A -le 2 ]; do
        info "direct launch $DN ($BID): attempt $A"
        # run-2 finding: /tmp/d58-ev is root:root 755 — olpc cannot create the
        # launch log there, and the failed redirect kills the command BEFORE
        # python ever runs (two 240 s TIMEOUTs, empty logs, no activity log in
        # the guest — dmesg clean). Pre-create the log as root, owned by olpc.
        # Also: the su/sh wrapper cmdlines carry the whole -b string and briefly
        # match a naive pid search (run 2 "found" pids that were never clients),
        # so require comm=python3 when locating the real client.
        # run-3 finding: the launch line MUST source the session env first —
        # without DISPLAY/DBUS_SESSION_BUS_ADDRESS, Gtk.IconTheme.get_default()
        # returns None and sugar3's Activity.__init__ dies with
        # "'NoneType' object has no attribute 'append_search_path'"
        # (activity.py:341; the launch log shows the GDK_IS_SCREEN assertion
        # first). k8-mem's as_user has always sourced the session env
        # ("set -a; . SESSION_ENV; set +a"); this line had not.
        $G "touch '/tmp/d58-ev/launch-$DN-a$A.log'; chown olpc '/tmp/d58-ev/launch-$DN-a$A.log'" 2>/dev/null
        T0=$(date +%s)
        $G "su - olpc -s /bin/sh -c 'set -a; . $ENVF; set +a; cd \"$BUNDLE\" && export SUGAR_BUNDLE_PATH=\"$BUNDLE\" SUGAR_BUNDLE_ID=\"$BID\" SUGAR_ACTIVITY_ROOT=\"$AROOT\" && export PATH=\"$BUNDLE/bin:\$PATH\" && setsid nohup /usr/bin/python3 /usr/bin/sugar-activity3 $ARGS -b \"$BID\" -a \"$AID\" > /tmp/d58-ev/launch-$DN-a$A.log 2>&1 < /dev/null &'" 2>/dev/null
        CPID=""
        E=$(( $(date +%s) + 15 ))
        while [ "$(date +%s)" -lt "$E" ]; do
            CPID=$($G "for p in /proc/[0-9]*; do [ \"\$(cat \$p/comm 2>/dev/null)\" = python3 ] && tr '\\0' ' ' < \$p/cmdline 2>/dev/null | grep -q -- ' -b $BID' && { echo \${p#/proc/}; break; }; done" 2>/dev/null | tr -d ' \r' | head -1)
            [ -n "$CPID" ] && break
            sleep 2
        done
        info "direct $DN: client pid ${CPID:-unfound}; waiting for the window (bundle-id needle, <=240 s)"
        N=""
        E=$(( $(date +%s) + 240 ))
        while [ "$(date +%s)" -lt "$E" ]; do
            N=$($G "su - olpc -s /bin/sh -c 'set -a; . $ENVF; set +a; python3 $GT/win_count.py $BID'" 2>/dev/null | sed -n 's/^COUNT //p' | tail -1)
            [ "${N:-0}" -ge 1 ] 2>/dev/null && break
            sleep 3
        done
        T1=$(date +%s)
        echo "direct,$DN,$BID,$(( T1 - T0 ))s,pid=${CPID:-unfound},attempt=$A,windows=${N:-0}" >> "$EV/launch-timings.csv"
        if [ "${N:-0}" -ge 1 ] 2>/dev/null; then
            info "direct $DN: window up in $(( T1 - T0 ))s (pid ${CPID:-?}, aid $AID)"
            return 0
        fi
        info "direct $DN: TIMEOUT after $(( T1 - T0 ))s on attempt $A (pid ${CPID:-unfound})"
        A=$((A + 1))
    done
    return 1
}

LAUNCH_FAIL=0

# ================================ S0: Home idle ================================
capture home
BASE_PSS=$(grep '^#TOTALS' "$EV/pss-home.txt" | awk -F'\t' '{print $2}' | tr -dc '0-9')
BASE_MA=$($G "awk '/^MemTotal:/{t=\$2} /^MemAvailable:/{a=\$2} END{print t-a}' /proc/meminfo" 2>/dev/null | tr -d ' \r')
info "S0 home idle: total PSS=${BASE_PSS:-?} kB, MemTotal-MemAvailable=${BASE_MA:-?} kB"

# ================================ S1: Write open ===============================
# Write's bundle dir is Write.activity (bundle_id org.laptop.AbiWordActivity —
# Write IS AbiWord on this line); direct_launch confirms the window itself.
if direct_launch Write Write; then
    info "Write: open (direct launch)"
else
    info "WARN: Write did not open (both direct attempts timed out)"
    LAUNCH_FAIL=1
fi
sleep 30   # settle (TCG: the activity finishes importing while we wait)
capture write

# ========================== S2: Read with a PDF ================================
# K15/A-79 recipe, guest-side (quoting lives in the guest script): make_pdf ->
# Gio mime pre-check (fail-closed) -> journal_add -> dedup confirm ->
# journal_open (ShowObject primary, row-click fallback) -> Read log clean.
info "Read-with-PDF leg (d58-guest-read-pdf.sh, in-guest)"
$G "sh $GT/d58-guest-read-pdf.sh" > "$EV/read-pdf.log" 2>&1
RPRC=$?
tail -15 "$EV/read-pdf.log" | sed 's/^/[d58] rp: /'
if [ "$RPRC" != 0 ]; then
    info "WARN: Read-with-PDF leg failed (rc=$RPRC) — stage still captured, disclosed"
    LAUNCH_FAIL=1
fi
sleep 30
capture read

# ============================== S3: Terminal open ==============================
if direct_launch Terminal Terminal; then
    info "Terminal: open (direct launch)"
else
    info "WARN: Terminal did not open (both direct attempts timed out)"
    LAUNCH_FAIL=1
fi
sleep 30
capture terminal

# everything stays open — final census
# run-4 fix: Write's window properties carry the bundle id org.laptop.AbiWordActivity;
# the substring "WriteActivity" matches nothing in them (run 4's census read
# WriteActivity: 0 while the window tree plainly showed "Write Activity" open).
$G "su - olpc -s /bin/sh -c 'set -a; . $ENVF; set +a; for a in AbiWordActivity ReadActivity Terminal; do echo -n \"\$a: \"; python3 $GT/win_count.py \$a | sed -n \"s/^COUNT //p\" | tail -1; done'" > "$EV/final-windows.txt" 2>&1
info "final window census:"; sed 's/^/[d58]   /' "$EV/final-windows.txt"

# tracebacks sanity (shell.log*)
$G 'c=0; for f in /home/olpc/.sugar/shell.log*; do [ -f "$f" ] && c=$((c+$(grep -c Traceback "$f" 2>/dev/null||echo 0))); done; echo "shelllog-tracebacks=$c"' > "$EV/tracebacks.txt" 2>&1
info "$(cat "$EV/tracebacks.txt")"

cp "$VXO_DIR/run/console.log" "$EV/console.log" 2>/dev/null || true
tail -40 "$EV/console.log" > "$EV/guest-console-tail.txt" 2>/dev/null || true

# ============================ pull guest evidence ==============================
# D65 runs 1-3 lessons: find-based manifest + $GN cats (busybox tar has no
# gzip; ssh inside `while read` eats the list without -n).
mkdir -p "$EV/guest"
$G 'cd /tmp/d58-ev 2>/dev/null && find . -type f' > "$EV/guest-manifest.txt" 2>/dev/null
NM=$(grep -c . "$EV/guest-manifest.txt" 2>/dev/null || echo 0)
while read -r _f; do
    [ -n "$_f" ] || continue
    mkdir -p "$EV/guest/$(dirname "$_f")"
    if ! $GN "cat '/tmp/d58-ev/$_f'" > "$EV/guest/$_f" 2>/dev/null; then
        info "PULL-FAIL: $_f"
    fi
done < "$EV/guest-manifest.txt"
NL=$(find "$EV/guest" -type f 2>/dev/null | wc -l | tr -d ' ')
info "pull: manifest=$NM local=$NL"

vm_stop

# ================================ summary ======================================
sum_stage() { # sum_stage STAGE -> "pss_kb mtma_kb swapfree_kb zram_orig_kb pswpout"
    st=$1
    pss=$(grep '^#TOTALS' "$EV/pss-$st.txt" 2>/dev/null | awk -F'\t' '{print $2}' | tr -dc '0-9')
    mtma=$(awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} END{print t-a}' "$EV/caps-$st.txt" 2>/dev/null)
    swu=$(awk '/^SwapTotal:/{t=$2} /^SwapFree:/{f=$2} END{print t-f}' "$EV/caps-$st.txt" 2>/dev/null)
    zo=$(awk -F': ' '/^orig_data_size:/{print $2}' "$EV/caps-$st.txt" 2>/dev/null)
    po=$(awk '/^pswpout /{print $2}' "$EV/caps-$st.txt" 2>/dev/null | head -1)
    echo "${pss:-?} ${mtma:-?} ${swu:-?} ${zo:-?} ${po:-?}"
}
{
    echo "=== D58 summary — WP-19 memory with work open (VM) ==="
    echo "rootfs: 199f048b input (baseline 234ec37f lost — see header); kernel: qemu-d35-src"
    echo "stages: home(S0) write(S1) read(S2) terminal(S3) — all open at S3"
    echo ""
    echo "stage      sumPSS_kB  MemTot-MemAvail_kB  SwapUsed_kB  zram_orig_bytes  pswpout_cum"
    for st in home write read terminal; do
        printf '%-10s %s\n' "$st" "$(sum_stage $st)"
    done
    echo ""
    echo "key processes per stage (PSS/RSS kB, pid, cmdline — d44-mem.py table fields):"
    for st in home write read terminal; do
        for pat in "jarabe.main" "org.laptop.AbiWordActivity" "org.laptop.sugar.ReadActivity" "org.laptop.Terminal" "datastore-service"; do
            grep -F "$pat" "$EV/pss-$st.txt" 2>/dev/null | awk -F'\t' -v st="$st" -v pat="$pat" '{printf "  %-8s | %-28s PSS=%-7s RSS=%-7s pid=%-6s %s\n", st, pat, $1, $2, $5, substr($7,1,52)}'
        done
    done
    echo ""
    echo "launch attempts: $(grep -c 'attempt' "$EV/driver.log" 2>/dev/null || echo '?') logged"
    echo "read-pdf rc=$RPRC; launch failures flagged: $LAUNCH_FAIL"
    cat "$EV/tracebacks.txt" 2>/dev/null
} > "$EV/summary.txt"
cat "$EV/summary.txt"

if [ "$LAUNCH_FAIL" = 0 ] && [ "$RPRC" = 0 ]; then
    echo "D58 done: FAIL=0"
    exit 0
else
    echo "D58 done: FAIL=1 (launch_fail=$LAUNCH_FAIL read_pdf_rc=$RPRC)"
    exit 1
fi