#!/bin/bash
# n51-sums.sh -- N51 step 5 (cron-1930, 2026-12-22): unsigned SHA256SUMS over
# the three release files.
# PROVENANCE: as-run on smarty from ~/n51-sums.sh; cleaned per A-242/W2(a)
# 2026-12-24 -- host paths -> XW_* env vars; logic unchanged. As-run:
# XW_REL_DIR=$HOME/Build/Apps/buildroot/output/release-v0.1.
set -eu
: "${XW_REL_DIR:?set XW_REL_DIR to the release dir}"
cd "$XW_REL_DIR"
echo "--- N51-SUMS start $(date -Is); inputs present? ---"
ls -la
test -f ./xweetx-v0.1-xo1-sd.img.xz
test -f ./xweetx-v0.1-source.tar
test -f ./sbom.json
echo "--- SHA256SUMS (unsigned, over the three; the owner signs) ---"
sha256sum xweetx-v0.1-xo1-sd.img.xz xweetx-v0.1-source.tar sbom.json > SHA256SUMS
cat SHA256SUMS
echo "=== N51-SUMS-DONE $(date -Is)"