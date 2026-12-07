#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# scan-3dnow-draft.sh BUILDROOT_DIR [xo1]
#
# DRAFT (WP-17 recon, Instruction 9 step 4) -- NOT merged into check-elf.sh. Count-only.
#
# Counts 3DNow! instructions in every ELF of output/<board>/target, using the same file set
# and objdump invocation as check-elf.sh's xo1 pass.
#
# Why this exists: the current xo1 build uses -march=geode (BR2_x86_geode -> BR2_GCC_TARGET_ARCH
# ="geode"), and GCC 14.3's geode arch turns on -m3dnow/-m3dnowa/-mmx by default (verified with
# `gcc -Q --help=target`). The Geode LX on the XO-1 DOES implement 3dnow/3dnowext (cpuinfo on
# .152: family 5 model 0xa flags = mmx mmxext 3dnow 3dnowext 3dnowprefetch, no sse), so 3DNow! is
# legal here -- unlike SSE, which the LX lacks and check-elf.sh already gates. This scan is a
# baseline inventory: how much 3DNow! is actually in the image, for any future flag/baseline change.
#
# Detection (validated against this binutils by assembling known 3DNow! and disassembling):
#   objdump -d --no-show-raw-insn emits  "  addr:\t< mnemonic > <operands>"
#   3DNow! mnemonics: pf*  (pfadd pfsub pfmul pfrcp pfrsqrt pfacc pfcmpeq pfcmpgt pfcmpge pfmin
#   pfmax ...), pi2f*  (pi2fw pi2fd), and femms. Opcode forms: 0f 0f /r for pf*/pi2f*, 0f 0e for
#   femms. "prefetch*" starts with "pr", not "pf", so the pf prefix does not catch it.
set -eu
BR=$(cd "$1" && pwd); WHICH=${2:-xo1}
T=$BR/output/xo1/target; H=$BR/output/xo1/host/bin
OD=$H/i586-buildroot-linux-musl-objdump
# mnemonic = first token after "addr:"; match 3DNow! families only
PAT='^[[:space:]]*[0-9a-f]+:[[:space:]]+(pf[0-9a-z]+|pi2f[0-9a-z]*|femms)([[:space:]]|$)'
n=0; files=0; total=0
for f in $(find "$T" -type f \( -perm -u+x -o -name '*.so*' -o -name '*.ko' \)); do
    head -c4 "$f" 2>/dev/null | grep -q ELF || continue
    n=$((n+1))
    c=$("$OD" -d --no-show-raw-insn "$f" 2>/dev/null | grep -cE "$PAT" || true)
    if [ "$c" -gt 0 ]; then files=$((files+1)); total=$((total+c)); echo "  $c  ${f#$T}"; fi
done
echo "3dnow-draft: scanned $n ELF files; $files contain 3DNow! ($total instructions)"