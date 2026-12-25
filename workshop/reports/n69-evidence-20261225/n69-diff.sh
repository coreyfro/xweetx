#!/bin/bash
# rootfs-diff-n69.sh -- N69 (v0.1.1) gate diff vs the released v0.1 (c3031f8f).
# Method: N38's proven one -- debugfs rdump both shipping-style rootfs ext4s, diff -rq, triage.
# Reference: output/sdimage-v02chat-c3031f8f/input/xo1-rootfs.ext4 (v0.1, released image)
# New:       output/sdimage-v02chat/input/xo1-rootfs.ext4          (v0.1.1, this build)
set -u
BR=$HOME/Build/Apps/buildroot
N=$HOME/n69
DBG=$BR/output/xo1-v02chat/host/sbin/debugfs
REF=$BR/output/sdimage-v02chat-c3031f8f/input/xo1-rootfs.ext4
NEW=$BR/output/sdimage-v02chat/input/xo1-rootfs.ext4
LOG=$BR/build-logs/n69-v011-20261225.log
[ -x "$DBG" ] || { echo "no debugfs"; exit 1; }
[ -f "$REF" ] || { echo "no reference ext4"; exit 1; }
[ -f "$NEW" ] || { echo "no new ext4"; exit 1; }
mkdir -p "$N/rootfs-ref-v01" "$N/rootfs-n69"
echo "=== start $(date -u '+%F %T UTC')"
"$DBG" -R "rdump / $N/rootfs-ref-v01" "$REF" > "$N/rdump-ref.log" 2>&1; echo "rdump ref rc=$?"
"$DBG" -R "rdump / $N/rootfs-n69" "$NEW" > "$N/rdump-new.log" 2>&1; echo "rdump new rc=$?"
cd "$N"
diff -rq rootfs-ref-v01 rootfs-n69 > rootfs-diff-n69.txt 2>&1
echo "Files-differ lines: $(grep -c '^Files' rootfs-diff-n69.txt)"
grep "^Files" rootfs-diff-n69.txt | sed "s|^Files rootfs-ref-v01/||; s| and rootfs-n69/.* differ||" | sort > differ-paths-n69.txt
wc -l differ-paths-n69.txt
echo "Only-in lines: $(grep -c '^Only in' rootfs-diff-n69.txt)"
grep "^Only in" rootfs-diff-n69.txt | sort > only-in-n69.txt
echo "--- Only-in, grouped by top dir:"
sed 's|^Only in \(rootfs-[a-z0-9-]*\)/\([^/:]*\).*|\2|' only-in-n69.txt | sort | uniq -c | sort -rn | head -20
echo "--- differ paths, grouped by extension:"
sed 's|.*\.||; s|.*/||' differ-paths-n69.txt | sort | uniq -c | sort -rn | head -15
echo "--- differ paths NOT .pyc/.mo (candidates for real change):"
grep -av '\.pyc$' differ-paths-n69.txt | grep -av '\.mo$' | head -60
echo "=== fix-catalogs mentions in the build log:"
grep -a "fix-catalogs\|fix_catalogs\|catalog" "$LOG" | grep -av "install -c\|mkdir\|\.py " | head -20
echo "=== rootfs used size (debugfs stats, both ext4):"
echo "--- v0.1:"; "$DBG" -R "stats" "$REF" 2>/dev/null | grep -E "Block count|Free blocks|Rsv blocks"
echo "--- v0.1.1:"; "$DBG" -R "stats" "$NEW" 2>/dev/null | grep -E "Block count|Free blocks|Rsv blocks"
echo "=== busybox binary identical?"; cmp "$N/rootfs-ref-v01/bin/busybox" "$N/rootfs-n69/bin/busybox" && echo "busybox: IDENTICAL" || echo "busybox: DIFFERS"
echo "=== boot partition content (both images' input/boot):"
ls "$BR/output/sdimage-v02chat-c3031f8f/input/boot/" "$BR/output/sdimage-v02chat/input/boot/" 2>/dev/null
echo "=== done $(date -u '+%F %T UTC')"