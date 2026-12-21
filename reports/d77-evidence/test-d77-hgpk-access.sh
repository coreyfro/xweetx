#!/bin/sh
# D77 fake-tree test suite (row D77 / A-166 §6 / K26 F3+F5).
# Drives the staged S13hgpk-access and xo-hgpk-access against a synthetic
# sysfs tree through the XO_SYSFS override (the S12dcon-access convention) --
# no hardware needed. The bug shape is root:root 0644 files and the fix runs
# as root (udevd does on the target), so setup and the runs use sudo; on the
# Pi the fake trees live under $TMPDIR (scratch, pruned after 24 h).
#
# Usage: sh test-d77-hgpk-access.sh <staging-dir>
#   <staging-dir> holds board/common/rootfs-overlay/... -- the staged files
#   of patches/ask/d77-hgpk-mode-session-write-access.patch.
set -u
STAGE=${1:?usage: $0 <staging-dir>}
OV="$STAGE/board/common/rootfs-overlay"
HELPER="$OV/usr/sbin/xo-hgpk-access"
S13="$OV/etc/init.d/S13hgpk-access"
RULE="$OV/etc/udev/rules.d/99-xo-hgpk-access.rules"
PASS=*** FAIL=0
ok()  { PASS=*** echo "ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "FAIL - $1"; }
# "user:group mode" of a file, as root (the shape matters, not the reader)
st() { sudo stat -c "%U:%G %a" "$1" 2>/dev/null; }

# A tree shaped like the bug: serio0+serio1 have hgpk_mode (root:root 0644),
# serio2 has no hgpk_mode (a serio device without the knob), plus a dcon
# decoy that must never be touched by this change.
mkTree() {
    T=$(mktemp -d "${TMPDIR:-/tmp}/d77-fake-sysfs.XXXXXX") || return 1
    mkdir -p "$T/devices/platform/i8042/serio0" \
             "$T/devices/platform/i8042/serio1" \
             "$T/devices/platform/i8042/serio2" \
             "$T/devices/platform/dcon" || return 1
    sudo sh -c "printf 'Mouse\n'       > '$T/devices/platform/i8042/serio0/hgpk_mode'
printf 'GlideSensor\n' > '$T/devices/platform/i8042/serio1/hgpk_mode'
printf 'on\n'          > '$T/devices/platform/i8042/serio2/powered'
printf '0\n'           > '$T/devices/platform/dcon/freeze'" || return 1
    sudo chown root:root "$T/devices/platform/i8042/serio0/hgpk_mode" \
                         "$T/devices/platform/i8042/serio1/hgpk_mode" \
                         "$T/devices/platform/i8042/serio2/powered" \
                         "$T/devices/platform/dcon/freeze" || return 1
    sudo chmod 644 "$T/devices/platform/i8042/serio0/hgpk_mode" \
                   "$T/devices/platform/i8042/serio1/hgpk_mode" \
                   "$T/devices/platform/i8042/serio2/powered" \
                   "$T/devices/platform/dcon/freeze" || return 1
    return 0
}
# expected end state after a successful apply
checkTree() { # $1=tree $2=label
    a=$(st "$1/devices/platform/i8042/serio0/hgpk_mode")
    b=$(st "$1/devices/platform/i8042/serio1/hgpk_mode")
    c=$(st "$1/devices/platform/i8042/serio2/powered")
    d=$(st "$1/devices/platform/dcon/freeze")
    [ "$a" = "root:video 664" ] && ok "$2: serio0/hgpk_mode -> root:video 664" \
        || bad "$2: serio0/hgpk_mode is '$a', want root:video 664"
    [ "$b" = "root:video 664" ] && ok "$2: serio1/hgpk_mode -> root:video 664" \
        || bad "$2: serio1/hgpk_mode is '$b', want root:video 664"
    [ "$c" = "root:root 644" ] && ok "$2: serio2/powered untouched (no hgpk_mode)" \
        || bad "$2: serio2/powered is '$c', want root:root 644"
    [ "$d" = "root:root 644" ] && ok "$2: dcon/freeze untouched (S12's job)" \
        || bad "$2: dcon/freeze is '$d', want root:root 644"
}

echo "== D77 fake-tree suite: $(date -u +%FT%TZ) on $(uname -sr)"
echo "staging: $STAGE"
[ -f "$HELPER" ] && [ -f "$S13" ] && [ -f "$RULE" ] \
    && ok "all three staged files present" || { echo "FAIL - staged files missing"; exit 1; }

# T1 start state IS the bug shape (else the test proves nothing)
mkTree || { echo "FAIL - cannot build fake tree"; exit 1; }
[ "$(st "$T/devices/platform/i8042/serio0/hgpk_mode")" = "root:root 644" ] \
    && ok "T1 start state: hgpk_mode root:root 644 (the K26 F3 shape)" \
    || bad "T1 start state unexpected"

# T2 boot path: S13 start applies group-write
sudo XO_SYSFS="$T" sh "$S13" start; rc=$?
[ "$rc" = 0 ] && ok "T2 S13 start rc=0" || bad "T2 S13 start rc=$rc"
checkTree "$T" "T2"

# T3 idempotent: second run changes nothing, still rc=0
sudo XO_SYSFS="$T" sh "$S13" start; rc=$?
[ "$rc" = 0 ] && ok "T3 rerun rc=0" || bad "T3 rerun rc=$rc"
checkTree "$T" "T3"

# T4 the udev path: helper alone (this is what the rule RUN+s)
sudo XO_SYSFS="$T" "$HELPER"; rc=$?
[ "$rc" = 0 ] && ok "T4 helper direct rc=0" || bad "T4 helper direct rc=$rc"
checkTree "$T" "T4"

# T5 rebind simulation (K26 F5): file comes back root:root 644; helper
# re-applies -- this is the runtime case S13 cannot cover. Reset ownership +
# mode + content in place (a rebind recreates the file with the driver's
# defaults; same end state, no rm needed).
sudo sh -c "printf 'GlideSensor\n' > '$T/devices/platform/i8042/serio1/hgpk_mode'"
sudo chown root:root "$T/devices/platform/i8042/serio1/hgpk_mode"
sudo chmod 644 "$T/devices/platform/i8042/serio1/hgpk_mode"
[ "$(st "$T/devices/platform/i8042/serio1/hgpk_mode")" = "root:root 644" ] \
    && ok "T5 rebind: file recreated root:root 644" || bad "T5 rebind setup failed"
sudo XO_SYSFS="$T" "$HELPER"; rc=$?
[ "$rc" = 0 ] && ok "T5 helper after rebind rc=0" || bad "T5 helper after rebind rc=$rc"
[ "$(st "$T/devices/platform/i8042/serio1/hgpk_mode")" = "root:video 664" ] \
    && ok "T5 rebind: access re-applied" || bad "T5 rebind: not re-applied"

# T6 no hgpk_mode anywhere: silent no-op (the rule fires on every serio event)
T6=$(mktemp -d "${TMPDIR:-/tmp}/d77-fake-empty.XXXXXX")
mkdir -p "$T6/devices/platform/i8042/serio0"
sudo sh -c "XO_SYSFS='$T6' '$HELPER'" 2>"$T6/err.txt"; rc=$?
[ "$rc" = 0 ] && [ ! -s "$T6/err.txt" ] \
    && ok "T6 empty tree: rc=0, silent" || bad "T6 empty tree: rc=$rc, stderr=$(cat "$T6/err.txt" 2>/dev/null)"

# T7 stop/no-arg are no-ops and never destructive
sudo XO_SYSFS="$T" sh "$S13" stop; rc=$?
[ "$rc" = 0 ] && ok "T7 S13 stop rc=0" || bad "T7 S13 stop rc=$rc"
sudo XO_SYSFS="$T" sh "$S13"; rc=$?
[ "$rc" = 0 ] && ok "T7 S13 no-arg rc=0" || bad "T7 S13 no-arg rc=$rc"
checkTree "$T" "T7"

# T8 busybox ash portability (the image's BusyBox is v1.37.0, same as the Pi's)
if command -v busybox >/dev/null 2>&1; then
    mkTree || bad "T8 cannot build tree"
    sudo XO_SYSFS="$T" busybox ash "$S13" start; rc=$?
    [ "$rc" = 0 ] && ok "T8 busybox ash S13 rc=0" || bad "T8 busybox ash S13 rc=$rc"
    checkTree "$T" "T8"
    sudo XO_SYSFS="$T" busybox ash "$HELPER"; rc=$?
    [ "$rc" = 0 ] && ok "T8 busybox ash helper rc=0" || bad "T8 busybox ash helper rc=$rc"
else
    echo "skip - T8 busybox not present"
fi

# T9 dash portability (a second strict POSIX shell)
if command -v dash >/dev/null 2>&1; then
    mkTree || bad "T9 cannot build tree"
    sudo XO_SYSFS="$T" dash "$S13" start; rc=$?
    [ "$rc" = 0 ] && ok "T9 dash S13 rc=0" || bad "T9 dash S13 rc=$rc"
    checkTree "$T" "T9"
else
    echo "skip - T9 dash not present"
fi

# T10 S13 and the helper stay in sync: same fresh tree, same end state
mkTree || bad "T10 cannot build tree A"
A=$T
sudo XO_SYSFS="$A" sh "$S13" start
mkTree || bad "T10 cannot build tree B"
B=$T
sudo XO_SYSFS="$B" "$HELPER"
sa=$(cd "$A" && sudo find devices -type f | sort | xargs sudo stat -c "%n %U:%G %a")
sb=$(cd "$B" && sudo find devices -type f | sort | xargs sudo stat -c "%n %U:%G %a")
[ "$sa" = "$sb" ] && ok "T10 S13 == helper end state (in sync)" \
    || bad "T10 state drift between S13 and helper"

# T11 the rule file says what the report says it says
grep -q 'SUBSYSTEM=="serio"' "$RULE" && grep -q 'ACTION=="add|change|move|bind"' "$RULE" \
    && grep -q 'RUN+="/usr/sbin/xo-hgpk-access"' "$RULE" \
    && ok "T11 rule: serio add|change|move|bind -> RUN+ helper" \
    || bad "T11 rule content unexpected"

echo
echo "fake trees left under ${TMPDIR:-/tmp} (d77-fake-*), pruned with scratch"
echo "RESULT: PASS=*** FAIL=$FAIL"
[ "$FAIL" -eq 0 ]