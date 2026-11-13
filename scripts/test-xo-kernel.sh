#!/bin/sh
# test-xo-kernel.sh -- exercise board/common/rootfs-overlay/usr/sbin/xo-kernel on a fake boot dir.
# Runs anywhere with a POSIX sh, sha256sum, cp, mv. Exit 0 = PASS.
set -u
EXT=$(cd "$(dirname "$0")/.." && pwd)
X=$EXT/board/common/rootfs-overlay/usr/sbin/xo-kernel
T=$(mktemp -d)
fail=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }

for arch in i586 armv7l; do
  case $arch in i586) e=xo1; act=bzimage.xo1; safe=bzsafe.xo1 ;; armv7l) e=xo4; act=zimage.xo4; safe=zsafe.xo4 ;; esac
  D=$T/$arch; mkdir -p "$D"
  echo olpc > "$D/olpc.fth"
  echo release > "$D/k618.$e"; cp "$D/k618.$e" "$D/$act"; cp "$D/k618.$e" "$D/$safe"
  echo seven > "$D/k73.$e"
  run() { XO_KERNEL_TEST_DIR=$D XO_KERNEL_TEST_ARCH=$arch sh "$X" "$@" 2>&1; }
  echo "== $arch"
  check "list marks 618 active"       '[ "$(run list | grep "^\*" | awk "{print \$2}")" = 618 ]'
  check "current reports 618"         'run current | grep -q "active (next boot): 618"'
  check "use 73 succeeds"             'run use 73 | grep -q "next boot: k73"'
  check "active is now the 73 image"  'cmp -s "$D/$act" "$D/k73.$e"'
  check "safe kernel untouched"       'cmp -s "$D/$safe" "$D/k618.$e"'
  check "no temp file left"           '[ ! -e "$D/new.$e" ]'
  check "list marks 73 active"        '[ "$(run list | grep "^\*" | awk "{print \$2}")" = 73 ]'
  check "unknown tag refused"         '! run use 99 >/dev/null'
  check "bad tag refused"             '! run use "../x" >/dev/null'
  check "long tag refused"            '! run use 12345678 >/dev/null'
  check "use 618 switches back"       'run use 618 >/dev/null && cmp -s "$D/$act" "$D/k618.$e"'
done
check "non-XO arch refused" '! XO_KERNEL_TEST_DIR=$T XO_KERNEL_TEST_ARCH=x86_64 sh "$X" list >/dev/null 2>&1'
rm -rf "$T"
[ $fail = 0 ] && echo PASS || echo FAIL
exit $fail
