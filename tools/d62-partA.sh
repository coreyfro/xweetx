#!/bin/bash
# d62-partA.sh VARIANT — D62 Part A (architect ruling A-133 item 1.A):
# ONE variant kernel, 3 instrumented boots-to-Home + idle memory at Home.
#
# usage: d62-partA.sh var-618|var-73d61      (runs on smarty)
#
# Method (all VM numbers, "variant-basis" label goes in the report):
#   * rootfs: the N31 copy at ~/d62/vxo (source = the 199f048b image's own
#     input/xo1-rootfs.ext4, sha-guarded; intro seeded D40 -> NO wizard walk;
#     d35-inject applied: INIT-START marker, marked rcS, window watcher).
#   * kernel: ~/d62/kernels/<variant>.xo1 (sha-guarded against the gated
#     build in workshop/reports/d62-kernel-comparison-2026-12-19.md §5).
#   * route: virtio (the variants carry VIRTIO_BLK/NET built-in), loglevel 6
#     (kernel phase on serial; D35 precedent; disclosed in the report).
#   * phases from the GUEST clock: INIT-START / RC-BEGIN / RC-DONE /
#     SESSION-EXEC markers (/run/d35-times.log) + WNEW window events
#     (/tmp/d35-windows.log, uptime+epoch per line).
#   * first jarabe window = first WNEW line matching main.pyc.
#   * Home (window-level) = quiescence: no new WNEW for 20 s after the
#     first window; home epoch = the last WNEW (the D35 burst ends static).
#   * idle memory (D44 method) on boot 3 after settling: free/meminfo,
#     /proc/swaps, Σ PSS (smaps_rollup) all processes + watch-process PSS
#     reported separately, Σ VmSwap, zram mm_stat, top residents, loadavg.
# Evidence: ~/d62/partA/<variant>/boot-N-<UTC ts>/. VM stopped at the end.
set -u
[ ! -x "$HOME/qemu-fixed/bin/qemu-system-i386" ] || PATH="$HOME/qemu-fixed/bin:$PATH"   # N74: the system QEMU damages guest memory
VARIANT=${1:?usage: d62-partA.sh var-618|var-73d61}
case "$VARIANT" in
    var-618)   KSHA=3c7a5e807fa0ba622106dd83d9c9b7ac45dd3b3cd34980973c599b5273986c2b ;;
    var-73d61) KSHA=8db848fc6846e0891b15ab6d06daaea3ff2154dc2cb810a4dba8c02a3eb9802a ;;
    *) echo "FAIL: unknown variant '$VARIANT'" >&2; exit 1 ;;
esac
ROOTSHA=9f0dee0da23ab7132340f75017855d151d29ca13a0fb08f272faa7c9857268c7

VXO=$HOME/d62/tools/vxo.sh
export VXO_DIR=$HOME/d62/vxo
export VXO_SRC=$HOME/Build/Apps/buildroot/output/sdimage-v02chat-199f048b/input/xo1-rootfs.ext4
export VXO_KERNEL=$HOME/d62/kernels/$VARIANT.xo1
export VXO_LOGLEVEL=6
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"
WINLOG=/tmp/d35-windows.log
TIMES='/run/d35-times.log /tmp/d35-times.log'

# --- guards (fail fast, before any VM starts) --------------------------------
[ -x "$VXO" ] || { echo "FAIL: no $VXO" >&2; exit 1; }
[ -f "$VXO_KERNEL" ] || { echo "FAIL: no kernel $VXO_KERNEL" >&2; exit 1; }
KACT=$(sha256sum "$VXO_KERNEL" | cut -d' ' -f1)
[ "$KACT" = "$KSHA" ] || { echo "FAIL: kernel sha $KACT != gated $KSHA" >&2; exit 1; }
[ -f "$VXO_DIR/source.txt" ] || { echo "FAIL: no source.txt (copy missing?)" >&2; exit 1; }
SRCSHA=$(sed -n 2p "$VXO_DIR/source.txt")
[ "$SRCSHA" = "$ROOTSHA" ] || { echo "FAIL: copy source sha $SRCSHA != N31 rootfs $ROOTSHA" >&2; exit 1; }
pgrep -f 'qemu-system-i38[6]' >/dev/null && { echo "FAIL: a qemu-system-i386 is running; stop it first" >&2; exit 1; }
/sbin/debugfs -R "cat /etc/inittab" "$VXO_DIR/rootfs.img" 2>/dev/null | head -2 | grep -q "INIT-START" \
    || { echo "FAIL: copy lacks the d35 INIT-START marker (run d35-inject.sh first)" >&2; exit 1; }
[ -S /tmp/.X11-unix/X17 ] && { echo "FAIL: display :17 busy" >&2; exit 1; }

EV=$HOME/d62/partA/$VARIANT
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$EV/driver-all.log"; }
now() { date +%s.%N; }

for N in 1 2 3; do
    TS=$(date -u +%Y%m%dT%H%M%SZ)
    B=$EV/boot-$N-$TS
    mkdir -p "$B"
    blog() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$B/driver.log" >> "$EV/driver-all.log"; }

    blog "=== boot $N ($VARIANT) ==="
    $VXO stop >> "$B/driver.log" 2>&1 || true
    sleep 2
    now > "$B/host-t0.txt"
    blog "launching (host t0=$(cat "$B/host-t0.txt"))"
    $VXO start >> "$B/driver.log" 2>&1 || { blog "FAIL: vxo start"; exit 1; }

    # --- wait for guest ssh ---------------------------------------------------
    i=0; SSHUP=""
    while [ $i -lt 300 ]; do
        if $G 'true' 2>/dev/null; then
            SSHUP=$i; now > "$B/host-ssh-up.txt"
            $G 'cat /proc/uptime' > "$B/guest-anchor-uptime.txt" 2>/dev/null || true
            blog "guest ssh up after ${i}s"
            break
        fi
        i=$((i + 1)); sleep 1
    done
    [ -n "$SSHUP" ] || { blog "TIMEOUT: guest ssh never up; console kept for diagnosis"; cp "$VXO_DIR/run/console.log" "$B/console.log" 2>/dev/null; exit 1; }

    # --- wait for the FIRST jarabe window (main.pyc) --------------------------
    i=0; FW_EPOCH=""; FW_LINE=""
    while [ $i -lt 600 ]; do
        FW_LINE=$($G "grep WNEW $WINLOG 2>/dev/null | grep -i 'main\.pyc' | head -1" 2>/dev/null)
        if [ -n "$FW_LINE" ]; then
            FW_EPOCH=$(echo "$FW_LINE" | awk '{print $3}')
            now > "$B/host-firstwin.txt"
            echo "$FW_LINE" > "$B/first-jarabe-window.txt"
            blog "first jarabe window: $FW_LINE (host t0+$(awk -v a="$(now)" -v b="$(cat "$B/host-t0.txt")" 'BEGIN{printf "%.1f", a-b}')s)"
            break
        fi
        i=$((i + 1)); sleep 2
    done
    [ -n "$FW_EPOCH" ] || blog "TIMEOUT: no main.pyc window within 1200s — continuing to collect anyway"

    # --- Home = quiescence (no new WNEW for 20 s), cap 300 s after first win --
    # (v2 fix: awk's default OFMT printed the epoch as 1.79771e+09, losing
    #  precision -> the n-l >= 20 test fired instantly and home_epoch was
    #  garbage. printf %.3f keeps full precision. Boot-1-of-this-run hit the
    #  old bug; its home epoch is recomputed from the raw window log.)
    HOME_EPOCH=""; QUIET=timeout; j=0
    if [ -n "$FW_EPOCH" ]; then
        LIMIT=$(awk -v f="$FW_EPOCH" 'BEGIN{printf "%.0f", f + 300}')
        while [ $j -lt 61 ]; do
            LAST=$($G "awk '/^WNEW/{e=\$3} END{if (e != \"\") printf \"%.3f\\n\", e}' $WINLOG 2>/dev/null" 2>/dev/null)
            GNOW=$($G 'date +%s.%N' 2>/dev/null | tr -dc '0-9.\n' | head -1)
            if [ -n "${LAST:-}" ] && [ -n "$GNOW" ]; then
                if awk -v n="$GNOW" -v l="$LAST" 'BEGIN{exit !(n - l >= 20)}'; then
                    HOME_EPOCH=$LAST; QUIET=ok
                    break
                fi
            fi
            if [ -n "$LIMIT" ] && awk -v n="${GNOW:-0}" -v l="$LIMIT" 'BEGIN{exit !(n >= l)}'; then break; fi
            j=$((j + 1)); sleep 5
        done
    fi
    now > "$B/host-home-quiet.txt"
    echo "quiet=$QUIET home_epoch=${HOME_EPOCH:-none} firstwin_epoch=${FW_EPOCH:-none}" > "$B/home-verdict.txt"
    blog "Home quiescence: $QUIET (home_epoch=${HOME_EPOCH:-none})"

    # --- settle + screenshot ---------------------------------------------------
    sleep 60
    $VXO shot "$B/home.png" >> "$B/driver.log" 2>&1 || blog "WARN: shot failed"

    # --- collect guest evidence --------------------------------------------------
    $G "cat $TIMES 2>/dev/null" > "$B/guest-d35-times.log" 2>/dev/null || true
    $G "cat $WINLOG 2>/dev/null" > "$B/guest-d35-windows.log" 2>/dev/null || true
    $G 'cat /tmp/d35-windows.err 2>/dev/null' > "$B/guest-d35-windows.err" 2>/dev/null || true
    $G 'dmesg' > "$B/guest-dmesg.txt" 2>/dev/null || true
    $G 'ps w' > "$B/guest-ps.txt" 2>/dev/null || true
    $G 'cat /proc/uptime; echo; free; echo; uname -a' > "$B/guest-state.txt" 2>/dev/null || true
    $G 'cat /proc/meminfo' > "$B/guest-meminfo.txt" 2>/dev/null || true
    $G 'cat /home/olpc/.xweetx-session.log 2>/dev/null' > "$B/guest-session.log" 2>/dev/null || true
    $G "grep -c '^WNEW' $WINLOG 2>/dev/null" > "$B/wnnew-count.txt" 2>/dev/null || true
    cp "$VXO_DIR/run/console.log" "$B/console.log" 2>/dev/null || true

    # --- boot 3: idle memory at Home (D44 method) --------------------------------
    if [ "$N" = 3 ]; then
        blog "settling for the idle-memory measurement (wait load1 < 0.5, max 180 s)"
        k=0
        while [ $k -lt 36 ]; do
            L1=$($G 'cut -d" " -f1 /proc/loadavg' 2>/dev/null | tr -dc '0-9.')
            [ -n "$L1" ] && awk -v l="$L1" 'BEGIN{exit !(l < 0.5)}' && break
            k=$((k + 1)); sleep 5
        done
        blog "measuring (loadavg1=$L1 after $((k * 5))s of settle)"
        $G 'echo "--- free"; free; echo "--- meminfo"; cat /proc/meminfo; echo "--- swaps"; cat /proc/swaps; echo "--- loadavg"; cat /proc/loadavg; echo "--- uptime"; cat /proc/uptime' > "$B/mem-system.txt" 2>&1 || true
        $G 'awk '"'"'/^Pss:/{s+=$2} END{printf "%d\n", s}'"'"' /proc/[0-9]*/smaps_rollup 2>/dev/null' > "$B/pss-sum-all-kB.txt" 2>&1 || true
        $G 'P=$(cat /tmp/d35-watch.pid 2>/dev/null); [ -n "$P" ] && awk '"'"'/^Pss:/{s+=$2} END{printf "%d\n", s}'"'"' /proc/$P/smaps_rollup 2>/dev/null || echo NA' > "$B/pss-watch-kB.txt" 2>&1 || true
        $G 'awk '"'"'/^VmSwap:/{s+=$2} END{printf "%d\n", s}'"'"' /proc/[0-9]*/status 2>/dev/null' > "$B/vmswap-sum-kB.txt" 2>&1 || true
        $G 'cat /sys/block/zram0/mm_stat 2>/dev/null || echo no-zram' > "$B/zram-mm-stat.txt" 2>&1 || true
        $G 'for p in /proc/[0-9]*; do c=$(cat $p/comm 2>/dev/null); s=$(awk '"'"'/^Pss:/{print $2}'"'"' $p/smaps_rollup 2>/dev/null); [ -n "$s" ] && echo "$s $c ${p#/proc/}"; done 2>/dev/null | sort -rn | head -12' > "$B/pss-top12.txt" 2>&1 || true
        $VXO shot "$B/home-at-measurement.png" >> "$B/driver.log" 2>&1 || true
        blog "idle memory collected (see mem-system.txt, pss-*.txt, vmswap-sum-kB.txt)"
    fi

    $VXO stop >> "$B/driver.log" 2>&1 || true
    blog "DONE boot $N — evidence in $B"
done
blog "=== ALL 3 BOOTS DONE ($VARIANT) ==="