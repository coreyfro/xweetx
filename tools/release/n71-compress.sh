#!/bin/bash
# n71-compress.sh -- N71 step 1 (CRON-2050, 2026-12-27): compress the preserved
# v0.1.1 image for release. Source of truth: sdimage-v02chat-8595f162
# (image sha256 f712fb9e..., A-142 naming; N80 build, A-309).
# Lineage: n51-compress.sh (tools/release/), v0.1.1 identities. Two changes:
#  - xz -T4 + nice 19 (not -T0): smarty serves the model again (gufo :8080,
#    ~8.6 GB RSS + 12 GB cache reserve, started 12-27 13:20); only ~11 GB
#    available. Fidelity is proven by the round-trip hash, not the thread
#    count (n51 report, same argument).
#  - output name xweetx-v0.1.1-xo1-sd.img(.xz).
set -eu
: "${XW_SRC_DIR:?set XW_SRC_DIR to the preserved sdimage dir}"
: "${XW_REL_DIR:?set XW_REL_DIR to the release dir to write}"
: "${XW_BLOGS:?set XW_BLOGS to the build-logs dir}"
echo "=== N71-COMPRESS start $(date -Is)"
cd "$XW_SRC_DIR"
echo "--- preserved-dir integrity (before) ---"
sha256sum -c SHA256SUMS
mkdir -p "$XW_REL_DIR"
cd "$XW_REL_DIR"
echo "--- copy start $(date -Is) ---"
cp "$XW_SRC_DIR/beetx-v02chat-xo1.img" ./xweetx-v0.1.1-xo1-sd.img
echo "--- copy done $(date -Is) ---"
sha256sum ./xweetx-v0.1.1-xo1-sd.img | tee "$XW_BLOGS/n71-img-copy.sha256"
echo "--- xz -9 -T4 (nice 19) start $(date -Is) ---"
nice -n 19 xz -9 -T4 ./xweetx-v0.1.1-xo1-sd.img
echo "--- xz done $(date -Is) ---"
ls -la
sha256sum ./xweetx-v0.1.1-xo1-sd.img.xz | tee "$XW_BLOGS/n71-img-xz.sha256"
echo "=== N71-COMPRESS-DONE $(date -Is)"