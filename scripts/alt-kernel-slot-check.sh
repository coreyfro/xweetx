#!/bin/sh
# alt-kernel-slot-check.sh -- A-176 (2026-12-21): the v02chat O-key slot's kernel
# tag has ONE source of truth, board/xo1/alt-kernel.tag, and every image step that
# touches bzalt.xo1 must agree with it AND with FIRST_CLASS (the image's
# etc/xo-kernel.conf). N38's build #2 caught why: mk-v02-sdimage.sh's old default
# tarball was the never-ship display-bug kernel 73d61 (A-173 s2), so a respin that
# forgot ALT_KERNEL_TAR would put 73d61 in the O-key slot while FIRST_CLASS="618 74"
# makes the trial guard reboot an O-key 7.x boot after 15 minutes.
#
# Modes:
#   want                 Read board/xo1/alt-kernel.tag, validate it against
#                        FIRST_CLASS in the rootfs overlay's etc/xo-kernel.conf,
#                        print the tag on stdout. Non-zero = refuse to continue.
#   landed WANT AKTAG REL
#                        Postcheck on what ACTUALLY landed in the image:
#                          WANT  -- the tag the tree demands (from `want`)
#                          AKTAG -- the tarball's tagged kernel name (boot/boot/k<TAG>.xo1)
#                          REL   -- the injected module dir name; it carries bzalt's
#                                   uname -r, whose -k<TAG> suffix is the tag
#                        All three must agree and the tag must be first-class.
#
# EXT defaults to the checkout root (this script's parent dir); ALT_SLOT_EXT
# overrides it (test fixture trees -- the XO_KERNEL_TEST_* pattern of
# test-xo-kernel.sh). Tested by scripts/test-alt-kernel-tag.sh (sh + busybox ash).
set -u
EXT=${ALT_SLOT_EXT:-$(cd "$(dirname "$0")/.." && pwd)}
TAGF=$EXT/board/xo1/alt-kernel.tag
CONFF=$EXT/board/common/rootfs-overlay/etc/xo-kernel.conf
fc() { sed -n 's/^FIRST_CLASS="\([^"]*\)".*/\1/p' "$CONFF" | head -n1; }
in_fc() {
  for x in $(fc); do [ "$x" = "$1" ] && return 0; done
  return 1
}
case ${1:-} in
want)
  [ -f "$TAGF" ] || { echo "alt-kernel-slot-check: missing $TAGF (A-176: the O-key slot's single source of truth)" >&2; exit 1; }
  [ -f "$CONFF" ] || { echo "alt-kernel-slot-check: missing $CONFF" >&2; exit 1; }
  W=$(tr -d ' \t\r\n' < "$TAGF")
  [ -n "$W" ] || { echo "alt-kernel-slot-check: $TAGF is empty" >&2; exit 1; }
  case $W in
    *[!0-9A-Za-z._-]*) echo "alt-kernel-slot-check: bad tag '$W' in $TAGF" >&2; exit 1 ;;
  esac
  in_fc "$W" || { echo "alt-kernel-slot-check: MISMATCH: tag '$W' ($TAGF) is not in FIRST_CLASS \"$(fc)\"" >&2; exit 1; }
  echo "$W"
  ;;
landed)
  [ $# = 4 ] || { echo "usage: alt-kernel-slot-check.sh landed WANT AKTAG REL" >&2; exit 2; }
  [ -f "$CONFF" ] || { echo "alt-kernel-slot-check: missing $CONFF" >&2; exit 1; }
  WANT=$2; AKTAG=$3; REL=$4
  MODTAG=${REL##*-k}
  [ "$MODTAG" != "$REL" ] || { echo "alt-kernel-slot-check: MISMATCH: module dir '$REL' carries no -k<TAG> suffix; cannot prove bzalt's kernel" >&2; exit 1; }
  [ "$MODTAG" = "$WANT" ] || { echo "alt-kernel-slot-check: MISMATCH: bzalt's modules are k$MODTAG but the tree says k$WANT (board/xo1/alt-kernel.tag)" >&2; exit 1; }
  [ "$AKTAG" = "$WANT" ] || { echo "alt-kernel-slot-check: MISMATCH: tarball's tagged kernel is k$AKTAG but the tree says k$WANT (board/xo1/alt-kernel.tag)" >&2; exit 1; }
  in_fc "$WANT" || { echo "alt-kernel-slot-check: MISMATCH: k$WANT is not in FIRST_CLASS \"$(fc)\"" >&2; exit 1; }
  echo "alt-kernel-slot-check: landed slot OK: k$WANT (FIRST_CLASS \"$(fc)\", modules $REL)"
  ;;
*)
  echo "usage: alt-kernel-slot-check.sh want | landed WANT AKTAG REL" >&2
  exit 2
  ;;
esac