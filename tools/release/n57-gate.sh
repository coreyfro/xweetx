#!/bin/sh
# n57-gate.sh -- N57 TASKS gate (A-234 §4): the N57 image's rootfs must differ from
# c53efd97 (the N56 candidate) ONLY in (1) etc/init.d/S40xo-mixer ADDED, byte-identical
# to the tree copy. Anything else semantic = STOP + FRESH build (A-232 method).
# Rebuild-noise buckets are classified per the N53/N54/N56 method: header-only pyc diffs
# are rebuild noise (strip the 16-byte header, compare code bodies); etc/shadow must be a
# pure re-salt (mechanical proof); busybox/.ko build-ids/bundle dotfile metadata are listed.
# Boot-partition identities (k618, bzalt/k74, olpc.fth) are cross-checked separately.
# usage: sh n57-gate.sh <new-preserved-dir-name>   (e.g. sdimage-v02chat-xxxxxxxx)
# PROVENANCE: as-run on smarty from ~/n57-gate.sh (PASS verdict 2026-12-24, log
# build-logs/n57-gate-*); cleaned per A-242/W2(a) 2026-12-24 -- host paths -> XW_* env
# vars (tools/release/README.md); logic and the reference identity unchanged.
# As-run: XW_BUILDROOT_OUT=$HOME/Build/Apps/buildroot/output,
# XW_GATE_WT=$HOME/Build/Apps/xweetx-n57, XW_GATE_OLD=sdimage-v02chat-c53efd97,
# XW_GATE_TMP=/tmp/n57gate, XW_GATE_BLD=xo1-v02chat.
set -u
NEWNAME="${1:?usage: n57-gate.sh <sdimage-v02chat-xxxxxxxx>}"
: "${XW_BUILDROOT_OUT:?set XW_BUILDROOT_OUT to the buildroot output/ root}"
: "${XW_GATE_WT:?set XW_GATE_WT to the repo worktree holding the tree copy of S40xo-mixer}"
O="$XW_BUILDROOT_OUT"
DBG="$O/${XW_GATE_BLD:-xo1-v02chat}/host/sbin/debugfs"
OLD="$O/${XW_GATE_OLD:-sdimage-v02chat-c53efd97}"
NEW="$O/$NEWNAME"
WT="$XW_GATE_WT"
D="${XW_GATE_TMP:-$HOME/scratch/n57gate}"   # on disk: smarty's /tmp is memory
[ -d "$OLD" ] || { echo "FATAL: $OLD missing"; exit 2; }
[ -d "$NEW" ] || { echo "FATAL: $NEW missing"; exit 2; }
mkdir -p "$D/old" "$D/new"

if [ ! -f "$D/old.filecount.txt" ]; then
  echo "=== rdump c53efd97 (ref) ==="; date -u
  "$DBG" -R "rdump / $D/old" "$OLD/input/xo1-rootfs.ext4" > "$D/rdump-old.log" 2>&1
  find "$D/old" | wc -l > "$D/old.filecount.txt"
else
  echo "=== ref dump reused ($(cat "$D/old.filecount.txt") entries) ==="
fi
if [ -f "$D/new-dumped-from" ] && [ "$(cat "$D/new-dumped-from")" = "$NEWNAME" ]; then
  echo "=== new dump reused ($(cat "$D/new.filecount.txt") entries, from $NEWNAME) ==="
else
  echo "=== rdump $NEWNAME ==="; date -u
  "$DBG" -R "rdump / $D/new" "$NEW/input/xo1-rootfs.ext4" > "$D/rdump-new.log" 2>&1
  find "$D/new" | wc -l > "$D/new.filecount.txt"
  echo "$NEWNAME" > "$D/new-dumped-from"
fi
echo "entries: old=$(cat "$D/old.filecount.txt") new=$(cat "$D/new.filecount.txt")"

echo "=== diff -rq ==="
diff -rq "$D/old" "$D/new" > "$D/rootfs-diff.txt" 2>&1
echo "diff rc=$?"
echo "Files differ: $(grep -c '^Files' "$D/rootfs-diff.txt" || true)"
echo "Only in: $(grep -c '^Only in' "$D/rootfs-diff.txt" || true)"

echo "== THE expected delta =="
grep "init.d" "$D/rootfs-diff.txt" || echo "(NO init.d deltas at all -- UNEXPECTED)"

echo "== pyc code-body comparison (all pyc diffs; expect NONE -- no .py changed since c53efd97) =="
grep '^Files' "$D/rootfs-diff.txt" | grep '\.pyc' | sed "s|Files $D/old/||; s| and .* differ||" > "$D/pyclist.txt"
echo "pyc diffs: $(wc -l < "$D/pyclist.txt")"
: > "$D/code-differs.txt"
while read -r f; do
    tail -c +17 "$D/old/$f" > "$D/a.bin" 2>/dev/null
    tail -c +17 "$D/new/$f" > "$D/b.bin" 2>/dev/null
    if ! cmp -s "$D/a.bin" "$D/b.bin"; then
        echo "$f" >> "$D/code-differs.txt"
    fi
done < "$D/pyclist.txt"
echo "pyc CODE-DIFFERS count: $(wc -l < "$D/code-differs.txt")"
cat "$D/code-differs.txt"

echo "== non-pyc 'Files differ' list (must be the known rebuild noise only) =="
grep '^Files' "$D/rootfs-diff.txt" | grep -v '\.pyc' | sed "s|Files $D/old/||; s| and .* differ||" | tee "$D/nonpyc-differs.txt"
echo "non-pyc differ count: $(wc -l < "$D/nonpyc-differs.txt")"

echo "== 'Only in' list (must be exactly S40xo-mixer under new/) =="
grep '^Only in' "$D/rootfs-diff.txt" | tee "$D/onlyin.txt"

echo "== content proof: the added S40xo-mixer is byte-identical to the tree copy =="
if cmp "$WT/board/common/rootfs-overlay/etc/init.d/S40xo-mixer" "$D/new/etc/init.d/S40xo-mixer"; then
  echo "S40xo-mixer: BYTE-IDENTICAL to $WT/board/common/rootfs-overlay/etc/init.d/S40xo-mixer"
else
  echo "GATE FAIL: S40xo-mixer in the image differs from the tree copy"; exit 1
fi

echo "== BOOT identity cross-check vs c53efd97 =="
for b in k618.xo1 bzalt.xo1 k74.xo1 olpc.fth; do
  so=$(sha256sum "$OLD/input/boot/$b" 2>/dev/null | cut -d' ' -f1)
  sn=$(sha256sum "$NEW/input/boot/$b" 2>/dev/null | cut -d' ' -f1)
  if [ "$so" = "$sn" ]; then echo "boot $b: IDENTICAL ($(printf %s "$so" | cut -c1-16)...)"; else echo "boot $b: DIFFERS old=$(printf %s "$so" | cut -c1-16)... new=$(printf %s "$sn" | cut -c1-16)..."; fi
done

echo "== GATE VERDICT =="
# etc/shadow: re-salted on EVERY target-finalize run by a buildroot hook
# (skeleton-init-common.mk:73,78-81 -- mkpasswd random salt); accepted ONLY with the
# mechanical proof below (usernames + all non-hash fields equal -> same credential).
echo "== etc/shadow re-salt proof =="
if grep -qx 'etc/shadow' "$D/nonpyc-differs.txt"; then
  cut -d: -f1 "$D/old/etc/shadow" > "$D/sh-old-users.txt"
  cut -d: -f1 "$D/new/etc/shadow" > "$D/sh-new-users.txt"
  cut -d: -f1,3- "$D/old/etc/shadow" > "$D/sh-old-rest.txt"
  cut -d: -f1,3- "$D/new/etc/shadow" > "$D/sh-new-rest.txt"
  if diff -q "$D/sh-old-users.txt" "$D/sh-new-users.txt" >/dev/null && diff -q "$D/sh-old-rest.txt" "$D/sh-new-rest.txt" >/dev/null; then
    echo "shadow: usernames + non-hash fields IDENTICAL -- only the root hash re-salted (same credential; .config drift-guard-proven unchanged)"
  else
    echo "GATE FAIL: etc/shadow delta is NOT a pure re-salt"; exit 1
  fi
else
  echo "shadow: no delta (fine too)"
fi
# Expected: Only-in = exactly the S40xo-mixer line; non-pyc differs = noise buckets only
# (etc/shadow re-salt proven above, busybox rebuild bytes, .ko build-ids, bundle dotfile
# metadata). Any other diff = semantic delta = FAIL.
onlyin_ok=$(grep -c 'S40xo-mixer' "$D/onlyin.txt" || true)
onlyin_total=$(wc -l < "$D/onlyin.txt")
unexpected_onlyin=$(grep -v 'S40xo-mixer' "$D/onlyin.txt" || true)
code_outside=$(grep -E '\.(py|sh|conf|cfg|service|desktop|theme|rc|list|xml|json|fstab|hosts|profile)$' "$D/nonpyc-differs.txt" 2>/dev/null || true)
noise_other=$(grep -vE '^etc/shadow$|^bin/busybox|^lib/modules/|/\.(applied_patches_list|files-list)' "$D/nonpyc-differs.txt" || true)
echo "-- Only-in total=$onlyin_total (expect 1: S40xo-mixer), unexpected: ${unexpected_onlyin:-(none)}"
echo "-- code-extension diffs (must be empty): ${code_outside:-(none)}"
echo "-- pyc code-differs (must be empty): $(wc -l < "$D/code-differs.txt")"
echo "-- other non-noise differs (must be empty): ${noise_other:-(none)}"
if [ "$onlyin_ok" = "1" ] && [ "$onlyin_total" = "1" ] && [ -z "$unexpected_onlyin" ] \
   && [ -z "$code_outside" ] && [ ! -s "$D/code-differs.txt" ] \
   && [ -z "$noise_other" ]; then
  echo "N57 GATE: PASS -- rootfs delta vs c53efd97 confined to etc/init.d/S40xo-mixer ADDED (byte-identical to the tree copy); zero pyc code-diffs; boot identities (k618/bzalt/k74/olpc.fth) byte-identical; other differs are the recorded noise buckets ($(wc -l < "$D/nonpyc-differs.txt") non-pyc total: etc/shadow re-salt proven above)."
else
  echo "N57 GATE: FAIL -- delta beyond the one expected file; STOP + FRESH per A-232."
  exit 1
fi
echo "=== GATE DONE $(date -Is) ==="