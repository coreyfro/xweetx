#!/bin/sh
# test-xo-kernel.sh [SHELL] -- exercise board/common/rootfs-overlay/usr/sbin/xo-kernel on a fake boot
# dir, with the firmware's one-shot flag emulated by a one-byte file. Default SHELL is sh; pass a
# BusyBox to test under the XO's own ash. Exit 0 = PASS.
set -u
SH=${1:-sh}
EXT=$(cd "$(dirname "$0")/.." && pwd)
X=$EXT/board/common/rootfs-overlay/usr/sbin/xo-kernel
T=$(mktemp -d)
fail=0
check() { if eval "$2"; then echo "ok   $1"; return 0; else echo "FAIL $1"; fail=1; return 1; fi; }

for arch in i586 armv7l; do
  case $arch in i586) e=xo1; act=bzimage.xo1; alt=bzalt.xo1 ;; armv7l) e=xo4; act=zimage.xo4; alt=zalt.xo4 ;; esac
  D=$T/$arch; R=$T/run-$arch; F=$T/flag-$arch; mkdir -p "$D" "$R"
  echo olpc > "$D/olpc.fth"
  echo release > "$D/k618.$e"; cp "$D/k618.$e" "$D/$act"; cp "$D/k618.$e" "$D/$alt"
  echo seven > "$D/k73.$e"; echo eight > "$D/k74.$e"
  printf N > "$F"
  RT=618
  # XO_KERNEL_TEST_DIAG keeps the guard's diagnostics in $T: by default they'd go to /boot, which on the
  # Pi build host is its firmware partition.
  # TRIAL_TIMEOUT=2: the guard's background timers end within seconds instead of outliving the test by 15 min.
  run() { TRIAL_TIMEOUT=2 XO_KERNEL_TEST_DIR=$D XO_KERNEL_TEST_ARCH=$arch XO_KERNEL_TEST_FLAG=$F XO_KERNEL_TEST_RUN=$R XO_KERNEL_TEST_DIAG=$T/diag-$arch.log \
          XO_KERNEL_TEST_ARM=$T/arm-$arch XO_KERNEL_TEST_RUNNING_TAG=$RT XO_KERNEL_TEST_REBOOT="touch $R/rebooted" $SH "$X" "$@" 2>&1; }
  echo "== $arch"
  check "list: 618 active and alternate"   '[ "$(run list | grep "^\*a" | awk "{print \$2}")" = 618 ]'
  check "status: trial not armed"          'run status | grep -q "trial: *not armed"'
  check "try 73 arms the flag"             'run try 73 | grep -q "armed" && [ "$(cat "$F")" = A ]'
  check "alternate slot holds 73"          'cmp -s "$D/$alt" "$D/k73.$e"'
  check "active slot untouched by try"     'cmp -s "$D/$act" "$D/k618.$e"'
  check "status says ARMED"                'run status | grep -q ARMED'
  check "tidy leaves an armed trial alone" 'run tidy >/dev/null && cmp -s "$D/$alt" "$D/k73.$e"'
  # firmware consumes the flag at boot (writes N); the trial kernel 73 is running
  printf N > "$F"; RT=73
  check "tidy after the trial: alt back to 618" 'run tidy | grep -q restored && cmp -s "$D/$alt" "$D/k618.$e"'
  check "guard on a trial boot starts a timer" 'XO_TT=1 run guard | grep -q "trial boot of k73"'
  check "untry clears flag, restores alt"  'run try 74 >/dev/null && run untry >/dev/null && [ "$(cat "$F")" = N ] && cmp -s "$D/$alt" "$D/k618.$e"'
  check "ok writes the confirmation"       'run ok >/dev/null && [ -e "$R/xo-trial-ok" ]'
  RT=618
  check "guard on a normal boot: no timer" '[ -z "$(run guard)" ]'
  check "use 73 changes the active kernel" 'run use 73 >/dev/null && cmp -s "$D/$act" "$D/k73.$e"'
  RT=73
  check "guard: running the active kernel is not a trial" '[ -z "$(run guard)" ]'
  RT=618
  check "guard: O-key rescue into release is left alone" '[ -z "$(run guard)" ]'
  check "use 618 switches back"            'run use 618 >/dev/null && cmp -s "$D/$act" "$D/k618.$e"'
  check "no temp file left"                '[ ! -e "$D/new.$e" ]'
  check "unknown tag refused"              '! run try 99 >/dev/null'
  check "bad tag refused"                  '! run use "../x" >/dev/null'
  check "long tag refused"                 '! run try 12345678 >/dev/null'
done

# the guard really reboots when nobody confirms (1-second timeout via a test conf)
D=$T/i586; R=$T/run-i586; F=$T/flag-i586; rm -f "$R/rebooted" "$R/xo-trial-ok"
mkdir -p "$T/etc"; printf 'TRIAL_TIMEOUT=1\n' > "$T/etc/xo-kernel.conf"
sed "s|/etc/xo-kernel.conf|$T/etc/xo-kernel.conf|g" "$X" > "$T/xo-kernel-fast"
XO_KERNEL_TEST_DIR=$D XO_KERNEL_TEST_ARCH=i586 XO_KERNEL_TEST_FLAG=$F XO_KERNEL_TEST_RUN=$R \
  XO_KERNEL_TEST_ARM=$T/arm-fast XO_KERNEL_TEST_RUNNING_TAG=73 XO_KERNEL_TEST_DIAG=$T/diag.log XO_KERNEL_TEST_REBOOT="touch $R/rebooted" $SH "$T/xo-kernel-fast" guard >/dev/null 2>&1
sleep 3
check "guard reboots an unconfirmed trial" '[ -e "$R/rebooted" ]'
check "unconfirmed trial leaves diagnostics" 'grep -q "not confirmed" "$T/diag.log" && grep -q "^--- dmesg" "$T/diag.log"'
rm -f "$R/rebooted"; touch "$R/xo-trial-ok"
XO_KERNEL_TEST_DIR=$D XO_KERNEL_TEST_ARCH=i586 XO_KERNEL_TEST_FLAG=$F XO_KERNEL_TEST_RUN=$R \
  XO_KERNEL_TEST_ARM=$T/arm-fast XO_KERNEL_TEST_RUNNING_TAG=73 XO_KERNEL_TEST_DIAG=$T/diag.log XO_KERNEL_TEST_REBOOT="touch $R/rebooted" $SH "$T/xo-kernel-fast" guard >/dev/null 2>&1
( sleep 0.5; touch "$R/xo-trial-ok" ) &
sleep 3
check "guard spares a confirmed trial" '[ ! -e "$R/rebooted" ]'

# A-127/N31: FIRST_CLASS -- the v0.1 image ships two tested kernels (6.18 + the 7.x stable).
# Outside a trial the alternate slot holds the one that is NOT active (the O-key rescue reaches
# it whichever kernel is active), and the guard never mistakes a first-class boot for a trial.
mkdir -p "$T/etc"; printf 'FIRST_CLASS="618 73"\nTRIAL_TIMEOUT=2\n' > "$T/etc/xo-kernel-fc.conf"
sed "s|/etc/xo-kernel.conf|$T/etc/xo-kernel-fc.conf|g" "$X" > "$T/xo-kernel-fc"
D=$T/i586; F=$T/flag-i586; R=$T/run-i586
RTFC=618
fcrun() { XO_KERNEL_TEST_DIR=$D XO_KERNEL_TEST_ARCH=i586 XO_KERNEL_TEST_FLAG=$F XO_KERNEL_TEST_RUN=$R \
            XO_KERNEL_TEST_ARM=$T/arm-fc XO_KERNEL_TEST_DIAG=$T/diag-fc.log XO_KERNEL_TEST_REBOOT="touch $R/rebooted-fc" \
            XO_KERNEL_TEST_RUNNING_TAG=$RTFC $SH "$T/xo-kernel-fc" "$@" 2>&1; }
echo "== first-class (A-127)"
check "fc tidy: alt restored to the other first-class (73)" \
      'cp "$D/k618.xo1" "$D/bzalt.xo1" && fcrun tidy | grep -q restored && cmp -s "$D/bzalt.xo1" "$D/k73.xo1"'
check "fc tidy: idempotent once correct" '[ -z "$(fcrun tidy)" ]'
check "fc use 73 flips the O-key target to 618 (rescue path)" \
      'fcrun use 73 >/dev/null && cp "$D/k73.xo1" "$D/bzalt.xo1" && fcrun tidy | grep -q restored && cmp -s "$D/bzalt.xo1" "$D/k618.xo1" && fcrun use 618 >/dev/null'
RTFC=73
check "fc guard: O-key boot of first-class 73 is spared" '[ -z "$(fcrun guard)" ]'
RTFC=74
check "fc guard: a non-first-class trial still arms" 'fcrun guard | grep -q "trial boot of k74"; touch "$R/xo-trial-ok"'
RTFC=618
check "fc untry restores the other first-class (73), not the release" \
      'fcrun try 74 >/dev/null && fcrun untry >/dev/null && [ "$(cat "$F")" = N ] && cmp -s "$D/bzalt.xo1" "$D/k73.xo1"'
rm -f "$R/xo-trial-ok" "$R/rebooted-fc"

# D64/A-140: K19 dry run -- the v0.1 card's REAL tags (618 active, 73d61 first-class
# alternate) under the shipped /etc/xo-kernel.conf values, in kernel-ab.sh's exact call
# order for "kernel-ab.sh <xo> xo1 618 73d61": try -> the firmware consumes the flag ->
# tidy -> guard spares the first-class trial -> ok -> the return reboot lands on 618.
# The end state must be: 618 default, alt slot 73d61, flag N, nothing armed.
mkdir -p "$T/etc"; printf 'RELEASE_TAG=618\nTRIAL_TIMEOUT=2\nFIRST_CLASS="618 73d61"\n' > "$T/etc/xo-kernel-k19.conf"
sed "s|/etc/xo-kernel.conf|$T/etc/xo-kernel-k19.conf|g" "$X" > "$T/xo-kernel-k19"
D=$T/i586; F=$T/flag-i586; R=$T/run-i586
# mk-v02-sdimage.sh leaves the card's boot tree as bzimage=k618, bzalt=k73d61 plus the
# tagged copies; the fixture stands DISTINCT contents in for the two real kernels so the
# hash-based tag_of() cannot confuse them.
echo seven-d61 > "$D/k73d61.xo1"
cp "$D/k618.xo1" "$D/bzimage.xo1"; cp "$D/k73d61.xo1" "$D/bzalt.xo1"
printf N > "$F"; rm -f "$R/xo-trial-ok" "$R/rebooted-k19" "$T/diag-k19.log"
RTK=618
k19run() { XO_KERNEL_TEST_DIR=$D XO_KERNEL_TEST_ARCH=i586 XO_KERNEL_TEST_FLAG=$F XO_KERNEL_TEST_RUN=$R \
            XO_KERNEL_TEST_ARM=$T/arm-k19 XO_KERNEL_TEST_DIAG=$T/diag-k19.log XO_KERNEL_TEST_REBOOT="touch $R/rebooted-k19" \
            XO_KERNEL_TEST_RUNNING_TAG=$RTK $SH "$T/xo-kernel-k19" "$@" 2>&1; }
echo "== K19 dry run (D64/A-140: real tags, kernel-ab order)"
check "k19 try 73d61 arms; the alt slot already holds it (idempotent copy)" \
      'k19run try 73d61 | grep -q armed && [ "$(cat "$F")" = A ] && cmp -s "$D/bzalt.xo1" "$D/k73d61.xo1" && cmp -s "$D/bzimage.xo1" "$D/k618.xo1"'
check "k19 status says ARMED while the trial is set" 'k19run status | grep -q ARMED'
# the firmware (OFW security.fth set-alternate) boots the alternate slot once and writes N back
printf N > "$F"; RTK=73d61
check "k19 boot tidy is silent: alt is already the other first-class" \
      '[ -z "$(k19run tidy)" ] && cmp -s "$D/bzalt.xo1" "$D/k73d61.xo1"'
check "k19 guard spares the first-class trial: no timer output" '[ -z "$(k19run guard)" ]'
sleep 3   # TRIAL_TIMEOUT=2 has passed: a spared trial must not reboot or snapshot itself
check "k19 no auto-reboot and no diagnostics for a spared first-class trial" \
      '[ ! -e "$R/rebooted-k19" ] && [ ! -e "$T/diag-k19.log" ]'
check "k19 ok is a harmless no-op here (nothing armed to hold off)" \
      'k19run ok >/dev/null && [ -e "$R/xo-trial-ok" ]'
# kernel-ab.sh reboots back to the active kernel when running != active; the flag is already
# N (the firmware consumed it), so the plain reboot lands on the active slot: 618.
RTK=618
check "k19 the return boot (618) runs tidy + guard silently" \
      '[ -z "$(k19run tidy)" ] && [ -z "$(k19run guard)" ]'
check "k19 end state: 618 default, alt 73d61, flag N, nothing armed" \
      'cmp -s "$D/bzimage.xo1" "$D/k618.xo1" && cmp -s "$D/bzalt.xo1" "$D/k73d61.xo1" && [ "$(cat "$F")" = N ] && ! k19run status | grep -q ARMED'
check "k19 the closing xo-kernel use 618 verifies clean (identical bytes reinstalled)" \
      'k19run use 618 >/dev/null && cmp -s "$D/bzimage.xo1" "$D/k618.xo1" && [ "$(cat "$F")" = N ]'
check "k19 untry cancels a 73d61 trial and keeps 73d61 in the alt slot" \
      'k19run try 73d61 >/dev/null && k19run untry >/dev/null && [ "$(cat "$F")" = N ] && cmp -s "$D/bzalt.xo1" "$D/k73d61.xo1"'
check "k19 try refuses with the tagged copy missing (kernel-ab SKIPs such a tag); flag untouched" \
      'mv "$D/k73d61.xo1" "$D/k73d61.xo1.hold" && ! k19run try 73d61 >/dev/null && [ "$(cat "$F")" = N ] && mv "$D/k73d61.xo1.hold" "$D/k73d61.xo1"'
rm -f "$R/xo-trial-ok" "$R/rebooted-k19"

# D66/A-142: the v0.2 candidate -- a trial guard that arms on a marker written by `try`, so a
# FIRST-CLASS trial that boots but becomes unreachable is still rebooted back to the active
# kernel, while an O-key boot (no marker) is never rescued. The change is STAGED in
# patches/ask/ (no build references it; A-110 freeze), so this section applies the patch to a
# scratch copy of the overlay and exercises THAT script -- the v0.1 cases above keep testing
# the shipped overlay. Real K19 tags (618 active, 73d61 first-class alternate), kernel-ab
# call order. If the patch is ever enabled in the overlay (post-R1), the same cases run
# against the overlay directly.
PATCH_D66="$EXT/patches/ask/xo-kernel-d66-v02-trial-guard-arm-marker.patch"
D=$T/i586; F=$T/flag-i586; R=$T/run-i586; A2=$T/arm-k19v2
rm -f "$R/xo-trial-ok" "$R/rebooted-k19v2" "$T/diag-k19v2.log" "$A2" "$T/out-d66"
cp "$D/k618.xo1" "$D/bzimage.xo1"; cp "$D/k73d61.xo1" "$D/bzalt.xo1"; printf N > "$F"
mkdir -p "$T/etc"; printf 'RELEASE_TAG=618\nTRIAL_TIMEOUT=2\nFIRST_CLASS="618 73d61"\n' > "$T/etc/xo-kernel-k19v2.conf"
check "d66: the ask patch exists" '[ -f "$PATCH_D66" ]'
X2=""
if grep -q "XO_KERNEL_TEST_ARM" "$X"; then
  X2="$X"   # the patch is already enabled in the overlay (post-R1): exercise it directly
else
  mkdir -p "$T/v02/board/common/rootfs-overlay/usr/sbin"
  cp "$X" "$T/v02/board/common/rootfs-overlay/usr/sbin/xo-kernel"
  check "d66: the ask patch applies cleanly to the v0.1 overlay" \
        'patch -p1 -d "$T/v02" < "$PATCH_D66" >/dev/null 2>&1' && X2="$T/v02/board/common/rootfs-overlay/usr/sbin/xo-kernel"
fi
if [ -n "$X2" ]; then
sed "s|/etc/xo-kernel.conf|$T/etc/xo-kernel-k19v2.conf|g" "$X2" > "$T/xo-kernel-k19v2"
RTV=618
v2run() { XO_KERNEL_TEST_DIR=$D XO_KERNEL_TEST_ARCH=i586 XO_KERNEL_TEST_FLAG=$F XO_KERNEL_TEST_RUN=$R \
            XO_KERNEL_TEST_ARM=$A2 XO_KERNEL_TEST_DIAG=$T/diag-k19v2.log XO_KERNEL_TEST_REBOOT="touch $R/rebooted-k19v2" \
            XO_KERNEL_TEST_RUNNING_TAG=$RTV $SH "$T/xo-kernel-k19v2" "$@" 2>&1; }
echo "== D66 v0.2 (try-marker guard; real K19 tags 618/73d61)"
check "d66 try 73d61 arms the flag and writes the marker (tag + epoch)" \
      'v2run try 73d61 | grep -q armed && [ "$(cat "$F")" = A ] && [ -f "$A2" ] && read -r mt epoch < "$A2" && [ "$mt" = 73d61 ] && [ -n "${epoch:-}" ]'
check "d66 status names the pending marker" 'v2run status | grep -q "arm marker"'
check "d66 untry removes the marker with the flag" \
      'v2run untry >/dev/null && [ ! -f "$A2" ] && [ "$(cat "$F")" = N ] && cmp -s "$D/bzalt.xo1" "$D/k73d61.xo1"'
# the firmware boots the alternate slot once and writes N back; the trial kernel 73d61 IS first-class
printf N > "$F"; RTV=73d61
check "d66 try re-arms; the trial boot consumes the marker and ARMS the guard (v0.1 spared it)" \
      'v2run try 73d61 >/dev/null && printf N > "$F" && v2run guard | grep -q "trial boot of k73d61" && [ ! -f "$A2" ]'
sleep 3   # TRIAL_TIMEOUT=2 passes with nobody confirming: the watchdog must fire
check "d66 an unreachable first-class trial IS rebooted back to the active kernel" \
      '[ -e "$R/rebooted-k19v2" ] && [ "$(cat "$F")" = N ] && cmp -s "$D/bzimage.xo1" "$D/k618.xo1" && grep -q "not confirmed" "$T/diag-k19v2.log"'
rm -f "$R/rebooted-k19v2" "$R/xo-trial-ok" "$T/diag-k19v2.log"
RTV=73d61
check "d66 ok still holds off the marker-armed guard" \
      'v2run try 73d61 >/dev/null && printf N > "$F" && v2run guard >/dev/null; ( sleep 0.5; touch "$R/xo-trial-ok" ) & sleep 3; [ ! -e "$R/rebooted-k19v2" ]'
rm -f "$R/rebooted-k19v2" "$R/xo-trial-ok" "$T/diag-k19v2.log"   # the armed guard's early snapshot must not leak into the next case
check "d66 an O-key boot of first-class 73d61 (no marker) is NEVER rescued" \
      'rm -f "$A2"; [ -z "$(v2run guard)" ] && sleep 3 && [ ! -e "$R/rebooted-k19v2" ] && [ ! -e "$T/diag-k19v2.log" ]'
printf '618 1700000000\n' > "$A2"
check "d66 a stale marker (tag mismatch: the trial panicked pre-guard) is dropped, nothing armed" \
      'v2run guard > "$T/out-d66" 2>&1; grep -q "stale trial marker" "$T/out-d66" && ! grep -q "trial boot of" "$T/out-d66" && [ ! -f "$A2" ]'
sleep 2
check "d66 no reboot from the stale-marker boot" '[ ! -e "$R/rebooted-k19v2" ]'
rm -f "$R/rebooted-k19v2" "$R/xo-trial-ok" "$T/diag-k19v2.log"
RTV=618
check "d66 try of the ACTIVE kernel: marker consumed, no guard (nothing to revert to)" \
      'v2run try 618 >/dev/null && printf N > "$F" && v2run guard > "$T/out-d66" 2>&1; grep -q "nothing to revert to" "$T/out-d66" && [ ! -f "$A2" ]'
sleep 2
check "d66 the active-kernel trial does not reboot" '[ ! -e "$R/rebooted-k19v2" ]'
check "d66 untry afterwards restores the alt slot to 73d61" \
      'v2run untry >/dev/null && [ "$(cat "$F")" = N ] && cmp -s "$D/bzalt.xo1" "$D/k73d61.xo1"'
check "d66 end state: 618 default, alt 73d61, flag N, no marker, status not ARMED" \
      'cmp -s "$D/bzimage.xo1" "$D/k618.xo1" && cmp -s "$D/bzalt.xo1" "$D/k73d61.xo1" && [ "$(cat "$F")" = N ] && [ ! -f "$A2" ] && ! v2run status | grep -q ARMED'
rm -f "$R/rebooted-k19v2" "$R/xo-trial-ok" "$A2" "$T/diag-k19v2.log" "$T/out-d66"
else
  check "d66: nothing to exercise (the patch did not apply and the overlay lacks the feature)" 'false'
fi

# a kernel without /dev/port: flag reads as "not armed", nothing is created, try refuses
D=$T/i586; NP=$T/no-such-port
check "no /dev/port: status works, nothing created" 'XO_KERNEL_TEST_DIR=$D XO_KERNEL_TEST_ARCH=i586 XO_KERNEL_TEST_PORT=$NP XO_KERNEL_TEST_ARM=$T/arm-np XO_KERNEL_TEST_RUNNING_TAG=618 $SH "$X" status 2>&1 | grep -q "not armed" && [ ! -e "$NP" ]'
check "no /dev/port: try refuses"                'XO_KERNEL_TEST_DIR=$D XO_KERNEL_TEST_ARCH=i586 XO_KERNEL_TEST_PORT=$NP XO_KERNEL_TEST_ARM=$T/arm-np $SH "$X" try 73 2>&1 | grep -q "lacks CONFIG_DEVPORT" && [ ! -e "$NP" ] && [ ! -e "$T/arm-np" ]'
check "no /dev/port: tidy creates nothing"       'XO_KERNEL_TEST_DIR=$D XO_KERNEL_TEST_ARCH=i586 XO_KERNEL_TEST_PORT=$NP XO_KERNEL_TEST_ARM=$T/arm-np $SH "$X" tidy >/dev/null 2>&1; [ ! -e "$NP" ]'
# the firmware booted a USB stick / NAND, not the card on /boot: report it, refuse use/try
D=$T/i586; F=$T/flag-i586; BP=$T/bootpath
x1() { XO_KERNEL_TEST_DIR=$D XO_KERNEL_TEST_ARCH=i586 XO_KERNEL_TEST_FLAG=$F XO_KERNEL_TEST_RUN=$T/run-i586 \
       XO_KERNEL_TEST_ARM=$T/arm-bp XO_KERNEL_TEST_RUNNING_TAG=618 XO_KERNEL_TEST_BOOTPATH=$BP $SH "$X" "$@" 2>&1; }
printf '/pci/usb@f,5/disk@1:\\boot\\olpc.fth\000' > "$BP"; cp "$D/k618.xo1" "$D/bzimage.xo1"
cp "$D/bzimage.xo1" "$T/act-before"
check "stick boot: status names the device"  'x1 status | grep -q "booted from /pci/usb@f,5/disk@1:" && x1 status | grep -q WARNING'
check "stick boot: use refused, card untouched" '! x1 use 73 >/dev/null && cmp -s "$D/bzimage.xo1" "$T/act-before"'
check "stick boot: try refused, flag untouched" 'x1 try 73 | grep -q "not the card" && [ "$(cat "$F")" = N ]'
printf '/pci/nandflash@c:\\boot\\olpc.fth\000' > "$BP"
check "NAND boot: use refused"                '! x1 use 73 >/dev/null'
printf '/pci/sd@c,1/disk@1:\\boot\\olpc.fth\000' > "$BP"
check "card boot: no warning, use works"      '! x1 status | grep -q WARNING && x1 use 73 >/dev/null && cmp -s "$D/bzimage.xo1" "$D/k73.xo1" && x1 use 618 >/dev/null'
rm -f "$BP"
check "no bootpath (XO-4): unknown, allowed"  'x1 status | grep -q "booted from (unknown)" && x1 use 618 >/dev/null'
check "non-XO arch refused" '! XO_KERNEL_TEST_DIR=$T XO_KERNEL_TEST_ARCH=x86_64 $SH "$X" list >/dev/null 2>&1'
sleep 3   # let the guards' 2-second timers finish before their files go
rm -rf "$T"
[ $fail = 0 ] && echo PASS || echo FAIL
exit $fail
