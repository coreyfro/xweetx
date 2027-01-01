#!/bin/sh
# launch-n105-vm.sh -- N105 VM round (A-449 sec.5): the 618lru option set under QEMU.
# N41's measurement-variant method: the SHIPPED v02chat 6.18.70 config
# (LOCALVERSION -olpcmodern as-is, so the rootfs's /lib/modules/6.18.70-olpcmodern
# loads unmodified -- D35) + the n105 fragment (LRU_GEN/PSI -- what is measured)
# + the qemu carrier fragments (virtio block/net, bochs DRM).
# Out-of-tree build from the patched clean 6.18.70 tree; never touches the
# shipped build dir, the 618lru artifact, or the tree's sources.
# Usage: sh ~/launch-n105-vm.sh <KSRC>
set -eu
REPO=$HOME/Build/Personal/xweetx
BR=$HOME/Build/Personal/buildroot
APPS=$HOME/Build/Apps/buildroot
BASE=$APPS/output/xo1-v02chat/build/linux-6.18.70/.config
FRAG_N105=$REPO/patches/ask/n105-stop-before-thrashing.fragment
FRAG_QTEST=$REPO/board/xo1/qemu-test.fragment
FRAG_QVID=$REPO/board/xo1/qemu-video.fragment
HOST=$BR/output/xo1-v02next/host
CROSS=$HOST/bin/i586-buildroot-linux-musl-
KSRC=${1:?usage: launch-n105-vm.sh <KSRC>}
OUT=$HOME/scratch/n105-vm/out

# --- guards (A-55): every input must exist; the motivating feature must be there ---
[ -f "$FRAG_N105" ] || { echo "GUARD: no n105 fragment" >&2; exit 3; }
grep -q '^CONFIG_LRU_GEN=y$' "$FRAG_N105" || { echo "GUARD: n105 fragment lacks LRU_GEN" >&2; exit 3; }
grep -q '^CONFIG_PSI=y$' "$FRAG_N105" || { echo "GUARD: n105 fragment lacks PSI" >&2; exit 3; }
[ -f "$FRAG_QTEST" ] || { echo "GUARD: no qemu-test fragment" >&2; exit 3; }
grep -q '^CONFIG_VIRTIO_BLK=y$' "$FRAG_QTEST" || { echo "GUARD: qemu-test lacks VIRTIO_BLK" >&2; exit 3; }
[ -f "$FRAG_QVID" ] || { echo "GUARD: no qemu-video fragment" >&2; exit 3; }
grep -q '^CONFIG_DRM_BOCHS=y$' "$FRAG_QVID" || { echo "GUARD: qemu-video lacks DRM_BOCHS" >&2; exit 3; }
[ -f "$BASE" ] || { echo "GUARD: no shipped config at $BASE" >&2; exit 3; }
grep -q '^CONFIG_LOCALVERSION="-olpcmodern"$' "$BASE" || { echo "GUARD: shipped config LOCALVERSION is not -olpcmodern" >&2; exit 3; }
[ -f "$KSRC/Makefile" ] || { echo "GUARD: no tree at $KSRC" >&2; exit 3; }
KVER=$(make -s -C "$KSRC" kernelversion 2>/dev/null || echo unknown)
[ "$KVER" = "6.18.70" ] || { echo "GUARD: tree is $KVER, expected 6.18.70" >&2; exit 3; }
[ -f "$KSRC/.xweetx-patches" ] || { echo "GUARD: tree is not patch-noted (not our xo1 tree)" >&2; exit 3; }
echo "== tree patch series:"
sed 's/^/   /' "$KSRC/.xweetx-patches"
if [ -e "$KSRC/.config" ] || [ -e "$KSRC/arch/x86/boot/bzImage" ]; then
  echo "GUARD: tree has in-tree build artifacts" >&2; exit 3
fi
[ -x "${CROSS}gcc" ] || { echo "GUARD: no toolchain at $CROSS" >&2; exit 3; }
[ -f "$BR/support/kconfig/merge_config.sh" ] || { echo "GUARD: no merge_config.sh" >&2; exit 3; }
if [ -e "$OUT" ]; then echo "GUARD: $OUT exists -- move it aside (never reuse)" >&2; exit 3; fi

# --- config assembly (N41 method: shipped base + fragments, LOCALVERSION as-is) ---
mkdir -p "$OUT"
cp "$BASE" "$OUT/.config"
# D74 pitfall: a fragment without a trailing newline can mangle its last symbol
# when merged (qemu-video.fragment ends 'CONFIG_DRM_BOCHS=y' with no newline).
# Merge newline-appended copies instead.
for f in "$FRAG_N105" "$FRAG_QTEST" "$FRAG_QVID"; do
  b=$(basename "$f")
  if [ -n "$(tail -c1 "$f")" ]; then
    { cat "$f"; echo; } > "$OUT/$b"
    echo "   (appended trailing newline to $b)"
  else
    cp "$f" "$OUT/$b"
  fi
done
"$BR/support/kconfig/merge_config.sh" -m -O "$OUT" "$OUT/.config" \
  "$OUT/n105-stop-before-thrashing.fragment" "$OUT/qemu-test.fragment" "$OUT/qemu-video.fragment"

# D62: the 32-bit pin must be in place before olddefconfig.
# arch/x86/Kconfig: 64BIT defaults to y when ARCH=x86 (default "$(ARCH)" != "i386").
# The shipped config has NO 64BIT line at all (buildroot built it ARCH=i386, where
# the symbol is invisible), so olddefconfig with ARCH=x86 would flip to 64-bit.
# Pin it explicitly, whichever state the merged config is in.
if grep -q '^CONFIG_64BIT=y' "$OUT/.config"; then
  sed -i '/^CONFIG_64BIT=y$/d' "$OUT/.config"
  echo "   (D62: removed stray CONFIG_64BIT=y before olddefconfig)"
fi
if ! grep -q '^CONFIG_64BIT=' "$OUT/.config"; then
  echo '# CONFIG_64BIT is not set' >> "$OUT/.config"
  echo "   (D62: pinned CONFIG_64BIT not set -- ARCH=x86 defaults it to y)"
fi
if [ -n "$(tail -c1 "$OUT/.config")" ]; then echo >> "$OUT/.config"; fi

echo "== olddefconfig"
make -C "$KSRC" O="$OUT" ARCH=x86 CROSS_COMPILE="$CROSS" olddefconfig

# --- gates (A-55 inline post-checks, same command) ---
CFG=$OUT/.config
fail=0
for s in CONFIG_X86_32 CONFIG_MMU CONFIG_LRU_GEN CONFIG_LRU_GEN_ENABLED CONFIG_PSI \
         CONFIG_VIRTIO_BLK CONFIG_VIRTIO_NET CONFIG_VIRTIO_PCI CONFIG_DRM_BOCHS CONFIG_EXT4_FS; do
  grep -q "^$s=y" "$CFG" || { echo "GATE FAIL: $s not =y" >&2; fail=1; }
done
if grep -q '^CONFIG_64BIT=y' "$CFG" || grep -q '^CONFIG_X86_64=y' "$CFG"; then
  echo "GATE FAIL: 64-bit crept in" >&2; fail=1
fi
grep -q '^CONFIG_LOCALVERSION="-olpcmodern"$' "$CFG" || { echo "GATE FAIL: LOCALVERSION changed" >&2; fail=1; }
[ "$fail" = 0 ] || exit 4
echo "GATES: all pass"

# --- build ---
echo "== build start $(date)"
set +e
if systemd-run --user --scope -q -p MemoryMax=10G true 2>/dev/null; then
  systemd-run --user --scope -q -p MemoryMax=10G nice -n 19 \
    make -C "$KSRC" O="$OUT" ARCH=x86 CROSS_COMPILE="$CROSS" -j12 bzImage
else
  nice -n 19 make -C "$KSRC" O="$OUT" ARCH=x86 CROSS_COMPILE="$CROSS" -j12 bzImage
fi
RC=$?
set -e
echo "BUILD_EXIT=$RC"
[ "$RC" = 0 ] || exit "$RC"

# --- post-checks (inline; the log carries the numbers) ---
REL=$(cat "$OUT/include/config/kernel.release")
echo "kernel.release: $REL"
[ "$REL" = "6.18.70-olpcmodern" ] || { echo "POSTCHECK FAIL: release $REL" >&2; exit 5; }
ls -la "$OUT/arch/x86/boot/bzImage"
sha256sum "$OUT/arch/x86/boot/bzImage"
grep -E '^(CONFIG_LRU_GEN|CONFIG_LRU_GEN_ENABLED|CONFIG_PSI|CONFIG_VIRTIO_BLK|CONFIG_VIRTIO_NET|CONFIG_VIRTIO_PCI|CONFIG_DRM_BOCHS)=' "$CFG"
cp "$CFG" "$HOME/scratch/n105-vm/var-618lru-vm.config"
echo "== n105-vm variant done $(date)"