#!/bin/bash
# n51-compress.sh -- N51 step 1 (cron-1930, 2026-12-22): compress the preserved
# v0.1 candidate image for release. Source of truth: sdimage-v02chat-34a8f259
# (image sha256 34a8f259cbe4..., A-142 naming).
# PROVENANCE: as-run on smarty from ~/n51-compress.sh; cleaned per A-242/W2(a)
# 2026-12-24 -- host paths -> XW_* env vars (tools/release/README.md); logic
# unchanged. As-run: XW_SRC_DIR=$BUILDROOT_OUT/sdimage-v02chat-34a8f259,
# XW_REL_DIR=$BUILDROOT_OUT/release-v0.1, XW_BLOGS=~/Build/Apps/build-logs.
# (Original copied via the relative path ../sdimage-v02chat-34a8f259/... from
# the release dir -- same file as $XW_SRC_DIR/beetx-v02chat-xo1.img.)
set -eu
: "${XW_SRC_DIR:?set XW_SRC_DIR to the preserved sdimage dir}"
: "${XW_REL_DIR:?set XW_REL_DIR to the release dir to write}"
: "${XW_BLOGS:?set XW_BLOGS to the build-logs dir}"
echo "=== N51-COMPRESS start $(date -Is)"
cd "$XW_SRC_DIR"
echo "--- preserved-dir integrity (before) ---"
sha256sum -c SHA256SUMS
mkdir -p "$XW_REL_DIR"
cd "$XW_REL_DIR"
echo "--- copy start $(date -Is) ---"
cp "$XW_SRC_DIR/beetx-v02chat-xo1.img" ./xweetx-v0.1-xo1-sd.img
echo "--- copy done $(date -Is) ---"
sha256sum ./xweetx-v0.1-xo1-sd.img | tee "$XW_BLOGS/n51-img-copy.sha256"
echo "--- xz -9 -T0 start $(date -Is) ---"
xz -9 -T0 ./xweetx-v0.1-xo1-sd.img
echo "--- xz done $(date -Is) ---"
ls -la
sha256sum ./xweetx-v0.1-xo1-sd.img.xz | tee "$XW_BLOGS/n51-img-xz.sha256"
echo "=== N51-COMPRESS-DONE $(date -Is)"