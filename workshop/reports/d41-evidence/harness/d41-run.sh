#!/bin/bash
# d41-run.sh PHASE — D41: Journal open time on a D40-seeded boot (all VM).
#
#   PHASE=seed    : VM stopped; seed 200 Journal entries into
#                   ~/vxo-d40/rootfs.img (debugfs, layout v6, NO index ->
#                   the first Journal open pays service start + rebuild +
#                   paint; identical cold state every boot thanks to
#                   qemu -snapshot).
#   PHASE=run1..3 : boot the seeded copy, settle on Home, verify the intro
#                   seed read-back, pre-walk baseline (expect 0 rows), arm
#                   the 0.1 s window poller, press F5, walk AT-SPI until 200
#                   seeded rows (one retry press if needed), collect, stop.
#   PHASE=all     : seed run1 run2 run3, sequentially.
#
# Lineage: D35 inject family + D36 seed/winpoll + D40 intro seed. Ledger
# lessons applied: mkdir -m 755 + chmod 644 (guest umask 077), session.env
# at the D35 path, set -a sourcing on every fallback, staged-size
# verification (cat|ssh silent-empty trap), python3 guest timestamps.
# Evidence: ~/d41-results/<phase>-<ts>/ ; driver log ~/d41/d41-driver.log.
set -u
PHASE=${1:?usage: d41-run.sh seed|run1|run2|run3|all}

VXO=$HOME/d41/vxo.sh                    # copy of the repo tools/vxo.sh
export VXO_DIR=$HOME/vxo-d40
export VXO_SRC=$HOME/Build/Apps/buildroot/output/xo1-v02chat/images/rootfs.ext4
export VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
O12PY=$HOME/Build/Apps/xweetx/tools/o12-session/py
XT=$HOME/Build/Apps/xweetx/tools/xo-xtest.py
D41=$HOME/d41
D36T=$HOME/d36
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"
TS=$(date -u +%Y%m%dT%H%M%SZ)
EV=$HOME/d41-results/$PHASE-$TS
mkdir -p "$EV"
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$EV/driver.log" >> "$D41/d41-driver.log"; }
now() { date +%s.%N; }
since_t0() { awk -v a="$1" -v b="$(cat "$EV/host-t0.txt")" 'BEGIN{printf "%.1f", a-b}'; }

wait_ssh() {
    local i=0
    while [ $i -lt 180 ]; do
        if $G 'true' 2>/dev/null; then
            now > "$EV/host-ssh-up.txt"
            $G 'cat /proc/uptime' > "$EV/guest-anchor-uptime.txt" 2>/dev/null || true
            log "guest ssh up after ${i}s (t0+$(since_t0 "$(cat "$EV/host-ssh-up.txt")")s)"
            return 0
        fi
        sleep 1; i=$((i + 1))
    done
    log "FAIL: guest ssh never came up"
    return 1
}

stage_tools() {
    $G 'mkdir -m 755 -p /tmp/d41-tools /tmp/d35-ev' 2>/dev/null || return 1
    st() {
        cat "$2" | $G "cat > /tmp/d41-tools/$1" 2>/dev/null || { log "WARN stage $1"; return 1; }
    }
    st session_env.py "$O12PY/session_env.py"      || return 1
    st xo-xtest.py "$XT"                            || return 1
    st d36-winpoll.py "$D36T/d36-winpoll.py"        || return 1
    st d36-as-olpc.sh "$D36T/d36-as-olpc.sh"        || return 1
    st d36-tree.py "$D36T/d36-tree.py"              || return 1
    st d41-rows.py "$D41/d41-rows.py"               || return 1
    st d41-press-guest.sh "$D41/d41-press-guest.sh" || return 1
    $G 'chmod 644 /tmp/d41-tools/* 2>/dev/null; true'
    $G 'wc -c /tmp/d41-tools/*' > "$EV/staged-sizes.txt" 2>&1
    local bad
    bad=$(awk '$1 == 0 {print $2}' "$EV/staged-sizes.txt")
    if [ -n "$bad" ]; then log "FAIL: zero-byte staged files: $bad"; return 1; fi
    log "staged ok: $(tr '\n' ' ' < "$EV/staged-sizes.txt" | sed 's|/tmp/d41-tools/||g' | cut -c1-180)"
    return 0
}

capture_session_env() {
    $G 'python3 /tmp/d41-tools/session_env.py /tmp/d35-ev/session.env >/tmp/d41-tools/session-capture.txt 2>&1
chmod 644 /tmp/d35-ev/session.env 2>/dev/null
chmod 755 /tmp/d35-ev /tmp/d41-tools 2>/dev/null
echo "DISPLAY-lines: $(grep -c DISPLAY /tmp/d35-ev/session.env 2>/dev/null)"
head -1 /tmp/d41-tools/session-capture.txt' > "$EV/session-env.txt" 2>&1 || return 1
    if ! grep -q "DISPLAY-lines: [1-9]" "$EV/session-env.txt"; then
        log "FAIL: session.env has no DISPLAY"; return 1
    fi
    log "session.env captured with DISPLAY"
}

rows_walk() {   # -> one ROWS line (olpc route, root fallback with set -a)
    local out
    out=$($G "sh /tmp/d41-tools/d36-as-olpc.sh \"python3 /tmp/d41-tools/d41-rows.py\"" 2>/dev/null | grep -E "^ROWS")
    if [ -z "$out" ]; then
        out=$($G 'set -a; . /tmp/d35-ev/session.env 2>/dev/null; set +a; python3 /tmp/d41-tools/d41-rows.py' 2>/dev/null | grep -E "^ROWS")
    fi
    echo "${out:-ROWS NONE}"
}

seed_readback() {
    $G 'su olpc -c "GSETTINGS_BACKEND=keyfile gsettings get org.sugarlabs.user nick; GSETTINGS_BACKEND=keyfile gsettings get org.sugarlabs.user group-label"' > "$EV/seed-readback.txt" 2>&1 || true
    log "seed readback: $(tr '\n' ' ' < "$EV/seed-readback.txt")"
}

do_seed() {
    TS=$(date -u +%Y%m%dT%H%M%SZ); EV=$HOME/d41-results/seed-$TS; mkdir -p "$EV"
    log "=== D41 seed: 200 entries into $VXO_DIR/rootfs.img ==="
    $VXO stop >/dev/null 2>&1 || true
    sleep 2
    if ps aux | grep -q "[q]emu-system"; then log "FAIL: qemu still running"; return 1; fi
    python3 "$D41/d41-seed.py" "$VXO_DIR/rootfs.img" > "$EV/seed.log" 2>&1
    local rc=$?
    tail -6 "$EV/seed.log" | tee -a "$EV/driver.log"
    [ $rc -eq 0 ] || { log "FAIL: seed rc=$rc"; return 1; }
    grep -q "D41 SEED DONE" "$EV/seed.log" || { log "FAIL: seed marker absent"; return 1; }
    date -u +%FT%TZ > "$HOME/d41/seeded.marker"
    log "seed done: $EV"
}

do_run() {
    local N=$1
    TS=$(date -u +%Y%m%dT%H%M%SZ); EV=$HOME/d41-results/run$N-$TS; mkdir -p "$EV"
    log "=== D41 run $N ==="
    [ -f "$VXO_DIR/rootfs.img" ] || { log "FAIL: no seeded copy"; return 1; }
    [ -f "$HOME/d41/seeded.marker" ] || { log "FAIL: no seed marker (run seed first)"; return 1; }
    $VXO stop >/dev/null 2>&1 || true
    sleep 2
    now > "$EV/host-t0.txt"
    log "launch (host t0=$(cat "$EV/host-t0.txt"))"
    $VXO start >> "$EV/driver.log" 2>&1 || { log "FAIL: vxo start"; return 1; }
    wait_ssh || { $VXO stop >/dev/null 2>&1; return 1; }

    local i=0
    while [ $i -lt 120 ]; do
        if $G 'ps w' 2>/dev/null | grep -q 'jarabe.main'; then break; fi
        i=$((i + 1)); sleep 1
    done
    now > "$EV/host-jarabe-up.txt"
    log "jarabe.main present at t0+$(since_t0 "$(cat "$EV/host-jarabe-up.txt")")s"
    log "settling 20 s (home burst + AT-SPI registry)"
    sleep 20

    stage_tools || { $VXO stop >/dev/null 2>&1; return 1; }
    capture_session_env || { $VXO stop >/dev/null 2>&1; return 1; }
    seed_readback

    rows_walk > "$EV/pre-rows.txt" 2>&1
    log "pre-F5 baseline: $(head -1 "$EV/pre-rows.txt")"
    if grep -qE "^ROWS [1-9]" "$EV/pre-rows.txt"; then
        log "WARN: rows present before F5 (-snapshot leak?) — labelled, continuing"
    fi

    log "F5 measurement (attempt a)"
    timeout 200 $G 'sh /tmp/d41-tools/d41-press-guest.sh r'"$N" > "$EV/press.log" 2>&1
    grep -E "PRE-PRESS|POST-PRESS" "$EV/press.log" | tee -a "$EV/driver.log"

    local hs out he cnt painted=""
    i=0
    while [ $i -lt 15 ]; do
        hs=$(now)
        out=$(rows_walk)
        he=$(now)
        echo "walk-a $i host-start=$hs host-end=$he :: $out" | tee -a "$EV/rows-loop.log"
        cnt=$(echo "$out" | awk '/^ROWS/{print $2}')
        if [ -n "$cnt" ] && [ "$cnt" -ge 200 ]; then painted="$hs"; break; fi
        i=$((i + 1)); sleep 1
    done
    if [ -n "$painted" ]; then
        log "200 rows first seen by walk starting host t=$painted"
    else
        log "no 200 rows after 15 walks — one retry press (attempt b)"
        timeout 60 $G 'su olpc -c "set -a; . /tmp/d35-ev/session.env; set +a; python3 /tmp/d41-tools/xo-xtest.py key F5"' > "$EV/press-b.log" 2>&1 || true
        i=0
        while [ $i -lt 10 ]; do
            hs=$(now)
            out=$(rows_walk)
            he=$(now)
            echo "walk-b $i host-start=$hs host-end=$he :: $out" | tee -a "$EV/rows-loop.log"
            cnt=$(echo "$out" | awk '/^ROWS/{print $2}')
            if [ -n "$cnt" ] && [ "$cnt" -ge 200 ]; then painted="$hs (attempt b)"; break; fi
            i=$((i + 1)); sleep 1
        done
        [ -n "$painted" ] && log "attempt b: 200 rows at host t=$painted" || log "FAIL: attempt b also without 200 rows"
    fi

    log "--- collection ---"
    sleep 3
    $G 'cat /tmp/d41-winp-r'"$N"'.log 2>/dev/null' > "$EV/winpoll.log" 2>&1 || true
    $VXO shot "$EV/screen-post.png" >> "$EV/driver.log" 2>&1 || log "WARN: shot failed"
    $G 'ps w | grep -E "datastore" | grep -v grep; echo ---; cat /home/olpc/.sugar/default/logs/datastore.log 2>/dev/null; echo ---; cut -d" " -f1 /proc/uptime' > "$EV/ds-state.txt" 2>&1 || true
    $G 'cat /tmp/d35-times.log /run/d35-times.log 2>/dev/null' | grep "^D35T" > "$EV/guest-d35-times.log" 2>/dev/null || true
    $G 'cat /tmp/d35-windows.log 2>/dev/null' > "$EV/guest-d35-windows.log" 2>&1 || true
    $G 'cat /home/olpc/.sugar/default/logs/*/shell.log 2>/dev/null | tail -20' > "$EV/guest-shell.log" 2>&1 || true
    cp "$VXO_DIR/run/console.log" "$EV/console.log" 2>/dev/null || true
    $VXO stop >> "$EV/driver.log" 2>&1 || true
    log "run $N collected: $EV (winpoll NEW lines: $(grep -c 'WINPOLL.*NEW' "$EV/winpoll.log" 2>/dev/null))"
}

case "$PHASE" in
    seed) do_seed ;;
    run1) do_run 1 ;;
    run2) do_run 2 ;;
    run3) do_run 3 ;;
    all)  do_seed && do_run 1 && do_run 2 && do_run 3 ;;
    *) echo "FAIL: phase must be seed|run1|run2|run3|all"; exit 1 ;;
esac