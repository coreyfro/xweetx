#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# check-elf.sh BUILDROOT_DIR [xo1|xo4|both]
#
# Static checks on every ELF file in output/<board>/target:
#   xo1: no SSE/AVX register use (the Geode LX has none). The only allowed exception
#        is libgcc_s's _Float16/bfloat16 helpers, and only if no binary imports them.
#        Also counts 3DNow! (pf*/pi2f*/femms): legal on the Geode LX (it has 3dnow/3dnowext,
#        no SSE), but GCC's geode arch turns on -m3dnow/-m3dnowa by default, so this is a
#        baseline inventory (WP-17). CHECK_ELF_STRICT=1 turns a non-zero count into a FAIL --
#        the guard for a compiler-flag/baseline change. x86 only; the ARM (xo4) pass is untouched.
#   xo4: every ELF must be ARMv7 (Tag_CPU_arch v7) -- nothing for a newer CPU than the PJ4B.
# XO1_OUT / XO4_OUT pick another output directory (default output/xo1, output/xo4), e.g. XO1_OUT=output/xo1-modern.
# Exit status 0 = PASS.
set -eu
BR=$(cd "$1" && pwd); WHICH=${2:-both}
rc=0

# 3DNow! mnemonics (WP-17, from tools/scan-3dnow-draft.sh): pf* (pfadd/pfsub/pfmul/...),
# pi2f* (pi2fw/pi2fd), and femms. "prefetch*" starts with "pr", so the pf prefix does not catch it.
DNOW_PAT='^[[:space:]]*[0-9a-f]+:[[:space:]]+(pf[0-9a-z]+|pi2f[0-9a-z]*|femms)([[:space:]]|$)'

check_xo1() {
    T=$BR/${XO1_OUT:-output/xo1}/target; H=$BR/${XO1_OUT:-output/xo1}/host/bin
    OD=$H/i586-buildroot-linux-musl-objdump; RE=$H/i586-buildroot-linux-musl-readelf
    n=0; bad=0; dnow=0
    for f in $(find "$T" -type f \( -perm -u+x -o -name '*.so*' -o -name '*.ko' \)); do
        head -c4 "$f" 2>/dev/null | grep -q ELF || continue
        n=$((n+1))
        dis=$("$OD" -d --no-show-raw-insn "$f" 2>/dev/null || true)
        # WP-17 3DNow! inventory: legal on the Geode LX, but GCC's geode arch enables
        # -m3dnow/-m3dnowa by default, so count it; CHECK_ELF_STRICT=1 fails on non-zero.
        d=$(printf '%s\n' "$dis" | grep -cE "$DNOW_PAT" || true)
        if [ "$d" -gt 0 ]; then
            dnow=$((dnow+d))
            echo "  xo1 3DNow!: $d instructions in ${f#$T}"
        fi
        # SSE/AVX register use (the Geode LX has none)
        x=$(printf '%s\n' "$dis" | grep -cE "%xmm|%ymm" || true)
        [ "$x" -gt 0 ] || continue
        if [ "${f#$T}" = "/lib/libgcc_s.so.1" ]; then
            # allowed only if every SSE user is a half-float helper
            other=$(printf '%s\n' "$dis" | awk '/^[0-9a-f]+ <.*>:$/ {fn=$2} /%xmm|%ymm/ {print fn}' \
                    | sort -u | grep -vE "__(mul|div)hc3@|__(extend|trunc)[a-z]*(hf|bf)[a-z]*2@|__floatbitint(hf|bf)@" || true)
            [ -z "$other" ] && continue
            echo "  xo1 SSE outside half-float helpers in libgcc_s: $other"
        else
            echo "  xo1 SSE: $x instructions in ${f#$T}"
        fi
        bad=$((bad+1))
    done
    imp=0
    for f in $(find "$T" -type f \( -perm -u+x -o -name '*.so*' \)); do
        head -c4 "$f" 2>/dev/null | grep -q ELF || continue
        [ "${f#$T}" = "/lib/libgcc_s.so.1" ] && continue
        s=$("$RE" --dyn-syms -W "$f" 2>/dev/null | awk '$7=="UND" {print $8}' \
            | grep -E "^__(mul|div)hc3$|^__(extend|trunc)[a-z]*(hf|bf)[a-z]*2$|^__floatbitint(hf|bf)$" || true)
        [ -n "$s" ] && { echo "  xo1 imports SSE half-float helper: ${f#$T}: $s"; imp=$((imp+1)); }
    done
    echo "xo1: scanned $n ELF files; SSE problems: $bad; half-float imports: $imp; 3DNow! instructions: $dnow"
    [ "$bad" = 0 ] && [ "$imp" = 0 ] || rc=1
    if [ "${CHECK_ELF_STRICT:-0}" = 1 ] && [ "$dnow" != 0 ]; then
        echo "  xo1 STRICT: $dnow 3DNow! instructions present (Geode baseline change? -march=geode enables -m3dnow by default)"
        rc=1
    fi
}

check_xo4() {
    T=$BR/${XO4_OUT:-output/xo4}/target; RE=$BR/${XO4_OUT:-output/xo4}/host/bin/arm-buildroot-linux-musleabihf-readelf
    n=0; bad=0
    for f in $(find "$T" -type f \( -perm -u+x -o -name '*.so*' -o -name '*.ko' \)); do
        head -c4 "$f" 2>/dev/null | grep -q ELF || continue
        n=$((n+1))
        a=$("$RE" -A "$f" 2>/dev/null | awk -F': ' '/Tag_CPU_arch:/ {print $2; exit}')
        case "$a" in v7|v6*|v5*|v4*|"") ;; *) echo "  xo4 newer than ARMv7 ($a): ${f#$T}"; bad=$((bad+1)) ;; esac
    done
    echo "xo4: scanned $n ELF files; newer-than-ARMv7: $bad"
    [ "$bad" = 0 ] || rc=1
}

case "$WHICH" in
    xo1) check_xo1 ;; xo4) check_xo4 ;; both) check_xo1; check_xo4 ;;
    *) echo "usage: $0 BUILDROOT_DIR [xo1|xo4|both]" >&2; exit 2 ;;
esac
[ $rc = 0 ] && echo PASS || echo FAIL
exit $rc
