#!/bin/bash
# n51-staging2.sh -- N51 step 3b (cron-1930, 2026-12-22): rebuild
# xweetx-v0.1-source.tar with the repo nested under xweetx-f397c54e/ (matches
# RELEASE-SOURCE-NOTES.md). Fresh staging dir; overwrites only this run's own
# tar output. No deletes.
# PROVENANCE: as-run on smarty from ~/n51-staging2.sh; cleaned per A-242/W2(a)
# 2026-12-24 -- host paths -> XW_* env vars; logic/identity (commit f397c54e,
# nested dir name) unchanged. As-run: XW_STAGE=~/n51-staging-20261222b,
# XW_REPO=~/Build/Apps/xweetx, XW_REL_DIR=.../output/release-v0.1,
# XW_LEGAL_INFO=.../output/xo1-v02chat/legal-info, XW_NOTES=~/n51-release-notes.md.
set -eu -o pipefail
: "${XW_STAGE:?set XW_STAGE to a fresh staging dir}"
: "${XW_REPO:?set XW_REPO to the xweetx git mirror}"
: "${XW_REL_DIR:?set XW_REL_DIR to the release dir to write}"
: "${XW_LEGAL_INFO:?set XW_LEGAL_INFO to the legal-info dir of the build tree}"
: "${XW_BLOGS:?set XW_BLOGS to the build-logs dir}"
: "${XW_NOTES:?set XW_NOTES to the RELEASE-SOURCE-NOTES.md source file}"
COMMIT=f397c54ebbfafbe8785699daa7bec5d35e2609e6
echo "--- N51-STAGING2 start $(date -Is)"
mkdir -p "$XW_STAGE/xweetx-v0.1-source/xweetx-f397c54e"
echo "--- git archive start $(date -Is)"
git -C "$XW_REPO" archive "$COMMIT" -- . ':(exclude)reports' ':(exclude)docs/history' | tar -x -C "$XW_STAGE/xweetx-v0.1-source/xweetx-f397c54e"
echo "--- extraction done; leak check (must print 0) ---"
find "$XW_STAGE/xweetx-v0.1-source/xweetx-f397c54e" -maxdepth 2 \( -name reports -o -path '*/docs/history' \) -print | wc -l
if [ ! -f "$XW_STAGE/xweetx-v0.1-source/xweetx-f397c54e/scripts/mk-v02-sdimage.sh" ]; then echo "FAIL: staged repo script missing"; false; fi
echo "staged repo script mk-v02-sdimage.sh: PRESENT"
echo "--- legal-info copy start $(date -Is)"
cp -a "$XW_LEGAL_INFO" "$XW_STAGE/xweetx-v0.1-source/legal-info"
cp "$XW_NOTES" "$XW_STAGE/xweetx-v0.1-source/RELEASE-SOURCE-NOTES.md"
echo "--- tar start $(date -Is)"
tar -cf "$XW_REL_DIR/xweetx-v0.1-source.tar" -C "$XW_STAGE" xweetx-v0.1-source
echo "--- tar done $(date -Is)"
ls -la "$XW_REL_DIR"
sha256sum "$XW_REL_DIR/xweetx-v0.1-source.tar" | tee "$XW_BLOGS/n51-source-tar.sha256"
echo "=== N51-STAGING2-DONE $(date -Is)"