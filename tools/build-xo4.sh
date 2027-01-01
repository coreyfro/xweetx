#!/bin/sh
# build-xo4.sh FLAVOUR [BUILDROOT_DIR] -- XO-4 (ARMv7) flavour builder, the xo4 counterpart of
# tools/build.sh (which stays XO-1-only by design: "always from a checked-in defconfig plus one
# fragment, never a hand-edited .config"). Same discipline, same guards; the board differs.
#
# Flavour v02 (A-50, 2026-12-14): the xo4 base (configs/xo4_defconfig -- which already carries
# the WP-06 audio kernel symbols via board/xo4/linux.fragment) plus board/common/
# sugar-v02chat.fragment VERBATIM -- "the same Sugar fragment as v02chat (nine activities,
# Chat, audio plugins)". On the XO-4, v02 therefore means the v02chat stack from the start
# (the XO-1's v02/v02chat split was an experiment sequence; the XO-4 starts from the full stack).
# Separate output dir: output/xo4-v02. Gate per A-50: check-elf (xo4). The XO-1 build's QEMU
# i386 import probe has NO xo4 equivalent here (the xo4 host tree carries no qemu user-mode
# binary; adding one is the architect's call) -- recorded as a known gap, not a silent skip.
#
# Flavour v02next (2027-01-01) is the v0.2 image: the XO-1's own sugar-v02next.fragment, so both XOs
# get the same software. v02 is v0.1's recipe and misses everything that is new in v0.2.
# No SD image from either flavour (B12a's beetx-v01-xo4.img is the XO-4 card; a Sugar XO-4 image
# waits for B12c's QEMU proxy pass and first-boot evidence).
#
# FRESH=1 wipes the output dir first. REQUIRED on a flavour's first build: `make ..._defconfig`
# recreates $O/build before the config guard runs, and the guard cannot tell a fresh tree from a
# previous one (the attempt-12 lesson recorded in build.sh; same trap, same answer).
# DEDICATED=1: only while the owner has stopped inference on smarty (workshop/SMARTY.md): 12 jobs in
# a 24 GB scope, refuses to start under 30 GB available. Default (shared mode): 4 jobs, 4 GB,
# 10 GB gate -- it can never meet a running model server.
set -eu
. "$(dirname "$0")/sanitize-ldpath.sh"   # A-189
flavour=${1:?usage: tools/build-xo4.sh v02|v02next [BUILDROOT_DIR]}
EXT=$(cd "$(dirname "$0")/.." && pwd)
BR=$(cd "${2:-$EXT/../buildroot}" && pwd)
case "$flavour" in
  v02)     frag=$EXT/board/common/sugar-v02chat.fragment ;;
  v02next) frag=$EXT/board/common/sugar-v02next.fragment ;;
  *)       echo "unknown flavour '$flavour' (known: v02, v02next)" >&2; exit 2 ;;
esac
[ -f "$frag" ] || { echo "no fragment $frag" >&2; exit 2; }
O=output/xo4-$flavour
cd "$BR"
# A-53 item 1: the tree must carry the checked-in patch set before the first make (a fresh clone
# becomes build-complete here; a drifted tree refuses to build).
"$EXT/tools/apply-buildroot-patches.sh" "$BR"

if [ "${DEDICATED:-0}" = 1 ]; then jobs=12 memmax=24G minfree=30; mode=dedicated; else jobs=4 memmax=4G minfree=10; mode=shared; fi
avail=$(free -g | awk '/^Mem:/ { print $7 }')
[ "${avail:-0}" -ge "$minfree" ] || { echo "only ${avail} GB available (< $minfree): not starting (workshop/SMARTY.md)" >&2; exit 3; }
echo "mode: $mode, -j$jobs, MemoryMax=$memmax, ${avail} GB available"

if [ "${FRESH:-0}" = 1 ]; then echo "FRESH=1: removing $O"; rm -rf -- "$O"; fi
make BR2_EXTERNAL="$EXT" O="$O" xo4_defconfig
cat "$frag" >> "$O/.config"
sed -i "s/^BR2_JLEVEL=.*/BR2_JLEVEL=$jobs/" "$O/.config"
make O="$O" olddefconfig

# Every fragment line must have survived olddefconfig (a dependency can silently drop one).
bad=0
grep -E '^(BR2_|# BR2_)' "$frag" | while IFS= read -r line; do
  grep -qxF -- "$line" "$O/.config" || { echo "NOT IN .config: $line" >&2; echo x; }
done | grep -q x && bad=1
[ "$bad" = 0 ] || { echo "fragment lines were dropped by olddefconfig: fix the fragment or its dependencies" >&2; exit 4; }

# Same config as the last build of this output directory, or FRESH=1 (see the header). BR2_JLEVEL
# may differ, and so may BR2_EXTERNAL_*_VERSION, which `make xo4_defconfig` rewrites from the
# external tree's git state at every commit.
if [ "${FRESH:-0}" != 1 ] && [ -d "$O/build" ]; then
  [ -f "$O/.config.built" ] || { echo "$O was built without a recorded config: rerun with FRESH=1" >&2; exit 5; }
  ignore='^(BR2_JLEVEL|BR2_EXTERNAL_[A-Z0-9_]*_VERSION)='
  # Temp files, not <(...): keep this script parseable by any POSIX sh (dash chokes on the
  # process substitution build.sh uses; smarty's sh happens to be bash, portability is free).
  grep -Ev "$ignore" "$O/.config.built" > "$O/.config.built.filter"
  grep -Ev "$ignore" "$O/.config" > "$O/.config.filter"
  if ! diff "$O/.config.built.filter" "$O/.config.filter" >&2; then
    rm -f "$O/.config.built.filter" "$O/.config.filter"
    echo "the config changed since $O was built (diff above): rerun with FRESH=1" >&2; exit 5
  fi
  rm -f "$O/.config.built.filter" "$O/.config.filter"
fi
cp "$O/.config" "$O/.config.built"

systemd-run --user --scope -p MemoryMax=$memmax -p MemorySwapMax=0 nice -n 19 make O="$O"

# The A-50 gate for this flavour: nothing newer than ARMv7 in the whole tree.
XO4_OUT="$O" "$EXT/scripts/check-elf.sh" "$BR" xo4
# Known gap (header): no QEMU import probe on xo4 -- python/typelib completeness is NOT proven
# at build time here; first boot (or a future qemu-arm host tool) is the test.
echo "NOTE: xo4 has no import-probe equivalent (no qemu user-mode in the host tree); see header."