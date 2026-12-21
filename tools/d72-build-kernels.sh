#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# d72-build-kernels.sh — D72 (A-157 §3, TASKS row D72): the kernels for the
# ext4 online-resize-oops draft hardening. Runs on smarty.
#
# What gets built (all with the D62 variant-builder METHOD: baseline config +
# board/xo1/qemu-test.fragment (TEST ONLY), v02chat i586 toolchain, LOCALVERSION
# untouched so the release string identifies the baseline):
#   var-61869        6.18.69 PRISTINE tarball + shipped 6.18.68 config
#   var-7310         7.3.10  PRISTINE tarball + 73d61 alt-kernel config
#   var-74           7.4 FINAL tarball      + 73d61 alt-kernel config
#                    (A-157 said "newest 7.4-rc"; v7.4 FINAL was tagged
#                    2026-12-20 12:38 PST — newer — so the final supersedes
#                    the staged 7.4-rc7 tarball; disclosed in the report)
#   var-61869-x86_64 6.18.69, ARCH=x86_64, same ext4 options as var-61869
#                    (D72 sub-step 2: is the oops 32-bit only?), plus
#                    IA32_EMULATION=y so the SAME i386 v02chat test disk and
#                    grow script boot under it (recipe fidelity).
#
# PRISTINE sources on purpose: the project's kernel patches (pegasus, hgpk
# psmouse, gpio-cs5535) touch nothing under fs/ext4 or block/ (verified), so a
# pristine tarball carries the identical ext4 code AND is a stronger upstream
# evidence claim. The D62 builder's shipped-tree copy exists to match shipped
# BYTES for measurement; D72 measures the bug, not our bytes.
#
# Outputs: ~/d72/kernels/*.xo1(+ .config), sha256s + gates in the log.
# A failing build is logged and the OTHER kernels still build (the suite skips
# whatever is missing).
set -u
D72=$HOME/d72
BR=$HOME/Build/Apps/buildroot
MIRROR=$HOME/Build/Apps/xweetx
CC=$BR/output/xo1-v02chat/host/bin/i586-buildroot-linux-musl-
FRAG=$MIRROR/board/xo1/qemu-test.fragment
CFG6=$BR/output/xo1-v02chat/build/linux-6.18.68/.config
CFG7=$BR/output/alt-kernels/build-xo1-73d61/.config
TB=$D72/tarballs
SRC=$D72/src
LOGDIR=$D72/logs
mkdir -p "$D72/kernels" "$SRC" "$LOGDIR" "$TB"
STAMP=$(date -u +%Y%m%dT%H%M%SZ)
LOG=$LOGDIR/build-$STAMP.log
exec >> "$LOG" 2>&1
echo "=== D72 kernel builds $(date -u +%FT%TZ) on $(hostname) ==="

[ -x "${CC}gcc" ] || { echo "FATAL: no toolchain at ${CC}gcc"; exit 1; }
[ -f "$FRAG" ]    || { echo "FATAL: no fragment at $FRAG (sync the mirror)"; exit 1; }
[ -f "$CFG6" ]    || { echo "FATAL: no shipped 6.18 config"; exit 1; }
[ -f "$CFG7" ]    || { echo "FATAL: no 73d61 config"; exit 1; }
command -v gcc >/dev/null || { echo "FATAL: no host gcc for the x86_64 leg"; exit 1; }

# --- 7.4 FINAL tarball (supersedes the staged 7.4-rc7; disclosed) -----------
if [ ! -f "$TB/linux-7.4.tar.xz" ]; then
    echo "=== fetching linux-7.4.tar.xz from cdn.kernel.org ==="
    curl -fsSL --retry 3 -o "$TB/linux-7.4.tar.xz.part" \
        https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.4.tar.xz \
        && mv "$TB/linux-7.4.tar.xz.part" "$TB/linux-7.4.tar.xz" \
        || echo "WARN: 7.4 tarball fetch failed — var-74 will be skipped"
fi
( cd "$TB" && sha256sum -c "$LOGDIR/tarball-sha256.txt" 2>&1 ) \
    || echo "WARN: staged-tarball sha check failed (recorded, not fatal)"
sha256sum "$TB"/linux-*.tar.* 2>/dev/null >> "$LOGDIR/tarball-sha256-all-$STAMP.txt"

extract() { # TARBALL EXPECTED_TOPDIR VERSION PATCHLEVEL
    tb=$1; top=$2; ver=$3; plv=$4
    [ -f "$SRC/$top/Makefile" ] && { echo "=== $top already extracted ==="; return 0; }
    [ -f "$TB/$tb" ] || { echo "FAIL $top: no tarball $TB/$tb"; return 1; }
    echo "=== extracting $tb ==="
    case "$tb" in
        *.tar.xz) tar -xJf "$TB/$tb" -C "$SRC" ;;
        *.tar.gz) tar -xzf "$TB/$tb" -C "$SRC" ;;
        *) echo "FAIL $top: unknown tarball type"; return 1 ;;
    esac
    [ -f "$SRC/$top/Makefile" ] || { echo "FAIL $top: extract did not produce $SRC/$top"; return 1; }
    got=$(awk '/^VERSION =/{v=$3} /^PATCHLEVEL =/{p=$3} END{print v"."p}' "$SRC/$top/Makefile")
    [ "$got" = "$ver.$plv" ] || { echo "FAIL $top: Makefile says $got, want $ver.$plv"; return 1; }
    echo "$top: Makefile VERSION.PATCHLEVEL = $got OK"
}

build_variant() { # NAME KSRC BASECFG ARCH EXTRA_CONFIG_LINES
    NAME=$1; KSRC=$2; CFG=$3; ARCH=$4; shift 4
    O=$D72/build-$NAME
    echo "=== build $NAME: src=$KSRC arch=$ARCH cfg=$CFG ==="
    rm -rf "$O"; mkdir -p "$O"
    cp "$CFG" "$O/.config"
    # fragment first (virtio + generic tuning); 32-bit-only selectors inside it
    # are dropped by olddefconfig on x86_64 and kept on x86
    "$KSRC/scripts/kconfig/merge_config.sh" -m -O "$O" "$O/.config" "$FRAG" >/dev/null 2>&1 \
        || echo "WARN $NAME: merge_config rc=$?"
    if [ "$ARCH" = x86 ]; then
        # D62 lesson: pin 32-bit BEFORE olddefconfig (missing CONFIG_64BIT line
        # resolves to the Kconfig default, which once flipped a variant 64-bit).
        if grep -q "^CONFIG_64BIT=y" "$O/.config"; then
            echo "FAIL $NAME: config is 64-bit — this builder only makes i586 variants"; return 1
        fi
        sed -i '/^CONFIG_64BIT=/d; /^# CONFIG_64BIT is not set$/d' "$O/.config"
        printf '%s\n' '# CONFIG_64BIT is not set' >> "$O/.config"
    else
        # i386 -> x86_64 conversion: drop 32-bit CPU selectors AND the X86_32
        # choice member (two choice members set = olddefconfig may keep 32-bit),
        # then select X86_64. The gate below catches any other resolution.
        sed -i '/^CONFIG_M586MMX=/d; /^CONFIG_MGEODE_LX=/d; /^# CONFIG_MGEODE_LX is not set$/d; /^CONFIG_X86_32=/d; /^# CONFIG_X86_32 is not set$/d' "$O/.config"
        printf '%s\n' 'CONFIG_X86_64=y' >> "$O/.config"
    fi
    # extra per-build config lines (KEY=*** or KEY is not set form already literal)
    for kv in "$@"; do printf '%s\n' "$kv" >> "$O/.config"; done
    XC="$CC"
    if [ "$ARCH" = x86_64 ]; then XC=""; fi   # native host gcc builds x86_64
    if [ -n "$XC" ]; then
        make -s -C "$KSRC" O="$O" ARCH=$ARCH CROSS_COMPILE="$XC" olddefconfig || { echo "FAIL $NAME: olddefconfig"; return 1; }
    else
        make -s -C "$KSRC" O="$O" ARCH=$ARCH olddefconfig || { echo "FAIL $NAME: olddefconfig"; return 1; }
    fi
    # gates
    if [ "$ARCH" = x86 ]; then
        grep -q "^CONFIG_X86_32=y" "$O/.config" || { echo "FAIL $NAME: not 32-bit"; return 1; }
    else
        grep -q "^CONFIG_X86_64=y" "$O/.config" || { echo "FAIL $NAME: not 64-bit"; return 1; }
        grep -q "^CONFIG_IA32_EMULATION=y" "$O/.config" || { echo "FAIL $NAME: no IA32 emulation (i386 rootfs would not boot)"; return 1; }
        grep -q "^CONFIG_BINFMT_ELF=y" "$O/.config" || { echo "FAIL $NAME: no BINFMT_ELF"; return 1; }
    fi
    grep -q "^CONFIG_VIRTIO_BLK=y" "$O/.config" || { echo "FAIL $NAME: no VIRTIO_BLK"; return 1; }
    grep -q "^CONFIG_VIRTIO_NET=y" "$O/.config" || { echo "FAIL $NAME: no VIRTIO_NET"; return 1; }
    grep -q "^CONFIG_EXT4_FS=y" "$O/.config" || { echo "FAIL $NAME: EXT4_FS not built-in"; return 1; }
    lv=$(grep "^CONFIG_LOCALVERSION=" "$O/.config" || true)
    echo "$NAME localversion: ${lv:-<none>}"
    if [ -n "$XC" ]; then
        make -s -C "$KSRC" O="$O" ARCH=$ARCH CROSS_COMPILE="$XC" -j"$(nproc)" bzImage || { echo "FAIL $NAME: bzImage build"; return 1; }
    else
        make -s -C "$KSRC" O="$O" ARCH=$ARCH -j"$(nproc)" bzImage || { echo "FAIL $NAME: bzImage build"; return 1; }
    fi
    cp "$O/arch/x86/boot/bzImage" "$D72/kernels/var-$NAME.xo1"
    cp "$O/.config" "$D72/kernels/var-$NAME.config"
    sha256sum "$D72/kernels/var-$NAME.xo1"
    echo "$NAME built OK"
}

# ext4-option parity evidence for the x86_64 leg (row: "the same ext4 options")
parity() { # A B
    grep '^CONFIG_EXT4' "$D72/kernels/var-$1.config" > "$D72/results/ext4-opts-$1.txt" 2>/dev/null
    grep '^CONFIG_EXT4' "$D72/kernels/var-$2.config" > "$D72/results/ext4-opts-$2.txt" 2>/dev/null
    if diff -q "$D72/results/ext4-opts-$1.txt" "$D72/results/ext4-opts-$2.txt" >/dev/null 2>&1; then
        echo "PARITY OK: ext4 options identical between var-$1 and var-$2 ($(wc -l < "$D72/results/ext4-opts-$1.txt") lines)"
    else
        echo "PARITY DIFF between var-$1 and var-$2:"; diff "$D72/results/ext4-opts-$1.txt" "$D72/results/ext4-opts-$2.txt" | head -20
    fi
}

rc=0
# --- 6.18.69 (i586) ----------------------------------------------------------
if extract linux-6.18.69.tar.xz linux-6.18.69 6 18; then
    build_variant 61869 "$SRC/linux-6.18.69" "$CFG6" x86 || { echo "RESULT: var-61869 FAILED"; rc=1; }
fi
# --- 7.3.10 (i586) -----------------------------------------------------------
if extract linux-7.3.10.tar.xz linux-7.3.10 7 3; then
    build_variant 7310 "$SRC/linux-7.3.10" "$CFG7" x86 || { echo "RESULT: var-7310 FAILED"; rc=1; }
fi
# --- 7.4 FINAL (i586) ---------------------------------------------------------
if extract linux-7.4.tar.xz linux-7.4 7 4; then
    build_variant 74 "$SRC/linux-7.4" "$CFG7" x86 || { echo "RESULT: var-74 FAILED"; rc=1; }
fi
# --- 6.18.69 (x86_64, D72 sub-step 2) ----------------------------------------
if [ -f "$SRC/linux-6.18.69/Makefile" ]; then
    build_variant 61869-x86_64 "$SRC/linux-6.18.69" "$CFG6" x86_64 \
        "CONFIG_IA32_EMULATION=y" "CONFIG_BINFMT_ELF=y" \
        || echo "RESULT: var-61869-x86_64 FAILED"
    if [ -f "$D72/kernels/var-61869.config" ] && [ -f "$D72/kernels/var-61869-x86_64.config" ]; then
        mkdir -p "$D72/results"
        parity 61869 61869-x86_64
    fi
fi

echo "=== D72 builds done $(date -u +%FT%TZ); kernels present: ==="
ls -la "$D72/kernels/" 2>/dev/null
exit $rc