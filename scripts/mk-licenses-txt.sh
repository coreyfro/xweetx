#!/bin/sh
# mk-licenses-txt.sh -- generate the LICENSES.txt that rides the boot
# partition (A-205, N37 v0.1 respin).
#
# usage: mk-licenses-txt.sh <legal-info-dir> <out-file> <image-label> [tree-ref]
#
# Inputs:
#   <legal-info-dir>  output/<o>/legal-info from `make O=<o> -s legal-info`
#                     (manifest.csv required; licenses/ carries LICENCE.Marvell)
#   vendored          board/common/licenses/LICENCE.OLPC -- the Wi-Fi firmware
#                     licence that legal-info does NOT capture. Upstream WHENCE
#                     (linux-firmware 20251011): libertas/usb8388_olpc.bin and
#                     lbtf_usb.bin are "Redistributable. See LICENCE.OLPC for
#                     details", available from dev.laptop.org/pub/firmware/libertas.
#
# Output sections:
#   1. header (image label, generation time, source-tree ref)
#   2. target-package table: PACKAGE / VERSION / LICENSE from manifest.csv
#   3. firmware licences: LICENCE.Marvell (from legal-info) + LICENCE.OLPC
#      (vendored), with the covered blobs and upstream URLs
#   4. source-availability statement (A-205 wording)
set -eu

LI=${1:?usage: mk-licenses-txt.sh <legal-info-dir> <out-file> <image-label> [tree-ref]}
OUT=${2:?usage: mk-licenses-txt.sh <legal-info-dir> <out-file> <image-label> [tree-ref]}
LABEL=${3:?usage: mk-licenses-txt.sh <legal-info-dir> <out-file> <image-label> [tree-ref]}
REF=${4:-unknown}

HERE=$(cd "$(dirname "$0")/.." && pwd)            # repo root (script lives in scripts/)
OLPC_LICENSE="$HERE/board/common/licenses/LICENCE.OLPC"
MAN="$LI/manifest.csv"
[ -f "$MAN" ] || { echo "mk-licenses-txt: no $MAN -- run 'make legal-info' first" >&2; exit 1; }
[ -f "$OLPC_LICENSE" ] || { echo "mk-licenses-txt: missing vendored $OLPC_LICENSE" >&2; exit 1; }

MARVELL_LICENSE=$(find "$LI/licenses" -name LICENCE.Marvell 2>/dev/null | head -1)
NPKG=$(tail -n +2 "$MAN" | wc -l | tr -d ' ')

{
    echo "LICENSES.txt -- $LABEL"
    echo "==============================================================================="
    echo "Generated $(date -u '+%Y-%m-%d %H:%M UTC') by scripts/mk-licenses-txt.sh"
    echo "from the build's legal-info manifest ($NPKG target packages)."
    echo "Source tree: $REF"
    echo
    echo "1. PACKAGES (target)"
    echo "-------------------------------------------------------------------------------"
    echo "  Package                            Version        License(s)"
    tail -n +2 "$MAN" | awk -F'","' '{
        pkg=$1; sub(/^"/, "", pkg);
        ver=$2; lic=$3; sub(/"$/, "", lic);
        printf "  %-34s %-14s %s\n", pkg, ver, lic
    }'
    echo
    echo "2. WI-FI FIRMWARE LICENCES (Marvell 88W8388 / OLPC)"
    echo "-------------------------------------------------------------------------------"
    echo "Blobs shipped by this image (linux-firmware package, WHENCE driver section"
    echo "'libertas -- Marvell Libertas 802.11b/g cards, OLPC firmware'):"
    echo "  libertas/usb8388_olpc.bin  v5.110.22.p23  (Wi-Fi, BR2_PACKAGE_LINUX_FIRMWARE_LIBERTAS_USB8388_OLPC)"
    echo "  lbtf_usb.bin               v5.132.3.p1    (soft-MAC, WP-HW2 experiment, BR2_PACKAGE_LINUX_FIRMWARE_LIBERTAS_USB_THINFIRM)"
    echo "WHENCE licence: \"Redistributable. See LICENCE.OLPC for details.\""
    echo "Available from http://dev.laptop.org/pub/firmware/libertas/"
    echo
    echo "--- LICENCE.OLPC (governs the two blobs above) ---"
    cat "$OLPC_LICENSE"
    echo
    if [ -n "$MARVELL_LICENSE" ] && [ -f "$MARVELL_LICENSE" ]; then
        echo "--- LICENCE.Marvell (linux-firmware package-level licence) ---"
        cat "$MARVELL_LICENSE"
        echo
    else
        echo "--- LICENCE.Marvell: NOT FOUND under $LI/licenses (legal-info incomplete?) ---"
        echo
    fi
    echo "3. FONTS AND LANGUAGE DATA"
    echo "-------------------------------------------------------------------------------"
    FD=$(find "$LI/licenses" -maxdepth 1 -type d -name 'xweetx-fonts-*' 2>/dev/null | head -1)
    if [ -n "$FD" ] && [ -f "$FD/LICENSE" ] && [ -f "$FD/NOTICE" ]; then
        echo "--- Noto Sans fonts (SIL Open Font License 1.1) ---"
        cat "$FD/LICENSE"
        echo
        echo "--- Droid Sans Fallback font (Apache License 2.0) ---"
        cat "$FD/NOTICE"
        echo
        echo "/usr/share/xml/iso-codes/iso_639.xml: language names from the iso-codes project,"
        echo "LGPL-2.1-or-later. Its licence text is in the source bundle (ISO-CODES-LGPL-2.1.txt)."
        echo
    elif grep -q '^"xweetx-fonts"' "$MAN"; then
        echo "mk-licenses-txt: xweetx-fonts is in the manifest but its LICENSE/NOTICE are missing" >&2
        exit 1
    else
        echo "This image has none of the extra fonts."
        echo
    fi
    echo "4. SOURCE AVAILABILITY"
    echo "-------------------------------------------------------------------------------"
    echo "The complete source is published next to this image."
} > "$OUT"

echo "mk-licenses-txt: wrote $OUT ($NPKG packages; $(wc -c < "$OUT") bytes)"
