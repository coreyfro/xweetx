#!/bin/bash
# n51-verify.sh -- N51 step 6 (cron-1930, 2026-12-22): verification suite.
# Read-only except one fresh test-extract dir.
# PROVENANCE: as-run on smarty from ~/n51-verify.sh; cleaned per A-242/W2(a)
# 2026-12-24 -- host paths -> XW_* env vars (heredocs now read os.environ);
# logic/checks/identities unchanged. As-run: XW_REL_DIR=.../output/release-v0.1,
# XW_XTR=~/n51-testextract-20261222b, XW_LEGAL_INFO=.../output/xo1-v02chat/legal-info.
set -eu -o pipefail
: "${XW_REL_DIR:?set XW_REL_DIR to the release dir}"
: "${XW_XTR:?set XW_XTR to a fresh test-extract dir}"
: "${XW_LEGAL_INFO:?set XW_LEGAL_INFO to the legal-info dir of the build tree}"
export XW_REL_DIR XW_XTR XW_LEGAL_INFO
cd "$XW_REL_DIR"
echo "=== N51-VERIFY start $(date -Is)"
echo "== 1. release dir listing =="
ls -la
echo "== 2. SHA256SUMS -c =="
sha256sum -c SHA256SUMS
echo "== 3. xz round-trip: decompressed sha256 must equal 34a8f259cbe4... =="
xz -dc ./xweetx-v0.1-xo1-sd.img.xz | sha256sum
echo "== 4. tar structure: entry count; excluded-path leaks (must be 0) =="
tar -tf ./xweetx-v0.1-source.tar | wc -l
tar -tf ./xweetx-v0.1-source.tar | awk '/^xweetx-v0\.1-source\/(reports|docs\/history)\//{c++} END{print c+0}'
echo "== 5. tar top-level composition =="
tar -tf ./xweetx-v0.1-source.tar | awk -F/ '{print $2}' | sort | uniq -c | sort -rn
echo "== 6. test extract into a fresh dir =="
mkdir -p "$XW_XTR"
tar -xf ./xweetx-v0.1-source.tar -C "$XW_XTR"
if [ ! -f "$XW_XTR/xweetx-v0.1-source/xweetx-f397c54e/scripts/mk-v02-sdimage.sh" ]; then echo "FAIL: extracted repo script mk-v02-sdimage.sh missing"; false; fi
echo "repo script mk-v02-sdimage.sh: PRESENT"
if [ ! -f "$XW_XTR/xweetx-v0.1-source/xweetx-f397c54e/scripts/mk-licenses-txt.sh" ]; then echo "FAIL: extracted repo script mk-licenses-txt.sh missing"; false; fi
echo "repo script mk-licenses-txt.sh: PRESENT"
if [ ! -f "$XW_XTR/xweetx-v0.1-source/legal-info/manifest.csv" ]; then echo "FAIL: legal-info manifest.csv missing"; false; fi
echo "legal-info manifest.csv: PRESENT"
if [ ! -f "$XW_XTR/xweetx-v0.1-source/RELEASE-SOURCE-NOTES.md" ]; then echo "FAIL: RELEASE-SOURCE-NOTES.md missing"; false; fi
echo "RELEASE-SOURCE-NOTES.md: PRESENT"
if [ -e "$XW_XTR/xweetx-v0.1-source/xweetx-f397c54e/reports" ]; then echo "FAIL: reports/ leaked"; false; fi
echo "reports/ excluded: OK"
if [ -e "$XW_XTR/xweetx-v0.1-source/xweetx-f397c54e/docs/history" ]; then echo "FAIL: docs/history/ leaked"; false; fi
echo "docs/history/ excluded: OK"
echo "== 7. legal-info tree verify (checksums inside the EXTRACTED copy) =="
cd "$XW_XTR/xweetx-v0.1-source/legal-info"
if sha256sum -c --quiet legal-info.sha256; then echo "legal-info.sha256 -c: PASS (all files match)"; else echo "legal-info.sha256 -c: FAIL"; fi
cd "$XW_REL_DIR"
echo "== 8. sbom.json parse + null-source scan =="
python3 - <<'PYEOF'
import json, os
p = os.path.join(os.environ["XW_REL_DIR"], "sbom.json")
d = json.load(open(p))
print("sbom packages:", d["package_count"])
nulls = [x["package"] for x in d["packages"] if not x["source_sha256"]]
print("null source_sha256:", len(nulls), nulls[:6])
PYEOF
echo "== 9. GPL rows: licenses/ dir presence (informational) =="
python3 - <<'PYEOF'
import csv, os
LI = os.environ["XW_LEGAL_INFO"]
rows = list(csv.DictReader(open(os.path.join(LI, "manifest.csv"))))
gpl = [r for r in rows if "GPL" in (r["LICENSE"] or "")]
missing = [r["PACKAGE"] for r in gpl if not os.path.isdir(os.path.join(LI, "licenses", r["PACKAGE"].strip() + "-" + r["VERSION"].strip()))]
print("GPL rows:", len(gpl), "| missing licenses/ dir:", len(missing))
for m in missing[:10]:
    print("  ", m)
PYEOF
echo "=== N51-VERIFY-DONE $(date -Is)"