#!/usr/bin/env python3
"""n71-sbom.py — N71 (CRON-2050, 2026-12-27): sbom.json from legal-info's
manifest.csv for the v0.1.1 release (image f712fb9e..., commit 8595f162...,
release dir release-v0.1.1).

Lineage: n57-sbom.py (v0.1 FINAL), same logic and output shape; only the
identities and the format/product strings changed. Reads XW_LEGAL_INFO
(manifest.csv + legal-info.sha256) and writes XW_REL_DIR/sbom.json.
"""
import csv, hashlib, json, os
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

build = {
    "image_file": "beetx-v02chat-xo1.img",
    # The release image may be a licence cut of the build image (A-336 item
    # 2): XW_IMAGE_SHA256 then names the cut, XW_IMAGE_NOTE says so.
    "image_sha256": os.environ.get(
        "XW_IMAGE_SHA256",
        "f712fb9e808f19d4cadf8208d4099ef474336214a53ac4ebfd29a15f311b6681"),
    "preserved_dir": "output/sdimage-v02chat-8595f162",
    "buildroot_output": "xo1-v02chat",
    "source_commit": "8595f162afbd426a07cb8f3a0ebe689e9e19a84a",
    "legal_info": "output/xo1-v02chat/legal-info (manifest.csv = target packages; host-manifest.csv = host tools, not shipped)",
    "update_file": "xweetx-v0.1-to-v0.1.1-update.tar.gz (v0.1 -> v0.1.1; see README-v0.1.1-update.txt)",
}
note = os.environ.get("XW_IMAGE_NOTE")
if note:
    build["image_note"] = note

sbom = {
    "format": "beetx-xweetx-v0.1.1-sbom",
    "generated": datetime.now(timezone.utc).isoformat(timespec="seconds"),
    "product": "BEETX/XWEETX v0.1.1 for OLPC XO-1",
    "build": build,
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