#!/usr/bin/env python3
"""Build patch 0005 for python3-xapian (xapian-bindings 1.4.30).

Run on smarty in an extraction that already has 0001-0004 applied.

  0005 python3/Makefile.in: install-data-local unconditionally copies the
       sphinx-generated docs/html into $(docdir)/python3. The cross build
       never generates those docs (0001 makes the sphinx check non-fatal and
       there is no sphinx for the host interpreter), so the cp fails with
       "cannot stat './docs/html'" and the target-install stage aborts even
       though every real artifact (.so, .py, .pyc) installed fine. Guard the
       copy with a directory test.

Usage: gen-xapian-py3-patch-0005.py <extraction-dir> <patch-outdir>
"""
import os
import shutil
import subprocess
import sys

workdir, outdir = sys.argv[1], sys.argv[2]
os.chdir(workdir)
assert os.path.isdir("python3"), "not an xapian-bindings extraction root"

p = "python3/Makefile.in"
s = open(p).read()
shutil.copy(p, p + ".orig")

old = (
    "\tcp -R -p `test -r docs/html || echo '$(srcdir)/'`docs/html "
    "'$(DESTDIR)$(docdir)/python3'"
)
new = (
    "\tif test -d docs/html; then cp -R -p `test -r docs/html || echo "
    "'$(srcdir)/'`docs/html '$(DESTDIR)$(docdir)/python3'; fi"
)
n = s.count(old)
assert n == 1, f"0005: install-data-local cp found {n}x, expected exactly 1"
open(p, "w").write(s.replace(old, new))
print("0005: install-data-local docs copy now conditional")

r = subprocess.run(
    ["diff", "-u", "--label", f"a/{p}", "--label", f"b/{p}", p + ".orig", p],
    capture_output=True,
    text=True,
)
assert r.stdout, "empty diff"
os.makedirs(outdir, exist_ok=True)
path = os.path.join(outdir, "0005-docs-html-optional.patch")
open(path, "w").write(r.stdout)
os.remove(p + ".orig")
print(f"wrote {path} ({len(r.stdout.splitlines())} lines)")