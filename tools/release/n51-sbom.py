#!/usr/bin/env python3
"""N51 step 2 (cron-1930, 2026-12-22): sbom.json from legal-info's manifest.csv.

Fields per the N51 row: package, version, licence, source sha256.
Source hashes come from legal-info.sha256 (buildroot-generated, authoritative);
fallback: hash the archive file directly. Virtual packages with no archive get null.

PROVENANCE: as-run on smarty from ~/n51-sbom.py; cleaned per A-242/W2(a)
2026-12-24 -- host paths -> env XW_LEGAL_INFO / XW_REL_DIR; identities (N51:
image 34a8f259..., commit 66d3da3a...) and logic unchanged. This file is the
template of the sed lineage n51 -> n54 -> n57 (see tools/release/README.md).
"""
import csv, hashlib, json, os, sys
from datetime import datetime, timezone

LI = os.environ["XW_LEGAL_INFO"]          # e.g. $BUILDROOT_OUT/xo1-v02chat/legal-info
REL = os.environ["XW_REL_DIR"]            # release dir sbom.json is written into

# Load buildroot's own sha256 index: "hash  path" lines, paths relative to legal-info/
sha_index = {}
with open(os.path.join(LI, "legal-info.sha256")) as f:
    for line in f:
        line = line.rstrip("\n")
        if not line or "  " not in line:
            continue
        h, p = line.split("  ", 1)
        sha_index[p] = h

def file_sha(path):
    if os.path.exists(path):
        h = hashlib.sha256()
        with open(path, "rb") as fh:
            for chunk in iter(lambda: fh.read(1 << 22), b""):
                h.update(chunk)
        return h.hexdigest()
    return None

rows = list(csv.DictReader(open(os.path.join(LI, "manifest.csv"))))
packages = []
no_archive = []
hash_source = {"index": 0, "computed": 0, "null": 0}
for r in rows:
    pkg = r["PACKAGE"].strip()
    ver = r["VERSION"].strip()
    lic = r["LICENSE"].strip()
    arc = r["SOURCE ARCHIVE"].strip()
    sha = None
    if arc:
        rel = "sources/%s-%s/%s" % (pkg, ver, arc)
        sha = sha_index.get(rel)
        if sha:
            hash_source["index"] += 1
        else:
            abs_p = os.path.join(LI, rel)
            sha = file_sha(abs_p)
            if sha:
                hash_source["computed"] += 1
            else:
                hash_source["null"] += 1
                no_archive.append((pkg, arc, "file-not-found"))
    else:
        hash_source["null"] += 1
        no_archive.append((pkg, "", "virtual/no-archive"))
    packages.append({
        "package": pkg,
        "version": ver,
        "licence": lic,
        "source_sha256": sha,
    })

sbom = {
    "format": "beetx-xweetx-v0.1-sbom",
    "generated": datetime.now(timezone.utc).isoformat(timespec="seconds"),
    "product": "BEETX/XWEETX v0.1 for OLPC XO-1",
    "build": {
        "image_file": "beetx-v02chat-xo1.img",
        "image_sha256": "34a8f259cbe40d5399cde19cb798c1d8ad34a76a7e9bdaae755d429a3d5756a6",
        "preserved_dir": "output/sdimage-v02chat-34a8f259",
        "buildroot_output": "xo1-v02chat",
        "source_commit": "66d3da3acf0717305da53f89286695ec801624be",
        "legal_info": "output/xo1-v02chat/legal-info (manifest.csv = target packages; host-manifest.csv = host tools, not shipped)",
    },
    "package_count": len(packages),
    "packages": packages,
}

out = os.path.join(REL, "sbom.json")
os.makedirs(REL, exist_ok=True)
with open(out, "w") as f:
    json.dump(sbom, f, indent=2)
    f.write("\n")

gpl = sum(1 for p in packages if "GPL" in (p["licence"] or ""))
print("wrote", out)
print("packages:", len(packages), "| GPL-licensed rows:", gpl)
print("hash provenance:", hash_source)
if no_archive:
    print("null-source entries (%d):" % len(no_archive))
    for e in no_archive:
        print("  ", e)