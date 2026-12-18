#!/bin/sh
# d40-run.sh PHASE — D40 proof boot(s) on smarty (D35 harness family).
#
#   PHASE=seed-smoke : fresh throwaway copy + VXO_SEED_INTRO=1 (the repo
#                      tools/vxo.sh option), one boot; verify the seeded
#                      state reads back, AT-SPI shows NO intro needles,
#                      screenshot. Proves the option end-to-end.
#   PHASE=measured   : D35-instrumented boot (d35-inject.sh with D35_IMG)
#                      on the SAME seeded copy: window-level timeline vs the
#                      D35 baselines + AT-SPI no-intro + screenshot. This is
#                      the row's proof ("a fresh -snapshot boot reaches Home
#                      with no intro window ... and the D35 window-level
#                      Home time holds").
#
# Everything lands under ~/vxo-d40 + ~/d40-results/<phase>-<ts>/; the source
# image and ~/vxo are never touched. All numbers are VM numbers.
set -u
PHASE=${1:?usage: d40-run.sh seed-smoke|measured}

VXO=$HOME/d40/vxo.sh                      # byte-identical copy of the repo tools/vxo.sh
export VXO_DIR=$HOME/vxo-d40
export VXO_SRC=$HOME/Build/Apps/buildroot/output/xo1-v02chat/images/rootfs.ext4
export VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
export VXO_SEED_INTRO=1
O12PY=$HOME/Build/Apps/xweetx/tools/o12-session/py
D36=$HOME/d36
GUEST="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"
TS=$(date -u +%Y%m%dT%H%M%SZ)
EV=$HOME/d40-results/$PHASE-$TS
mkdir -p "$EV"
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$EV/driver.log"; }
now() { date +%s.%N; }
since_t0() { awk -v a="$1" -v b="$(cat "$EV/host-t0.txt")" 'BEGIN{printf "%.1f", a-b}'; }

case "$PHASE" in seed-smoke|measured) ;; *) echo "FAIL: phase must be seed-smoke|measured"; exit 1;; esac
[ -f "$VXO_KERNEL" ] || { echo "FAIL: no test kernel"; exit 1; }
[ -f "$O12PY/session_env.py" ] || { echo "FAIL: no session_env.py"; exit 1; }
[ -f "$D36/d36-tree.py" ] && [ -f "$D36/d36-as-olpc.sh" ] || { echo "FAIL: no d36 tools"; exit 1; }

push_tools() {   # guest-side helpers (fresh /tmp every boot: -snapshot)
    $GUEST 'mkdir -m 755 -p /tmp/d40-tools /tmp/d35-ev' 2>/dev/null || return 1
    cat "$O12PY/session_env.py" | $GUEST 'cat > /tmp/d40-tools/session_env.py' || return 1
    cat "$D36/d36-tree.py"      | $GUEST 'cat > /tmp/d40-tools/d36-tree.py' || return 1
    cat "$D36/d36-as-olpc.sh"   | $GUEST 'cat > /tmp/d40-tools/d36-as-olpc.sh' || return 1
    $GUEST 'chmod 644 /tmp/d40-tools/*.py /tmp/d40-tools/*.sh 2>/dev/null; true' || true
    # D35-wizard's proven pattern: session_env.py writes the FINAL location
    # directly, as root, then chmod 644 in place (no cp detour).
    $GUEST 'python3 /tmp/d40-tools/session_env.py /tmp/d35-ev/session.env >/tmp/d40-tools/session-capture.txt 2>&1; chmod 644 /tmp/d35-ev/session.env 2>/dev/null; chmod 755 /tmp/d35-ev /tmp/d40-tools 2>/dev/null; { id olpc; ls -ld /tmp /tmp/d35-ev; ls -la /tmp/d35-ev/; head -1 /tmp/d40-tools/session-capture.txt; su olpc -c ". /tmp/d35-ev/session.env && echo ENV-OK" 2>&1 | tail -1; } > /tmp/d40-tools/push-diag.txt 2>&1; cat /tmp/d40-tools/push-diag.txt' || return 1
}

atspi_dump() {   # -> $EV/atspi-tree.txt ; echoes the needle grep
    $GUEST 'sh /tmp/d40-tools/d36-as-olpc.sh "python3 /tmp/d40-tools/d36-tree.py 10 2500"' > "$EV/atspi-tree.txt" 2>&1 || true
    # fallback: if the as-olpc route produced nothing usable, dump as root
    # with the session env sourced (root reads the bus address fine).
    if ! grep -q "^# nodes budget" "$EV/atspi-tree.txt" 2>/dev/null; then
        $GUEST 'set -a; . /tmp/d35-ev/session.env 2>/dev/null; set +a; python3 /tmp/d40-tools/d36-tree.py 10 2500' >> "$EV/atspi-tree.txt" 2>&1 || true
    fi
    grep -in "intro\|grade\|gender\|nick\|colour\|what.*name\|age picker\|picker" "$EV/atspi-tree.txt" | head -20 > "$EV/atspi-intro-needles.txt" || true
    echo "atspi-tree: $(wc -l < "$EV/atspi-tree.txt") lines; intro-needle hits: $(wc -l < "$EV/atspi-intro-needles.txt")"
}

readback() {     # seeded-state read-back as olpc (explicit keyfile backend)
    $GUEST 'su olpc -c "GSETTINGS_BACKEND=keyfile gsettings get org.sugarlabs.user nick; GSETTINGS_BACKEND=keyfile gsettings get org.sugarlabs.user color; GSETTINGS_BACKEND=keyfile gsettings get org.sugarlabs.user group-label; ls -la /home/olpc/.config/glib-2.0/settings/ /home/olpc/.sugar/default/"' > "$EV/seed-readback.txt" 2>&1 || true
    cat "$EV/seed-readback.txt"
}

# --- launch helpers ---------------------------------------------------------
wait_ssh() {     # <=300 s; records host anchors
    local i=0
    while [ $i -lt 300 ]; do
        if $GUEST 'true' 2>/dev/null; then
            now > "$EV/host-ssh-up.txt"
            $GUEST 'cat /proc/uptime' > "$EV/guest-anchor-uptime.txt" 2>/dev/null || true
            log "guest ssh up after ${i}s (t0+$(since_t0 "$(cat "$EV/host-ssh-up.txt")")s; anchor: $(cat "$EV/guest-anchor-uptime.txt"))"
            return 0
        fi
        sleep 1; i=$((i + 1))
    done
    log "FAIL: guest ssh never came up"; return 1
}

case "$PHASE" in
seed-smoke)
    log "=== D40 seed-smoke: fresh copy + VXO_SEED_INTRO=1 ==="
    $VXO stop 2>&1 | tee -a "$EV/driver.log" || true
    now > "$EV/host-t0.txt"
    log "launching (host t0=$(cat "$EV/host-t0.txt"))"
    $VXO start 2>&1 | tee -a "$EV/driver.log" || { log "FAIL: vxo.sh start"; exit 1; }
    grep -q "seeded:" "$EV/driver.log" || log "WARN: no 'seeded:' line in driver.log"
    wait_ssh || { $VXO stop >/dev/null 2>&1; exit 1; }
    log "settling 90 s (session start + AT-SPI registry)"
    sleep 90
    log "--- seed read-back (explicit keyfile backend, as olpc) ---"
    readback
    log "--- AT-SPI (session user) ---"
    push_tools > "$EV/push-diag.txt" 2>&1; PUSH_RC=$?
    cat "$EV/push-diag.txt"
    [ $PUSH_RC -eq 0 ] && atspi_dump || log "WARN: AT-SPI collection incomplete (push-diag.txt)"
    $VXO shot "$EV/home.png" >>"$EV/driver.log" 2>&1 || log "WARN: shot failed"
    cp "$VXO_DIR/run/console.log" "$EV/console.log" 2>/dev/null || true
    $VXO stop 2>&1 | tee -a "$EV/driver.log" || true
    log "seed-smoke done: $EV"
    ;;
measured)
    log "=== D40 measured: D35-instrumented boot on the seeded copy ==="
    [ -f "$VXO_DIR/rootfs.img" ] || { echo "FAIL: no seeded copy at $VXO_DIR (run seed-smoke first)"; exit 1; }
    $VXO stop 2>&1 | tee -a "$EV/driver.log" || true
    log "--- D35 instrumentation (D35_IMG override) ---"
    D35_IMG=$HOME/vxo-d40/rootfs.img sh "$HOME/d35-inject/d35-inject.sh" 2>&1 | tee -a "$EV/driver.log" || { log "FAIL: d35-inject"; exit 1; }
    now > "$EV/host-t0.txt"
    log "launching (host t0=$(cat "$EV/host-t0.txt"))"
    $VXO start 2>&1 | tee -a "$EV/driver.log" || { log "FAIL: vxo.sh start"; exit 1; }
    wait_ssh || { $VXO stop >/dev/null 2>&1; exit 1; }
    log "settling 180 s (home burst expected ~20 s after ssh on TCG)"
    sleep 180
    log "--- collection ---"
    cp "$VXO_DIR/run/console.log" "$EV/console.log" 2>/dev/null || true
    $GUEST 'cat /tmp/d35-times.log /run/d35-times.log 2>/dev/null' | grep "^D35T" > "$EV/guest-d35-times.log" 2>/dev/null || true
    $GUEST 'cat /tmp/d35-windows.log' > "$EV/guest-d35-windows.log" 2>/dev/null || true
    $GUEST 'cat /tmp/d35-windows.err 2>/dev/null' > "$EV/guest-d35-windows.err" 2>/dev/null || true
    $GUEST 'cat /home/olpc/.xweetx-session.log 2>/dev/null' > "$EV/guest-session.log" 2>/dev/null || true
    $GUEST 'cat /home/olpc/.sugar/default/logs/*/shell.log 2>/dev/null | tail -40' > "$EV/guest-shell.log" 2>/dev/null || true
    log "--- seed read-back ---"; readback
    log "--- AT-SPI (session user) ---"
    push_tools > "$EV/push-diag.txt" 2>&1; PUSH_RC=$?
    cat "$EV/push-diag.txt"
    [ $PUSH_RC -eq 0 ] && atspi_dump || log "WARN: AT-SPI collection incomplete (push-diag.txt)"
    $VXO shot "$EV/home.png" >>"$EV/driver.log" 2>&1 || log "WARN: shot failed"
    log "--- window-level timeline (guest clock) ---"
    grep -E "INIT-START|RC-BEGIN|RC-DONE|SESSION-EXEC|WATCH-BEGIN" "$EV/guest-d35-times.log" | tee "$EV/timeline-markers.txt" || true
    grep -m1 "main.pyc" "$EV/guest-d35-windows.log" | tee "$EV/first-jarabe-window.txt" || echo "no main.pyc window found"
    echo "WNEW count: $(grep -c '^WNEW' "$EV/guest-d35-windows.log" 2>/dev/null)"
    $VXO stop 2>&1 | tee -a "$EV/driver.log" || true
    log "measured done: $EV"
    ;;
esac
