#!/bin/bash
# n71-licence-cut.sh -- a copy of the release image with a new LICENSES.txt, nothing else (A-336).
# usage: n71-licence-cut.sh IMAGE LICENSES.txt OUT.img [MTOOLS_BIN_DIR]
# The card's licence list came from v0.1's build and doesn't name the new fonts. This writes
# the new list into the FAT boot partition of a COPY (no mount, no sudo) and proves that the
# system and home partitions are the same bytes and that no other boot file changed.
set -euo pipefail
IMG=${1:?usage: n71-licence-cut.sh IMAGE LICENSES.txt OUT.img [MTOOLS_BIN_DIR]}
LIC=${2:?}; OUT=${3:?}; [ -n "${4:-}" ] && PATH=$4:$PATH
export MTOOLS_SKIP_CHECK=1
command -v mcopy >/dev/null || { echo "no mcopy: give the build's host/bin as the 4th argument" >&2; exit 1; }
[ -s "$LIC" ] || { echo "no $LIC" >&2; exit 1; }
[ -e "$OUT" ] && { echo "$OUT exists: choose a new name" >&2; exit 1; }
grep -q xweetx-fonts "$LIC" && grep -q "3. FONTS" "$LIC" || { echo "$LIC doesn't name the fonts: old legal-info or old script" >&2; exit 1; }
# partition 1 and 2 from the MBR (little-endian start sectors)
start() { od -An -tu4 -j $((446 + 16 * ($1 - 1) + 8)) -N4 "$IMG" | tr -d ' '; }
P1=$(($(start 1) * 512)); P2=$(($(start 2) * 512))
[ "$P1" -gt 0 ] && [ "$P2" -gt "$P1" ] || { echo "can't read the partition table" >&2; exit 1; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
cp --sparse=always "$IMG" "$OUT"
mcopy -D o -o -i "$OUT@@$P1" "$LIC" ::/boot/LICENSES.txt
sync "$OUT"
cmp -n "$P1" "$IMG" "$OUT" && echo "OK: partition table and gap identical"
cmp -i "$P2" "$IMG" "$OUT" && echo "OK: system and home partitions identical"
for x in old new; do
    [ $x = old ] && F=$IMG || F=$OUT
    mkdir "$T/$x"; mcopy -s -Q -n -i "$F@@$P1" ::/boot "$T/$x/"
done
D=$(diff -rq "$T/old" "$T/new" || true)
[ "$(printf '%s\n' "$D" | grep -c .)" = 1 ] && printf '%s' "$D" | grep -q "LICENSES.txt" ||
    { echo "FAIL: more than LICENSES.txt differs:"; printf '%s\n' "$D"; exit 1; }
cmp "$LIC" "$T/new/boot/LICENSES.txt"
echo "OK: of $(find "$T/new" -type f | wc -l) boot files only LICENSES.txt differs"
sha256sum "$OUT"
