#!/usr/bin/env python3
"""n71-update-manifest.py — N71 (CRON-2050): file-level manifest of the
v0.1 -> v0.1.1 update, with the A-335 §3 exclusions applied.

Takes two unpacked root filesystems (debugfs rdump trees) and writes:
  added.txt     files+links only in the NEW tree
  removed.txt   files+links only in the OLD tree
  changed.txt   in both, content differs
  excluded.txt  in added|changed but dropped by the A-335 §3 rules
  newdirs.txt   directory paths in the NEW tree absent from the OLD one
  updates.txt   added + changed - excluded  (the tar's file list)

A-335 §3 exclusions: etc/shadow, etc/passwd, etc/group, SSH host keys,
everything under home/, root/, var/, and any .files-list* path.
Usage: n71-update-manifest.py OLD_ROOT NEW_ROOT OUTDIR
"""
import filecmp
import os
import sys

EXCL_EXACT = {"etc/shadow", "etc/passwd", "etc/group"}
EXCL_PREFIX = ("home/", "root/", "var/", "etc/dropbear/", "etc/ssh/")
EXCL_BASE = (".files-list",)          # .files-list*, .before or not


def walk(root):
    """relpath -> kind, for files and symlinks (incl. symlinks to dirs,
    which os.walk lists under dirs and does not descend into)."""
    out = {}
    for d, dirs, files in os.walk(root):
        for f in files:
            p = os.path.join(d, f)
            rel = os.path.relpath(p, root)
            out[rel] = "link" if os.path.islink(p) else "file"
        for dn in dirs:
            p = os.path.join(d, dn)
            if os.path.islink(p):
                out[os.path.relpath(p, root)] = "link"
    return out


def excluded(rel):
    if rel in EXCL_EXACT:
        return "exact:" + rel
    for pre in EXCL_PREFIX:
        if rel.startswith(pre):
            return "prefix:" + pre
    base = rel.rsplit("/", 1)[-1]
    if base.startswith(EXCL_BASE):
        return "base:.files-list*"
    return None


def main():
    old, new, outdir = sys.argv[1], sys.argv[2], sys.argv[3]
    os.makedirs(outdir, exist_ok=True)
    o, n = walk(old), walk(new)
    added = sorted(set(n) - set(o))
    removed = sorted(set(o) - set(n))
    changed = sorted(p for p in set(o) & set(n)
                     if o[p] == "file" and n[p] == "file"
                     and not filecmp.cmp(os.path.join(old, p),
                                         os.path.join(new, p), shallow=False))
    # symlink content differs (target string) -> changed too
    for p in sorted(set(o) & set(n)):
        if o[p] == "link" and n[p] == "link":
            if os.readlink(os.path.join(old, p)) != os.readlink(os.path.join(new, p)):
                if p not in changed:
                    changed.append(p)
    changed.sort()

    keep, excl = [], []
    for p in added + changed:
        why = excluded(p)
        (excl if why else keep).append((p, why) if why else p)

    # new dirs: parents of added files missing in old
    newdirs = set()
    for p in added:
        parts = p.split("/")[:-1]
        for i in range(1, len(parts) + 1):
            d = "/".join(parts[:i])
            if not os.path.isdir(os.path.join(old, d)):
                newdirs.add(d)

    def w(name, lines):
        with open(os.path.join(outdir, name), "w") as f:
            for line in lines:
                f.write(line + "\n")

    w("added.txt", added)
    w("removed.txt", removed)
    w("changed.txt", changed)
    w("excluded.txt", [f"{p}\t{why}" for p, why in sorted(excl)])
    w("newdirs.txt", sorted(newdirs))
    w("updates.txt", sorted(keep))
    print(f"added={len(added)} removed={len(removed)} changed={len(changed)} "
          f"excluded={len(excl)} updates={len(keep)} newdirs={len(newdirs)}")


if __name__ == "__main__":
    main()