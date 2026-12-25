#!/bin/bash
# n57recut.sh -- N51-style release re-cut from sdimage-v02chat-c3031f8f (A-234 §4 / N57:
# the sound-at-boot respin). Supersedes the c53efd97-based bundle in release-v0.1-n56/
# (marker added, nothing deleted). Identities: image
# c3031f8fa7d14eb82d5075e5e6e169a1d3025abd9106039fb3baa8977a52c8c9, source commit
# 46b310791fbf9a39ff0b2f613c5a2b9bb7fb3603, legal-info from the N57 run.
# RUN ONLY AFTER the n57-gate verdict is PASS (rootfs delta vs c53efd97 confined to
# etc/init.d/S40xo-mixer ADDED; boot identities identical; zero pyc code-diffs).
#
# PROVENANCE: as-run on smarty from ~/n57recut.sh (produced the SHIPPED
# release-v0.1-n57/ on 2026-12-24); cleaned per A-242/W2(a) 2026-12-24 --
# host paths -> XW_* env vars (tools/release/README.md); the sbom template moved
# from ~/n54-sbom.py to this directory (bundled); step 2's seds now substitute
# only the three identity values (the release-dir name came from XW_REL_DIR at
# runtime); steps 6f/6g read env via os.environ; step 7 runs only when
# XW_OLDREL_DIR is set. Logic, order, checks, identities and the step-3 notes
# text unchanged.
#
# WARNING: this WRITES into XW_REL_DIR (and xz-compresses a ~1.4 GB image there).
# The as-run value was $XW_BUILDROOT_OUT/release-v0.1-n57 -- the PRESERVED set.
# When rehearsing, point XW_REL_DIR at a scratch directory; never overwrite the
# preserved release.
set -eu -o pipefail
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
: "${XW_BUILDROOT_OUT:?set XW_BUILDROOT_OUT to the buildroot output/ root}"
: "${XW_SRC_DIR:?set XW_SRC_DIR to the preserved sdimage dir (as-run: \$XW_BUILDROOT_OUT/sdimage-v02chat-c3031f8f)}"
: "${XW_REL_DIR:?set XW_REL_DIR to the release dir to WRITE (as-run: \$XW_BUILDROOT_OUT/release-v0.1-n57 -- NEVER the preserved set when rehearsing)}"
: "${XW_REPO:?set XW_REPO to the xweetx git mirror}"
: "${XW_BLOGS:?set XW_BLOGS to the build-logs dir}"
: "${XW_STAGE:?set XW_STAGE to a fresh staging dir}"
: "${XW_XTR:?set XW_XTR to a fresh test-extract dir}"
: "${XW_LEGAL_INFO:?set XW_LEGAL_INFO to the legal-info dir of the build tree}"
O="$XW_BUILDROOT_OUT"
SRC="$XW_SRC_DIR"
REL="$XW_REL_DIR"
OLDREL="${XW_OLDREL_DIR:-}"
IMG_SHA=c3031f8fa7d14eb82d5075e5e6e169a1d3025abd9106039fb3baa8977a52c8c9
COMMIT=46b310791fbf9a39ff0b2f613c5a2b9bb7fb3603
STAGE="$XW_STAGE"
XTR="$XW_XTR"
export XW_REL_DIR XW_LEGAL_INFO

echo "=== N57-RECUT start $(date -Is)"
echo "== 0. source integrity + identity self-check"
test -f "$SCRIPT_DIR/n54-sbom.py" || { echo "FATAL: n54-sbom.py template missing"; false; }
cd "$SRC"
sha256sum -c SHA256SUMS
ACT=$(sha256sum beetx-v02chat-xo1.img | cut -c1-64)
if [ "$ACT" != "$IMG_SHA" ]; then echo "FATAL: image sha $ACT != $IMG_SHA"; false; fi
echo "image sha OK: $ACT"
git -C "$XW_REPO" cat-file -t "$COMMIT" >/dev/null
echo "commit reachable: $COMMIT"
test -f "$XW_LEGAL_INFO/manifest.csv"
test -f "$XW_LEGAL_INFO/LICENSES.txt"
echo "legal-info + LICENSES.txt present (N57-run-generated)"

echo "== 1. compress (xz -9 -T0)"
mkdir -p "$REL"
cp "$SRC/beetx-v02chat-xo1.img" "$REL/xweetx-v0.1-xo1-sd.img"
cd "$REL"
sha256sum ./xweetx-v0.1-xo1-sd.img | tee "$XW_BLOGS/n57-img-copy.sha256"
xz -9 -T0 ./xweetx-v0.1-xo1-sd.img
ls -la
sha256sum ./xweetx-v0.1-xo1-sd.img.xz | tee "$XW_BLOGS/n57-img-xz.sha256"

echo "== 2. sbom.json (from the bundled n54-sbom.py template with N57 identities)"
mkdir -p "$STAGE"
sed -e 's|60f43006dc0ec7d69d62d5d921dd455df2d9fc6012834e32ce026f0b27ceb726|'"$IMG_SHA"'|' \
    -e 's|output/sdimage-v02chat-60f43006|output/sdimage-v02chat-c3031f8f|' \
    -e 's|8ab867b446d73373c6fb2730fc603582627b26d6|'"$COMMIT"'|' \
    "$SCRIPT_DIR/n54-sbom.py" > "$STAGE/n57-sbom.py"
echo "-- leftover old identities (must be empty):"
grep -n "60f43006\|8ab867b4\|c53efd97\|3c282dd1" "$STAGE/n57-sbom.py" || echo "(none)"
grep -n "c3031f8f\|46b3107" "$STAGE/n57-sbom.py" | head -6
python3 "$STAGE/n57-sbom.py"

echo "== 3. RELEASE-SOURCE-NOTES.md"
cat > "$STAGE/RELEASE-SOURCE-NOTES.md" <<'NOTESEOF'
# XWEETX v0.1 source bundle -- release notes (N57 re-cut: sound at boot)

This bundle is the complete source for the BEETX/XWEETX v0.1 for OLPC XO-1
release candidate. Re-cut 2026-12-24 per A-234 §4 (K37 gate) to supersede
the 2026-12-23 bundle cut from sdimage-v02chat-c53efd97: K37's acoustic
loopback on .118 measured the shipped state as SILENT (the AC'97 codec
comes up with PCM off/0) while the stock playback values make sound. The
c53efd97-era files remain in release-v0.1-n56/ for reference (marked
SUPERSEDED); the shippable set for the 12-24 hand test and the publication
is this directory.

## What this release is
v0.1 runs at **16-bit colour, as on OLPC's own images; about twice our
24-bit drawing speed (K31)**, and **now makes sound at boot**: a boot-time
init script sets the stock OLPC mixer playback values (PCM 28/28 on, Master
Mono 17 on, External Amplifier on), measured audible through the card's own
speaker+microphone (K37: tail RMS ~1428 vs a ~46 silence floor; the booted
state without the script measures at the floor). Way back to 24-bit: delete
/etc/X11/xorg.conf.d/30-depth16.conf on the card and reboot (the file's own
header and the fbdev fallback note both say so).

## Identities
- Release commit: 46b310791fbf9a39ff0b2f613c5a2b9bb7fb3603 (main)
- Image: beetx-v02chat-xo1.img
  sha256 c3031f8fa7d14eb82d5075e5e6e169a1d3025abd9106039fb3baa8977a52c8c9
  (preserved as output/sdimage-v02chat-c3031f8f)
- Release image file: xweetx-v0.1-xo1-sd.img.xz (xz -9 -T0; round-trip
  decompress verified byte-exact to the image sha above)
- Kernels: 6.18.70-olpcmodern (first-class) + 7.4.0-olpcmodern-k74 (alt
  slot) -- UNCHANGED from every recent candidate: the boot-partition files
  (k618.xo1, bzalt.xo1, k74.xo1, olpc.fth) are byte-identical to the
  c53efd97 candidate's (gate cross-check), and FIRST_CLASS remains "618 74".

## What changed vs the c53efd97-based bundle
The sound fix only (A-234 §4). Rootfs gate vs sdimage-v02chat-c53efd97
(rdump + diff -rq + pyc header-strip classification, method = the N53/N54/N56
gates): the delta is EXACTLY
  - etc/init.d/S40xo-mixer ADDED (mode 0100755; the five stock AC'97 mixer
    csets, guarded on cs5535audio + amixer presence, idempotent)
Zero pyc code-diffs; the only other difference is the per-build etc/shadow
root-hash re-salt (a buildroot target-finalize hook re-salts on every build;
usernames and all non-hash fields proven identical, and the password source
in .config is drift-guard-proven unchanged). Hardware proof: the script was
copied onto .118 (the owner's card), which after a clean boot shows PCM
on,on / 28,28 + Master Mono on / 17 + External Amplifier on, and the K37
acoustic loopback matches the stock-value runs (tail RMS 1425/1426 vs the
K37 stock band 1428-1431). Evidence: smarty /tmp/n57gate/rootfs-diff.txt +
the gate stdout log (n57-gate run 2026-12-24); launcher log
build-logs/n57-v02chat-20261224T091937Z.log (all postchecks PASS, including
N57-a/a2/a3: the script in the image rootfs, byte-identical to the tree
copy, mode 100755); K37 report reports/k37-acoustic-loopback-2026-12-24.md
and N57 report reports/n57-sound-respin-2026-12-24.md (in the repo).

Tree deltas since 3c282dd (the c53efd97 source commit), all in this bundle's
source: board/common/rootfs-overlay/etc/init.d/S40xo-mixer added, plus
status/doc/report commits. No package, patch, config, or existing-script
change.

## Contents
- xweetx-46b3107/ -- the repo at the release commit, MINUS reports/ and
  docs/history/ (leak-checked: 0 entries)
- legal-info/ -- full `make legal-info` output from the N57 build tree
  (manifest.csv, sources/, legal-info.sha256): the authoritative licence
  and source archive inventory. legal-info.sha256 verifies with
  `sha256sum -c` from inside the directory.
- RELEASE-SOURCE-NOTES.md -- this file

## Licence summary
See sbom.json for the machine-readable inventory (one row per Buildroot
target package: package, version, licence, source sha256). The package set
is unchanged since the N53/N54/N56 bundles (no package delta at all here):
expect the same 188 packages / 91 GPL rows. The two GPL rows without their
own extracted licence dirs (olpc-dcon, xo-power) are our own packages;
their text rides via other packages' COPYING (A-213 section 3).

## Checksums
SHA256SUMS (unsigned, per A-206/A-219 -- the owner has no signing key;
publish as-is) covers the three release files. Verify with
`sha256sum -c SHA256SUMS` from the release directory.
NOTESEOF
echo "notes written: $STAGE/RELEASE-SOURCE-NOTES.md"

echo "== 4. source tar (repo nested under xweetx-46b3107/)"
mkdir -p "$STAGE/xweetx-v0.1-source/xweetx-46b3107"
git -C "$XW_REPO" archive "$COMMIT" -- . ':(exclude)reports' ':(exclude)docs/history' | tar -x -C "$STAGE/xweetx-v0.1-source/xweetx-46b3107"
LEAKS=$(find "$STAGE/xweetx-v0.1-source/xweetx-46b3107" -maxdepth 2 \( -name reports -o -path '*/docs/history' \) -print | wc -l)
echo "leak check (must be 0): $LEAKS"
[ "$LEAKS" = "0" ] || { echo "FATAL: leak"; false; }
test -f "$STAGE/xweetx-v0.1-source/xweetx-46b3107/scripts/mk-v02-sdimage.sh" && echo "staged repo script: PRESENT"
test -f "$STAGE/xweetx-v0.1-source/xweetx-46b3107/scripts/mk-licenses-txt.sh" && echo "staged licenses script: PRESENT"
test -f "$STAGE/xweetx-v0.1-source/xweetx-46b3107/package/sugar-activity-turtleart/0002-Use-ast.Constant-the-number-and-string-nodes-are-gone-in-Python-3.14.patch" && echo "staged 0002 patch: PRESENT"
grep -q "30-depth16.conf" "$STAGE/xweetx-v0.1-source/xweetx-46b3107/board/common/post-build.sh" && echo "staged depth16 post-build: PRESENT"
grep -q "PCM Playback Volume=28,28" "$STAGE/xweetx-v0.1-source/xweetx-46b3107/board/common/rootfs-overlay/etc/init.d/S40xo-mixer" && echo "staged S40xo-mixer with stock values: PRESENT"
cp -a "$XW_LEGAL_INFO" "$STAGE/xweetx-v0.1-source/legal-info"
cp "$STAGE/RELEASE-SOURCE-NOTES.md" "$STAGE/xweetx-v0.1-source/RELEASE-SOURCE-NOTES.md"
tar -cf "$REL/xweetx-v0.1-source.tar" -C "$STAGE" xweetx-v0.1-source
ls -la "$REL"
sha256sum "$REL/xweetx-v0.1-source.tar" | tee "$XW_BLOGS/n57-source-tar.sha256"

echo "== 5. SHA256SUMS (unsigned, over the three)"
cd "$REL"
sha256sum xweetx-v0.1-xo1-sd.img.xz xweetx-v0.1-source.tar sbom.json > SHA256SUMS
cat SHA256SUMS

echo "== 6. verification suite"
echo "-- 6a. SHA256SUMS -c"
sha256sum -c SHA256SUMS
echo "-- 6b. xz round-trip == image sha"
xz -dc ./xweetx-v0.1-xo1-sd.img.xz | sha256sum
echo "-- 6c. tar entries + leaks"
tar -tf ./xweetx-v0.1-source.tar | wc -l
tar -tf ./xweetx-v0.1-source.tar | awk '/^xweetx-v0\.1-source\/xweetx-46b3107\/(reports|docs\/history)\//{c++} END{print "leaks:", c+0}'
echo "-- 6d. test extract"
mkdir -p "$XTR"
tar -xf ./xweetx-v0.1-source.tar -C "$XTR"
test -f "$XTR/xweetx-v0.1-source/xweetx-46b3107/scripts/mk-v02-sdimage.sh" && echo "extracted repo script: PRESENT"
test -f "$XTR/xweetx-v0.1-source/xweetx-46b3107/package/sugar-activity-turtleart/0002-Use-ast.Constant-the-number-and-string-nodes-are-gone-in-Python-3.14.patch" && echo "extracted 0002 patch: PRESENT"
grep -q "30-depth16.conf" "$XTR/xweetx-v0.1-source/xweetx-46b3107/board/common/post-build.sh" && echo "extracted depth16 post-build: PRESENT"
grep -q "PCM Playback Volume=28,28" "$XTR/xweetx-v0.1-source/xweetx-46b3107/board/common/rootfs-overlay/etc/init.d/S40xo-mixer" && echo "extracted S40xo-mixer with stock values: PRESENT"
test -f "$XTR/xweetx-v0.1-source/legal-info/manifest.csv" && echo "extracted manifest.csv: PRESENT"
test -f "$XTR/xweetx-v0.1-source/RELEASE-SOURCE-NOTES.md" && echo "extracted notes: PRESENT"
[ ! -e "$XTR/xweetx-v0.1-source/xweetx-46b3107/reports" ] && echo "reports/ excluded: OK"
[ ! -e "$XTR/xweetx-v0.1-source/xweetx-46b3107/docs/history" ] && echo "docs/history/ excluded: OK"
echo "-- 6e. legal-info checksums inside the EXTRACTED copy"
cd "$XTR/xweetx-v0.1-source/legal-info"
sha256sum -c --quiet legal-info.sha256 && echo "legal-info.sha256 -c: PASS"
cd "$REL"
echo "-- 6f. sbom parse + null scan"
python3 -c '
import json, os
d = json.load(open(os.path.join(os.environ["XW_REL_DIR"], "sbom.json")))
print("sbom packages:", d["package_count"])
nulls = [x["package"] for x in d["packages"] if not x["source_sha256"]]
print("null source_sha256:", len(nulls), nulls[:6])
print("build.image_sha256:", d["build"]["image_sha256"][:16])
print("build.source_commit:", d["build"]["source_commit"][:16])
'
echo "-- 6g. GPL rows (informational)"
python3 -c '
import csv, os
LI = os.environ["XW_LEGAL_INFO"]
rows = list(csv.DictReader(open(os.path.join(LI, "manifest.csv"))))
gpl = [r for r in rows if "GPL" in (r["LICENSE"] or "")]
print("packages:", len(rows), "| GPL rows:", len(gpl))
'

echo "== 7. SUPERSEDED marker in the old dir (no deletes)"
if [ -n "$OLDREL" ]; then
  cat > "$OLDREL/SUPERSEDED.md" <<'SUPEOF'
# SUPERSEDED -- 2026-12-24 (A-234 §4 / N57)

These files were cut from sdimage-v02chat-c53efd97 and are NO LONGER the
shippable v0.1 set. K37's acoustic loopback on .118 measured that state
as SILENT (the AC'97 codec comes up with PCM off/0; tail RMS 40-47 = the
no-playback floor) while the stock playback values make sound (tail RMS
1428-1431). The N57 respin adds etc/init.d/S40xo-mixer (the stock mixer
values at boot) -- rootfs gate vs c53efd97: exactly that one file added.
The shippable set is now output/release-v0.1-n57/ (image sha
c3031f8fa7d14eb82d5075e5e6e169a1d3025abd9106039fb3baa8977a52c8c9, commit
46b310791fbf9a39ff0b2f613c5a2b9bb7fb3603). These files remain for
reference; nothing here is deleted (A-107). See
reports/n57-sound-respin-2026-12-24.md and
reports/k37-acoustic-loopback-2026-12-24.md in the repo.
SUPEOF
  echo "SUPERSEDED.md written into $OLDREL"
else
  echo "XW_OLDREL_DIR not set -- SUPERSEDED marker skipped"
fi

echo "=== N57-RECUT done $(date -Is)"