#!/bin/bash
# d62-partA-mem.sh VARIANT — D62 Part A idle-memory RE-measurement (D44 method).
# One dedicated settled boot per variant; robust per-process PSS loop (the
# d62-partA.sh boot-3 Σ PSS capture came back empty — the one-shot
# awk over /proc/*/smaps_rollup died before END, likely on a transiently
# unreadable file; the per-process loop skips what it cannot read and
# counts what it could). Everything else matches d62-partA.sh boot 3.
set -u
VARIANT=${1:?usage: d62-partA-mem.sh var-618|var-73d61}
case "$VARIANT" in
    var-618)   KSHA=3c7a5e807fa0ba622106dd83d9c9b7ac45dd3b3cd34980973c599b5273986c2b ;;
    var-73d61) KSHA=8db848fc6846e0891b15ab6d06daaea3ff2154dc2cb810a4dba8c02a3eb9802a ;;
    *) echo "FAIL: unknown variant" >&2; exit 1 ;;
esac
ROOTSHA=9f0dee0da23ab7132340f75017855d151d29ca13a0fb08f272faa7c9857268c7

VXO=$HOME/d62/tools/vxo.sh
export VXO_DIR=$HOME/d62/vxo
export VXO_SRC=$HOME/Build/Apps/buildroot/output/sdimage-v02chat-199f048b/input/xo1-rootfs.ext4
export VXO_KERNEL=$HOME/d62/kernels/$VARIANT.xo1
export VXO_LOGLEVEL=6
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"
WINLOG=/tmp/d35-windows.log

KACT=$(sha256sum "$VXO_KERNEL" | cut -d' ' -f1)
[ "$KACT" = "$KSHA" ] || { echo "FAIL: kernel sha mismatch" >&2; exit 1; }
[ "$(sed -n 2p "$VXO_DIR/source.txt")" = "$ROOTSHA" ] || { echo "FAIL: copy source sha" >&2; exit 1; }
pgrep -f 'qemu-system-i38[6]' >/dev/null && { echo "FAIL: a qemu is running" >&2; exit 1; }

TS=$(date -u +%Y%m%dT%H%M%SZ)
B=$HOME/d62/partA/$VARIANT/mem-$TS
mkdir -p "$B"
blog() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$B/driver.log"; }

$VXO stop >> "$B/driver.log" 2>&1 || true
sleep 2
date +%s.%N > "$B/host-t0.txt"
$VXO start >> "$B/driver.log" 2>&1 || { blog "FAIL: vxo start"; exit 1; }

i=0; SSHUP=""
while [ $i -lt 300 ]; do
    if $G 'true' 2>/dev/null; then SSHUP=$i; blog "ssh up after ${i}s"; break; fi
    i=$((i + 1)); sleep 1
done
[ -n "$SSHUP" ] || { blog "TIMEOUT ssh"; cp "$VXO_DIR/run/console.log" "$B/console.log" 2>/dev/null; exit 1; }

i=0; FW=""
while [ $i -lt 300 ]; do
    FW=$($G "grep WNEW $WINLOG 2>/dev/null | grep -i 'main\.pyc' | head -1" 2>/dev/null)
    [ -n "$FW" ] && break
    i=$((i + 1)); sleep 2
done
[ -n "$FW" ] && blog "first jarabe window: $FW" || blog "WARN: no main.pyc window (continuing)"

# Home = quiescence, full-precision epoch (v2 logic)
HOME_EPOCH=""; j=0
if [ -n "$FW" ]; then
    while [ $j -lt 61 ]; do
        LAST=$($G "awk '/^WNEW/{e=\$3} END{if (e != \"\") printf \"%.3f\\n\", e}' $WINLOG 2>/dev/null" 2>/dev/null)
        GNOW=$($G 'date +%s.%N' 2>/dev/null | tr -dc '0-9.\n' | head -1)
        if [ -n "${LAST:-}" ] && [ -n "$GNOW" ] && awk -v n="$GNOW" -v l="$LAST" 'BEGIN{exit !(n - l >= 20)}'; then
            HOME_EPOCH=$LAST; blog "Home quiescence ok (home_epoch=$HOME_EPOCH)"; break
        fi
        j=$((j + 1)); sleep 5
    done
fi
[ -n "$HOME_EPOCH" ] || blog "WARN: quiescence not confirmed (continuing to measure anyway)"

blog "settling (load1 < 0.5, max 180 s)"
k=0; L1=""
while [ $k -lt 36 ]; do
    L1=$($G 'cut -d" " -f1 /proc/loadavg' 2>/dev/null | tr -dc '0-9.')
    [ -n "$L1" ] && awk -v l="$L1" 'BEGIN{exit !(l < 0.5)}' && break
    k=$((k + 1)); sleep 5
done
blog "measuring (load1=$L1 after $((k * 5))s settle)"

$G 'echo "--- free"; free; echo "--- swaps"; cat /proc/swaps; echo "--- loadavg"; cat /proc/loadavg; echo "--- uptime"; cat /proc/uptime' > "$B/mem-system.txt" 2>&1 || true
$G 'cat /proc/meminfo' > "$B/guest-meminfo.txt" 2>&1 || true
# robust Σ PSS + process count (per-process loop; skips unreadable)
$G 'tot=*** n=0; for p in /proc/[0-9]*; do s=$(awk '"'"'/^Pss:/{print $2; exit}'"'"' $p/smaps_rollup 2>/dev/null); if [ -n "$s" ]; then tot=$((tot + s)); n=$((n + 1)); fi; done; echo "$tot $n"' > "$B/pss-sum.txt" 2>&1 || true
$G 'P=$(cat /tmp/d35-watch.pid 2>/dev/null); [ -n "$P" ] && awk '"'"'/^Pss:/{print $2; exit}'"'"' /proc/$P/smaps_rollup 2>/dev/null || echo NA' > "$B/pss-watch.txt" 2>&1 || true
$G 'tot=*** for p in /proc/[0-9]*; do s=$(awk '"'"'/^VmSwap:/{print $2; exit}'"'"' $p/status 2>/dev/null); [ -n "$s" ] && tot=$((tot + s)); done; echo $tot' > "$B/vmswap-sum.txt" 2>&1 || true
$G 'cat /sys/block/zram0/mm_stat 2>/dev/null || echo no-zram' > "$B/zram-mm-stat.txt" 2>&1 || true
$G 'for p in /proc/[0-9]*; do c=$(cat $p/comm 2>/dev/null); s=$(awk '"'"'/^Pss:/{print $2; exit}'"'"' $p/smaps_rollup 2>/dev/null); [ -n "$s" ] && echo "$s $c ${p#/proc/}"; done 2>/dev/null | sort -rn | head -12' > "$B/pss-top12.txt" 2>&1 || true
$G 'dmesg' > "$B/guest-dmesg.txt" 2>&1 || true
$G 'cat /proc/uptime; echo; uname -a' > "$B/guest-state.txt" 2>&1 || true
$VXO shot "$B/home-at-measurement.png" >> "$B/driver.log" 2>&1 || true
cp "$VXO_DIR/run/console.log" "$B/console.log" 2>/dev/null || true
$VXO stop >> "$B/driver.log" 2>&1 || true
blog "DONE mem run ($VARIANT) — evidence in $B"