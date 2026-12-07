#!/usr/bin/env python3
"""Build patch 0001 for sugar3-artwork 0.122: make icon-naming-utils optional.

Mirrors the frozen classic track's
package/sugar-artwork/0001-make-icon-slicer-gtk3-and-icon-naming-utils-optional.patch
(proven on XO-1 hardware): without icon-naming-utils, ICONMAP becomes `true`
and the legacy gtk stock icon-name symlink aliases are skipped. The 0.122
configure.ac block is textually identical to the classic one, so the change
carries over unchanged. icon-name-mapping is a perl script that only creates
those symlinks (XML::Simple + XML::Parser, neither present on the build host);
sugar 0.122 references almost no gtk-* icon names and the four most common
aliases are symlinked explicitly by icons/scalable/actions/Makefile.am.

Run on smarty in a fresh extraction of sugar3-artwork v0.122.
Usage: gen-artwork-0001-patch.py <extraction-dir> <patch-outdir>
"""
import os
import shutil
import subprocess
import sys

workdir, outdir = sys.argv[1], sys.argv[2]
os.chdir(workdir)
assert os.path.isfile("configure.ac"), "not a sugar-artwork extraction root"

p = "configure.ac"
s = open(p).read()
shutil.copy(p, p + ".orig")

old = (
    "   AC_MSG_RESULT([no])\n"
    "   AC_MSG_ERROR([icon-naming-utils >= $ICON_NAMING_UTILS_REQUIRED is required to build\n"
    "                 and install the icon theme])\n"
)
new = (
    "   AC_MSG_RESULT([no: legacy icon-name aliases will not be installed])\n"
    "   ICONMAP=true\n"
    "   AC_SUBST(ICONMAP)\n"
)
n = s.count(old)
assert n == 1, f"icon-naming error block found {n}x, expected exactly 1"
open(p, "w").write(s.replace(old, new))
print("0001: icon-naming-utils hard error -> ICONMAP=true fallback")

r = subprocess.run(
    ["diff", "-u", "--label", f"a/{p}", "--label", f"b/{p}", p + ".orig", p],
    capture_output=True,
    text=True,
)
assert r.stdout, "empty diff"
os.makedirs(outdir, exist_ok=True)
path = os.path.join(outdir, "0001-icon-naming-utils-optional.patch")
open(path, "w").write(r.stdout)
os.remove(p + ".orig")
print(f"wrote {path} ({len(r.stdout.splitlines())} lines)")