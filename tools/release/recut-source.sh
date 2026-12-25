#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# recut-source.sh -- remake the v0.1 source archive after the 2026-12-24 history rewrite (A-254).
#
# The rewrite removed a personal email address from the repository, which gave every commit a new id. This puts the same
# source tree, under its new id, into the source archive and sbom.json. The card image is copied as it is.
#
# usage: recut-source.sh OLD_PUBLISH_DIR NEW_DIR REPO NEW_COMMIT WORK_DIR
#   NEW_DIR and WORK_DIR must not exist yet. OLD_PUBLISH_DIR is only read. WORK_DIR needs about 4 GB; remove it by hand.
set -euo pipefail
U='usage: recut-source.sh OLD_PUBLISH_DIR NEW_DIR REPO NEW_COMMIT WORK_DIR'
OLD=${1:?$U}; NEW=${2:?$U}; REPO=${3:?$U}; COMMIT=${4:?$U}; WORK=${5:?$U}
OLDID=1b5cb11
for d in "$NEW" "$WORK"; do [ ! -e "$d" ] || { echo "recut: $d already exists" >&2; exit 1; }; done
COMMIT=$(git -C "$REPO" rev-parse --verify "$COMMIT^{commit}"); ID=${COMMIT:0:7}
(cd "$OLD" && sha256sum -c SHA256SUMS)
mkdir -p "$NEW" "$WORK/old"
tar -xf "$OLD/xweetx-v0.1-source.tar" -C "$WORK/old"
T=$WORK/old/xweetx-v0.1-source
mv "$T/xweetx-$OLDID" "$WORK/oldtree"
mkdir "$T/xweetx-$ID"
git -C "$REPO" archive "$COMMIT" -- . ':(exclude)reports' ':(exclude)docs/history' | tar -x -C "$T/xweetx-$ID"
echo "== files that differ from the first archive's tree (expected: 4, one address line each)"
{ diff -rq "$WORK/oldtree" "$T/xweetx-$ID" || true; } | tee "$WORK/differ.txt"
if grep -q '^Only in' "$WORK/differ.txt" || [ "$(wc -l < "$WORK/differ.txt")" != 4 ]; then echo "recut: unexpected difference" >&2; exit 1; fi
{ diff -r "$WORK/oldtree" "$T/xweetx-$ID" || true; } | grep '^[<>]' > "$WORK/lines.txt"
if grep -v '@' "$WORK/lines.txt"; then echo "recut: a line without an address changed" >&2; exit 1; fi
OLDFULL=$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["build"]["source_commit"])' "$OLD/sbom.json")
sed -i "s/$OLDFULL/$COMMIT/g; s/$OLDID/$ID/g" "$T/RELEASE-SOURCE-NOTES.md"
cat >> "$T/RELEASE-SOURCE-NOTES.md" <<NOTE

## Commit id
On 2026-12-24 a personal email address was removed from the repository's history, which gave every commit a new id. The
image was built from the same tree under its earlier id, so \`LICENSES.txt\` on the card may show the earlier one. The
7.4 kernel's source (\`linux-7.4.tar.xz\`) and Buildroot's are separate files in the same release.
NOTE
sed "s/$OLDFULL/$COMMIT/g; s/$OLDID/$ID/g" "$OLD/sbom.json" > "$NEW/sbom.json"
python3 -c 'import json,sys;d=json.load(open(sys.argv[1]));assert d["build"]["source_commit"]==sys.argv[2] and d["package_count"]==len(d["packages"]);print("sbom ok:",d["package_count"],"packages")' "$NEW/sbom.json" "$COMMIT"
(cd "$T/legal-info" && sha256sum -c --quiet legal-info.sha256 && echo "legal-info: all checksums OK")
echo "== search for a personal address or the earlier id"
if grep -rIl -i 'coreyfro[.]com' "$T" "$NEW/sbom.json"; then echo "recut: address still present" >&2; exit 1; fi
if grep -l "$OLDID" "$T/RELEASE-SOURCE-NOTES.md" "$NEW/sbom.json"; then echo "recut: earlier id still present" >&2; exit 1; fi
tar --sort=name --owner=0 --group=0 --numeric-owner -cf "$NEW/xweetx-v0.1-source.tar" -C "$WORK/old" xweetx-v0.1-source
for f in xweetx-v0.1-xo1-sd.img.xz linux-7.4.tar.xz buildroot-2026.02.3.tar.xz; do cp "$OLD/$f" "$NEW/$f"; done
cd "$NEW"
sha256sum xweetx-v0.1-xo1-sd.img.xz xweetx-v0.1-source.tar sbom.json linux-7.4.tar.xz buildroot-2026.02.3.tar.xz > SHA256SUMS
for f in xweetx-v0.1-xo1-sd.img.xz linux-7.4.tar.xz buildroot-2026.02.3.tar.xz; do grep -qxF "$(grep " $f\$" "$OLD/SHA256SUMS")" SHA256SUMS || { echo "recut: $f changed" >&2; exit 1; }; done
[ "$(stat -c %s xweetx-v0.1-source.tar)" -lt 2147483648 ] || { echo "recut: over GitHub's 2 GiB limit" >&2; exit 1; }
sha256sum -c SHA256SUMS; ls -l; cat SHA256SUMS
echo "recut: DONE. Upload the six files in $NEW"
