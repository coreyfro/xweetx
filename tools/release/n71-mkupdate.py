#!/usr/bin/env python3
"""n71-mkupdate.py — N71 (CRON-2050): build xweetx-v0.1-to-v0.1.1-update.tar.gz
from the manifest written by n71-update-manifest.py.

A-335 §3: files and links only; no entry for a folder v0.1 already has (new
folders get an entry so mode/owner are right); owner root; times kept. The
exclusions were already applied when the manifest was written.

Usage: n71-mkupdate.py NEW_ROOT MANIFEST_DIR README_FILE OUT.tar.gz
"""
import os
import sys
import tarfile

ROOT = 0  # owner root, per A-335 §3


def add(tree, tar, rel, kind):
    src = os.path.join(tree, rel)
    st = os.lstat(src)
    ti = tar.gettarinfo(src, rel)
    ti.uid = ti.gid = ROOT
    ti.uname = ti.gname = "root"
    ti.mtime = int(st.st_mtime)
    if kind == "link":
        ti.type = tarfile.SYMTYPE
        ti.linkname = os.readlink(src)
        ti.size = 0
        tar.addfile(ti)
    else:
        ti.mode = st.st_mode
        with open(src, "rb") as f:
            tar.addfile(ti, f)


def main():
    tree, mdir, readme, out = sys.argv[1:5]
    updates = [l.strip() for l in open(os.path.join(mdir, "updates.txt")) if l.strip()]
    newdirs = [l.strip() for l in open(os.path.join(mdir, "newdirs.txt")) if l.strip()]
    kinds = {}
    for name, kind in (("added.txt", "add"), ("changed.txt", "chg")):
        for l in open(os.path.join(mdir, name)):
            p = l.strip()
            if p:
                kinds[p] = kind
    # kind per path: link if the NEW tree says link
    entries = sorted(set(updates))
    nfiles = nlinks = 0
    with tarfile.open(out, "w:gz", compresslevel=9) as tar:
        # README first, so it is visible in a listing
        ti = tar.gettarinfo(readme, "README-v0.1.1-update.txt")
        ti.uid = ti.gid = ROOT
        ti.uname = ti.gname = "root"
        ti.mtime = int(os.path.getmtime(readme))
        ti.mode = 0o644
        with open(readme, "rb") as f:
            tar.addfile(ti, f)
        for d in sorted(newdirs):
            st = os.stat(os.path.join(tree, d))
            ti = tarfile.TarInfo(d)
            ti.type = tarfile.DIRTYPE
            ti.uid = ti.gid = ROOT
            ti.uname = ti.gname = "root"
            ti.mtime = int(st.st_mtime)
            ti.mode = st.st_mode
            tar.addfile(ti)
        for rel in entries:
            src = os.path.join(tree, rel)
            if os.path.islink(src):
                add(tree, tar, rel, "link")
                nlinks += 1
            else:
                add(tree, tar, rel, "file")
                nfiles += 1
    print(f"update tar: {out} files={nfiles} links={nlinks} "
          f"newdirs={len(newdirs)} readme=1 size={os.path.getsize(out)}")


if __name__ == "__main__":
    main()