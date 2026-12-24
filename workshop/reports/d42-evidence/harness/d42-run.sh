#!/bin/bash
# d42-run.sh PHASE — D42: where Sugar's ~7 s session-exec → first jarabe
# window goes (WP-19, profile-first). All VM numbers.
#
#   PHASE=inject : VM STOPPED; debugfs-write the D42 importtime wrapper
#                  (/usr/bin/d42-pywrap) + the PATH-arming session shim
#                  (/usr/bin/vxo-session) into ~/vxo-d40/rootfs.img (the
#                  D40-seeded, D35-instrumented copy). Backs up the pre-D42
#                  shim to ~/d42/vxo-session.pre-d42 once. Idempotent.
#   PHASE=run    : boot the seeded copy, wait for the first mapped window,
#                  settle on Home, sanity-check the importtime capture,
#                  collect all evidence, screenshot, stop.
#
# Harness only: throwaway copy, -snapshot boots; no image/recipe/source
# change. Lineage: D35 inject family + D40 intro seed + D41 run pattern.
# Ledger lessons applied: mkdir -m/chmod (guest umask 077), staged-size
# verification, bracket-trick pgrep, set -a sourcing on fallbacks.
# Evidence: ~/d42-results/<phase>-<ts>/ ; driver log ~/d42/d42-driver.log.
set -u
PHASE=${1:?usage: d42-run.sh inject|run}

VXO=$HOME/d42/vxo.sh                     # byte-identical copy of the repo tools/vxo.sh
export VXO_DIR=$HOME/vxo-d40
export VXO_SRC=$HOME/Build/Apps/buildroot/output/xo1-v02chat/images/rootfs.ext4
export VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
D42=$HOME/d42
DBFS=/sbin/debugfs
IMG=$HOME/vxo-d40/rootfs.img
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"
TS=$(date -u +%Y%m%dT%H%M%SZ)
EV=$HOME/d42-results/$PHASE-$TS
mkdir -p "$EV"
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$EV/driver.log" >> "$D42/d42-driver.log"; }
now() { date +%s.%N; }
since_t0() { awk -v a="$1" -v b="$(cat "$EV/host-t0.txt")" 'BEGIN{printf "%.1f", a-b}'; }

case "$PHASE" in
inject|run) ;; *) echo "FAIL: phase must be inject|run" >&2; exit 1;; esac
[ -f "$IMG" ] || { echo "FAIL: no $IMG" >&2; exit 1; }
[ -f "$VXO_KERNEL" ] || { echo "FAIL: no test kernel at $VXO_KERNEL" >&2; exit 1; }

if [ "$PHASE" = inject ]; then
    # VM must be stopped for a debugfs write (bracket trick: never match self)
    if pgrep -f "qemu-system-i38[6].*vxo-d40" >/dev/null 2>&1; then
        log "FAIL: a vxo-d40 qemu is running; stop it first"; exit 1
    fi
    # back up the current shim once (the D35 variant, pre-D42)
    if [ ! -f "$D42/vxo-session.pre-d42" ]; then
        $DBFS -R "cat /usr/bin/vxo-session" "$IMG" > "$D42/vxo-session.pre-d42" 2>/dev/null
        [ -s "$D42/vxo-session.pre-d42" ] || { log "FAIL: could not back up vxo-session"; exit 1; }
    fi
    dw() { # dw LOCAL REMOTE — overwrite-safe debugfs write (vxo.sh pattern)
        $DBFS -w -R "rm $2" "$IMG" >/dev/null 2>&1 || true
        $DBFS -w -R "write $1 $2" "$IMG" >/dev/null 2>&1 || { log "FAIL: write $2"; exit 1; }
    }
    dw "$D42/d42-pywrap"       /usr/bin/d42-pywrap
    $DBFS -w -R "sif /usr/bin/d42-pywrap mode 0100755"   "$IMG" >/dev/null
    dw "$D42/d42-vxo-session"  /usr/bin/vxo-session
    $DBFS -w -R "sif /usr/bin/vxo-session mode 0100755"  "$IMG" >/dev/null
    # verify (fail loud — D17 pattern)
    $DBFS -R "stat /usr/bin/d42-pywrap" "$IMG" 2>/dev/null | grep -q "Mode:.*0755" \
        || { log "FAIL: verify d42-pywrap mode"; exit 1; }
    $DBFS -R "stat /usr/bin/vxo-session" "$IMG" 2>/dev/null | grep -q "Mode:.*0755" \
        || { log "FAIL: verify vxo-session mode"; exit 1; }
    $DBFS -R "cat /usr/bin/vxo-session" "$IMG" 2>/dev/null | grep -q "D42-WRAP-ARMED" \
        || { log "FAIL: verify armed marker in vxo-session"; exit 1; }
    $DBFS -R "cat /usr/bin/d42-pywrap" "$IMG" 2>/dev/null | grep -q -- "-X importtime" \
        || { log "FAIL: verify importtime flag in wrapper"; exit 1; }
    log "inject OK: /usr/bin/d42-pywrap (0755) + PATH-armed /usr/bin/vxo-session (0755)"
    exit 0
fi

# --- run ---------------------------------------------------------------------
$DBFS -R "cat /usr/bin/vxo-session" "$IMG" 2>/dev/null | grep -q "D42-WRAP-ARMED" \
    || { log "FAIL: copy not D42-injected; run 'd42-run.sh inject' first"; exit 1; }

"$VXO" status 2>&1 | tee -a "$EV/driver.log" || true
"$VXO" stop   2>&1 | tee -a "$EV/driver.log" || true
sleep 2
now > "$EV/host-t0.txt"
log "launching (host t0=$(cat "$EV/host-t0.txt"))"
"$VXO" start 2>&1 | tee -a "$EV/driver.log"

# wait for guest ssh (<=300 s), record anchors
i=0; SSH_UP=0
while [ $i -lt 300 ]; do
    if $G 'true' 2>/dev/null; then
        SSH_UP=$i
        now > "$EV/host-ssh-up.txt"
        $G 'cat /proc/uptime' > "$EV/guest-anchor-uptime.txt" 2>/dev/null || true
        log "guest ssh up after ${i}s (t0+$(since_t0 "$(cat "$EV/host-ssh-up.txt")")s; anchor: $(cat "$EV/guest-anchor-uptime.txt" 2>/dev/null))"
        break
    fi
    i=$((i+1)); sleep 1
done
if [ "$SSH_UP" = 0 ]; then
    log "TIMEOUT waiting for guest ssh; keeping console for diagnosis"
    cp "$HOME/vxo-d40/run/console.log" "$EV/console.log" 2>/dev/null || true
    exit 1
fi

# wait for the FIRST MAPPED WINDOW (any; liveness signal — D35 pattern)
i=0; PAINTED=0
while [ $i -lt 450 ]; do
    if $G 'grep -q "^WNEW" /tmp/d35-windows.log 2>/dev/null' 2>/dev/null; then
        PAINTED=1
        log "first mapped window +$((i*2))s after ssh-up"
        break
    fi
    if [ $((i % 30)) = 29 ]; then
        $G 'kill -0 "$(cat /tmp/d35-watch.pid 2>/dev/null)" 2>/dev/null' 2>/dev/null \
            || log "WARN: watcher pid not alive at +$((i*2))s (see guest-d35-windows.err)"
    fi
    i=$((i+1)); sleep 2
done
[ "$PAINTED" = 1 ] || log "TIMEOUT: no mapped window within 900s — continuing to collect anyway"

# settle on Home (D40/D41: home burst ends ~17 s; DS rebuild +~10 s; room)
sleep 45
now > "$EV/host-settled.txt"
"$VXO" shot "$EV/home.png" 2>&1 | tee -a "$EV/driver.log" || log "WARN: shot failed"

# sanity checks: wrapper fired, importtime table present, session healthy
$G 'python3 -V 2>&1; readlink -f /usr/bin/python3 2>/dev/null' > "$EV/guest-python.txt" 2>&1
$G 'echo "pywrap-markers: $(grep -c "^D42-PYWRAP" /home/olpc/.xweetx-session.log 2>/dev/null)";
    echo "importtime-rows: $(grep -c "import time:" /home/olpc/.xweetx-session.log 2>/dev/null)";
    echo "session-failures: $(grep -c "FAILED\|falling back" /home/olpc/.xweetx-session.log 2>/dev/null)";
    grep -n "FAILED\|falling back" /home/olpc/.xweetx-session.log 2>/dev/null | head -3' \
    > "$EV/sanity.txt" 2>&1
log "sanity: $(tr '\n' '; ' < "$EV/sanity.txt")"

# collect guest evidence (-snapshot: collect BEFORE stop)
$G 'cat /tmp/d35-times.log /run/d35-times.log 2>/dev/null' > "$EV/guest-d35-times.log" 2>/dev/null || true
$G 'cat /tmp/d35-windows.log 2>/dev/null' > "$EV/guest-d35-windows.log" 2>&1 || true
$G 'cat /tmp/d35-windows.err 2>/dev/null' > "$EV/guest-d35-windows.err" 2>&1 || true
$G 'cat /home/olpc/.xweetx-session.log 2>/dev/null' > "$EV/guest-session.log" 2>&1 || true
$G 'cat /var/log/messages 2>/dev/null' > "$EV/guest-syslog" 2>&1 || true
$G 'ps w' > "$EV/guest-ps.txt" 2>&1 || true
$G 'cat /proc/uptime; echo; free; echo; uname -a' > "$EV/guest-state.txt" 2>&1 || true
cp "$HOME/vxo-d40/run/console.log" "$EV/console.log" 2>/dev/null || true

# D42b: sugar3.logger.start() dup2's its log file onto fd 1/2 at import time
# (sugar-toolkit-gtk3-0.122 src/sugar3/logger.py) — the TAIL of the importtime
# table lands in ~/.sugar/default/logs/, not the session log (run 1 proved it:
# the session log stops exactly at sugar3.logger). Collect both halves.
JP=$($G 'ps w | awk "/[j]arabe\\.main/ {print \$1; exit}"' 2>/dev/null | tr -d '\r ')
log "jarabe pid: ${JP:-none}"
if [ -n "${JP:-}" ]; then
    # NOTE (run-2 lesson): a `echo FD$n -> $(readlink ...)` probe here got
    # parsed by the remote shell as `-` + `>` REDIRECT-to-readlink-target —
    # its n=2 pass truncated shell.log, destroying the capture. The ls -l
    # listing below is sufficient proof of the fd targets; no echo probes.
    $G "ls -l /proc/$JP/fd/ 2>/dev/null" > "$EV/guest-fd-list.txt" 2>&1 || true
fi
$G 'ls -laR /home/olpc/.sugar/default/logs/ 2>/dev/null' > "$EV/guest-logs-listing.txt" 2>&1 || true
$G 'for f in $(find /home/olpc/.sugar/default/logs -type f 2>/dev/null); do echo "=== FILE: $f ==="; head -c 500000 "$f"; echo; done' \
    > "$EV/guest-sugar-logs.txt" 2>&1 || true
log "evidence collected in $EV ($(du -sh "$EV" 2>/dev/null | cut -f1))"

"$VXO" stop 2>&1 | tee -a "$EV/driver.log" || true
log "DONE — parse on the Pi; report to workshop/reports/"