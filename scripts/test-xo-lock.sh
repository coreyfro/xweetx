#!/bin/sh
# test-xo-lock.sh [SHELL] -- exercise board/common/rootfs-overlay/usr/sbin/xo-lock (and xo-kernel's use of it) on a
# temporary lock directory. Default SHELL is sh; pass a BusyBox to test under the XO's own ash. Exit 0 = PASS.
set -u
SH=${1:-sh}
EXT=$(cd "$(dirname "$0")/.." && pwd)
O=$EXT/board/common/rootfs-overlay/usr/sbin
T=$(mktemp -d)
fail=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }
# xo-lock is called by name from xo-kernel: put a wrapper that runs it under $SH on the PATH
mkdir -p "$T/bin"; printf '#!/bin/sh\nexec %s %s "$@"\n' "$SH" "$O/xo-lock" > "$T/bin/xo-lock"; chmod +x "$T/bin/xo-lock"
export PATH="$T/bin:$PATH" XO_LOCK_DIR="$T/lockdir"
L() { xo-lock "$@" 2>&1; }

check "free at start"                 '[ -z "$(L holder)" ] && L show | grep -q "^lock: *free"'
check "apps takes it"                 'L take apps sugar test | grep -q "taken by apps"'
check "systems is refused"            '! L take systems kernel-ab >/dev/null && L take systems x | grep -q "held by apps"'
check "holder is apps"                '[ "$(L holder)" = apps ]'
check "apps renews"                   'L take apps again --ttl 30 | grep -q "renewed by apps for 30 min"'
check "show reports reason and expiry" 'L show | grep -q "held by apps: again" && L show | grep -qE "expires in (29|30) min"'
check "systems can't release it"      '! L release systems >/dev/null'
check "apps releases it"              'L release apps | grep -q "released"'
check "free again"                    '[ -z "$(L holder)" ]'
check "an expired lock is free"       'L take apps --ttl 0 >/dev/null && [ -z "$(L holder)" ] && L show | grep -q "expired"'
check "and can be taken over"         'L take systems | grep -q "had expired" && [ "$(L holder)" = systems ]'
check "--force releases another's"    'L release apps --force | grep -q "released (was systems)"'
check "bootid is reported"            '[ -n "$(L bootid)" ] && L show | grep -q "^bootid:"'
check "bad names refused"             '! L take "Apps!" >/dev/null'

# concurrency: 20 simultaneous takers, exactly one wins
rm -rf "$XO_LOCK_DIR"
for i in $(seq 1 20); do ( xo-lock take "a$i" >/dev/null 2>&1 && echo "a$i" >> "$T/winners" ) & done; wait
check "20 racing takers: exactly one wins" '[ "$(wc -l < "$T/winners")" = 1 ] && [ "$(L holder)" = "$(cat "$T/winners")" ]'
rm -rf "$XO_LOCK_DIR"

# xo-kernel honours the lock (fake boot dir as in test-xo-kernel.sh)
D=$T/boot; mkdir -p "$D" "$T/run"; echo olpc > "$D/olpc.fth"
echo a > "$D/k618.xo1"; echo b > "$D/k73.xo1"; cp "$D/k618.xo1" "$D/bzimage.xo1"; cp "$D/k618.xo1" "$D/bzalt.xo1"; printf N > "$T/flag"
XK() { XO_KERNEL_TEST_DIR=$D XO_KERNEL_TEST_ARCH=i586 XO_KERNEL_TEST_FLAG=$T/flag XO_KERNEL_TEST_RUN=$T/run \
       XO_KERNEL_TEST_RUNNING_TAG=618 $SH "$O/xo-kernel" "$@" 2>&1; }
L take apps measuring >/dev/null
check "xo-kernel use refused while apps holds it"  '! XK use 73 >/dev/null && XK use 73 | grep -q "locked by .apps." && cmp -s "$D/bzimage.xo1" "$D/k618.xo1"'
check "xo-kernel try refused too"                  '! XK try 73 >/dev/null && [ "$(cat "$T/flag")" = N ]'
check "status still works"                         'XK status | grep -q "^active:"'
L release apps >/dev/null; L take systems kernel-ab >/dev/null
check "allowed while systems holds it"             'XK use 73 >/dev/null && cmp -s "$D/bzimage.xo1" "$D/k73.xo1" && XK use 618 >/dev/null'
L release systems >/dev/null
check "allowed with the lock free"                 'XK try 73 >/dev/null && [ "$(cat "$T/flag")" = A ] && XK untry >/dev/null'

rm -rf "$T"
[ $fail = 0 ] && echo PASS || echo FAIL
exit $fail
