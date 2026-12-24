#!/bin/sh
# test-alt-kernel-tag.sh [SHELL] -- exercise scripts/alt-kernel-slot-check.sh (A-176)
# on fixture trees: the `want` gate (board/xo1/alt-kernel.tag vs FIRST_CLASS) and
# the `landed` postcheck (the tarball's tag + the module dir's -k<TAG> suffix vs
# the tree's tag). The mismatch cases ARE N38's trap: a tarball, module tree or
# tag that is not the tagged first-class kernel must FAIL, never pass silently.
# Default SHELL is sh; pass "busybox ash" to test under the XO's own shell.
# Exit 0 = PASS.
set -u
SH=${1:-sh}
EXT=$(cd "$(dirname "$0")/.." && pwd)
C=$EXT/scripts/alt-kernel-slot-check.sh
T=$(mktemp -d)
fail=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }

# fixture factory: $1 = dir name, $2 = alt-kernel.tag contents, $3 = FIRST_CLASS value
fx() {
  D=$T/$1
  mkdir -p "$D/board/xo1" "$D/board/common/rootfs-overlay/etc"
  printf '%s\n' "$2" > "$D/board/xo1/alt-kernel.tag"
  { echo 'TRIAL_TIMEOUT=900'; echo "FIRST_CLASS=\"$3\""; echo 'RELEASE_TAG=618'; } \
    > "$D/board/common/rootfs-overlay/etc/xo-kernel.conf"
}
want()   { ALT_SLOT_EXT=$1 $SH "$C" want 2>&1; }
landed() { ALT_SLOT_EXT=$1 $SH "$C" landed "$2" "$3" "$4" 2>&1; }

echo "== want gate"
fx w1 74 "618 74"
check "want: tag 74 in FIRST_CLASS '618 74' passes, prints 74" \
      '[ "$(want "$D")" = 74 ]'
fx w2 73d61 "618 74"
check "want: 73d61 not in FIRST_CLASS fails (N38's trap: the old default)" \
      '! want "$D" >/dev/null'
fx w3 "" "618 74"
check "want: empty tag file fails" '! want "$D" >/dev/null'
fx w4 " 74 " "618 74"
check "want: stray spaces around the tag are trimmed, passes" '[ "$(want "$D")" = 74 ]'
fx w5 "../etc/passwd" "618 74"
check "want: tag with path/garbage fails" '! want "$D" >/dev/null'
fx w6 74 ""
check "want: empty FIRST_CLASS fails" '! want "$D" >/dev/null'
D=$T/w7; mkdir -p "$D/board/xo1" "$D/board/common/rootfs-overlay/etc"
check "want: missing tag file fails" '! want "$D" >/dev/null'

echo "== landed postcheck"
fx l1 74 "618 74"
check "landed: k74 tarball + k74 modules + first-class passes" \
      'landed "$D" 74 74 7.4.0-olpcmodern-k74 | grep -q "landed slot OK"'
check "landed: 73d61 modules instead of 74 FAILS (the N38 trap, landed)" \
      '! landed "$D" 74 73d61 7.3.9-olpcmodern-k73d61 >/dev/null'
check "landed: right modules, wrong tagged copy (73g27) FAILS" \
      '! landed "$D" 74 73g27 7.4.0-olpcmodern-k74 >/dev/null'
check "landed: tag not in FIRST_CLASS (99) FAILS" \
      '! landed "$D" 99 99 7.4.0-olpcmodern-k99 >/dev/null'
check "landed: module dir without a -k suffix FAILS" \
      '! landed "$D" 74 74 7.4.0-olpcmodern >/dev/null'
check "landed: tag ok but modules are k7310 FAILS" \
      '! landed "$D" 74 7310 7.3.10-olpcmodern-k7310 >/dev/null'

echo "== A-191: one case per flavour (the staging gate is gone)"
# A-191 §1: every mk-v02-sdimage flavour ships two kernels. The regression teeth:
# the old v02chat-only gate must stay removed, and each flavour's image path runs
# through the same want/landed checks -- the common overlay ships FIRST_CLASS="618 74"
# on EVERY flavour, and that constancy is the point (the gate removal is what makes
# it true for v02cy/v02zy too).
GATE='if [ "$FL" = v02chat ]'
check "regression: mk-v02-sdimage.sh carries no flavour gate around the staging block" \
      '! grep -qF "$GATE" "$EXT/scripts/mk-v02-sdimage.sh"'
for F in v02chat v02cy v02zy v02share; do
  fx "f-$F" 74 "618 74"
  check "$F: want gate passes on the common overlay (tag 74 in FIRST_CLASS '618 74')" \
        '[ "$(want "$D")" = 74 ]'
  check "$F: landed postcheck passes (k74 tarball + k74 modules + first-class)" \
        'landed "$D" 74 74 7.4.0-olpcmodern-k74 | grep -q "landed slot OK"'
done

echo "== the real tree"
if [ -f "$EXT/board/xo1/alt-kernel.tag" ]; then
  check "real tree: the tag passes its own FIRST_CLASS gate" \
        '$SH "$C" want >/dev/null'
else
  echo "skip the real-tree checks (no board/xo1/alt-kernel.tag in this checkout)"
fi

rm -rf "$T"
[ $fail = 0 ] && echo PASS || echo FAIL
exit $fail