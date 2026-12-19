#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# d62-variant-kernel.sh — D62 Part A (A-133): measurement-VARIANT kernels.
#
# For each shipped baseline (6.18.68, 7.3.9-olpcmodern-k73d61): the SHIPPED
# config + board/xo1/qemu-test.fragment (TEST ONLY — virtio block/net + generic
# 586+MMX tuning; never a real-card kernel; D35 precedent, accepted A-110),
# built with the v02chat toolchain so it matches the shipped rootfs. LOCALVERSION
# is NOT touched, so each variant reports its baseline's release and the rootfs's
# existing module tree loads unmodified (the D35 lesson: uname must match
# /lib/modules/ or modules miss).
#
# Outputs: ~/d62/kernels/var-618.xo1(+ .config), var-73d61.xo1(+ .config) and
# the sha256s in the log. Part A then boots these through the STANDARD vxo.sh
# harness (virtio route, injection on — the harness needs its ssh/display shim),
# full D35/D40/D44 measurement + one D49 kill each; every number labelled
# "variant-basis". The kernel-vs-kernel delta is what matters, not absolutes.
set -eu
D62=$HOME/d62
BR=$HOME/Build/Apps/buildroot
MIRROR=$HOME/Build/Apps/xweetx
CC=$BR/output/xo1-v02chat/host/bin/i586-buildroot-linux-musl-
FRAG=$MIRROR/board/xo1/qemu-test.fragment
LOGDIR=$D62/logs
mkdir -p "$D62/kernels" "$LOGDIR"
LOG=$LOGDIR/variants-$(date -u +%Y%m%dT%H%M%SZ).log
exec >> "$LOG" 2>&1
echo "=== D62 variant kernels $(date -u +%FT%TZ) ==="

[ -x "${CC}gcc" ] || { echo "FAIL: no toolchain at ${CC}gcc"; exit 1; }
[ -f "$FRAG" ] || { echo "FAIL: no fragment at $FRAG (sync the mirror)"; exit 1; }

build_variant() { # NAME KSRC SHIPPED_CONFIG OUTDIR
    NAME=$1; KSRC=$2; CFG=$3; O=$4
    echo "=== variant $NAME: src=$KSRC cfg=$CFG out=$O ==="
    [ -f "$CFG" ] || { echo "FAIL: no shipped config $CFG"; exit 1; }
    mkdir -p "$O"
    cp "$CFG" "$O/.config"
    "$KSRC/scripts/kconfig/merge_config.sh" -m -O "$O" "$O/.config" "$FRAG"
    # Pin the word size BEFORE olddefconfig: the shipped 6.18.68 config carries
    # no CONFIG_64BIT line at all, and olddefconfig resolves a missing symbol to
    # its Kconfig default (y on this tree) — that flipped the variant to 64-bit
    # (19:50 UTC run; the 32-bit gate caught it). The 7.3.9 config already says
    # "not set", so the pin is a no-op there. Both variants must be i586.
    if grep -q "^CONFIG_64BIT=y" "$O/.config"; then
        echo "FAIL $NAME: config is 64-bit — this builder only makes i586 variants"; exit 1
    fi
    sed -i '/^CONFIG_64BIT=/d; /^# CONFIG_64BIT is not set$/d' "$O/.config"
    printf '%s\n' '# CONFIG_64BIT is not set' >> "$O/.config"
    make -s -C "$KSRC" O="$O" ARCH=x86 CROSS_COMPILE="$CC" olddefconfig
    # gates: 32-bit, fragment survived, modules keep matching the rootfs tree
    grep -q "^CONFIG_X86_32=y" "$O/.config" || { echo "FAIL $NAME: not 32-bit"; exit 1; }
    grep -q "^CONFIG_VIRTIO_BLK=y" "$O/.config" || { echo "FAIL $NAME: no VIRTIO_BLK"; exit 1; }
    grep -q "^CONFIG_VIRTIO_NET=y" "$O/.config" || { echo "FAIL $NAME: no VIRTIO_NET"; exit 1; }
    grep -q "^CONFIG_M586MMX=y" "$O/.config" \
        || echo "WARN $NAME: M586MMX not set after olddefconfig (recorded, not fatal)"
    grep -q "^# CONFIG_MGEODE_LX is not set" "$O/.config" \
        || echo "WARN $NAME: MGEODE_LX still set after olddefconfig"
    lv=$(grep "^CONFIG_LOCALVERSION=" "$O/.config" || true)
    echo "$NAME localversion: ${lv:-<none>}"
    case "$NAME" in
        618)   want='-olpcmodern' ;;
        73d61) want='-olpcmodern-k73d61' ;;
    esac
    case "$lv" in *"=\"$want\""*) ;; *) echo "FAIL $NAME: LOCALVERSION != $want — module tree would not match"; exit 1 ;; esac
    make -s -C "$KSRC" O="$O" ARCH=x86 CROSS_COMPILE="$CC" -j"$(nproc)" bzImage
    cp "$O/arch/x86/boot/bzImage" "$D62/kernels/var-$NAME.xo1"
    cp "$O/.config" "$D62/kernels/var-$NAME.config"
    echo "$NAME built:"
    sha256sum "$D62/kernels/var-$NAME.xo1"
}

# --- 6.18.68 variant ---------------------------------------------------------
# Source = a PRIVATE COPY of buildroot's shipped tree (its patches are already
# applied there; re-patching a fresh extract risks drift from the shipped bytes).
# The first attempt (16:26 UTC run) used the shipped tree in place and the kernel
# refused the out-of-tree O= build: "The source tree is not clean" — the shipped
# build leaves artifacts in its source dir. So: copy the tree once, mrproper THE
# COPY (the shipped tree is never touched), then O= build from the clean copy.
SRC6=$D62/src-6.18.68
SHIPPED6=$BR/output/xo1-v02chat/build/linux-6.18.68
[ -f "$SHIPPED6/.config" ] || { echo "FAIL: no shipped 6.18.68 config at $SHIPPED6/.config"; exit 1; }
if [ ! -f "$SRC6/Makefile" ]; then
    echo "=== copying the shipped 6.18.68 tree to $SRC6 (once; ~1.9 G) ==="
    rm -rf "$D62/src-6.18.68.tmp"
    cp -a "$SHIPPED6" "$D62/src-6.18.68.tmp"
    mv "$D62/src-6.18.68.tmp" "$SRC6"
fi
echo "=== mrproper the private copy (shipped tree untouched) ==="
( cd "$SRC6" && make ARCH=x86 mrproper ) \
    || echo "WARN: mrproper rc=$? on the copy — if the build below reports 'source tree is not clean', the copy is still dirty"
build_variant 618 "$SRC6" "$SHIPPED6/.config" "$D62/var-618"

# --- 7.3.9 variant ------------------------------------------------------------
# Fresh extract of the N31 tarball + our kernel patches reapplied (the tarball is
# pristine 7.3.9 — verified: zero hgpk references in psmouse-base.c). Patch check
# uses Buildroot's exact invocation, -F0 -g0 -p1 (A-130).
# The tarball's top level is linux-7.3.9/, so it extracts to $D62/linux-7.3.9;
# SRC7 must be $D62 for the "$SRC7/linux-7.3.9" paths below to resolve (the
# 19:55 UTC run had SRC7=$D62/src-7.3.9 and died on the first cd).
SRC7=$D62
if [ ! -f "$SRC7/linux-7.3.9/Makefile" ]; then
    echo "=== extracting 7.3.9 tarball into $D62 ==="
    [ -f "$HOME/linux-7.3.9-n31.tar.xz" ] || { echo "FAIL: no tarball"; exit 1; }
    tar -xJf "$HOME/linux-7.3.9-n31.tar.xz" -C "$D62"
fi
for d in "$MIRROR/patches/linux-xo1" "$MIRROR/patches/linux-xo1-7"; do
    [ -d "$d" ] || continue
    for p in "$d"/*.patch; do
        [ -f "$p" ] || continue
        echo "-- patch: $(basename "$p")"
        ( cd "$SRC7/linux-7.3.9" \
          && patch -F0 -g0 -p1 --no-backup-if-mismatch -t -N -i "$p" )
    done
done
# prove the carries landed (D61/N31 interface facts)
grep -q "hgpk_init" "$SRC7/linux-7.3.9/drivers/input/mouse/psmouse-base.c" \
    || { echo "FAIL: HGPK carry missing after patch series"; exit 1; }

build_variant 73d61 \
    "$SRC7/linux-7.3.9" \
    "$BR/output/alt-kernels/build-xo1-73d61/.config" \
    "$D62/var-73d61"

echo "=== variants done $(date -u +%FT%TZ) ==="