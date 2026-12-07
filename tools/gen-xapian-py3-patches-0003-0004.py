#!/usr/bin/env python3
"""Build patches 0003/0004 for python3-xapian (xapian-bindings 1.4.30).

Run on smarty. Expects a fresh extraction of xapian-bindings-1.4.30 with
0001/0002 already applied (buildroot applies package patches in numeric
order, so the new patches must land on that state).

  0003 python3/Makefile.in: the build-time bytecompile rules run
       `$(PYTHON3) -c 'import _xapian'` as a smoke test. In a cross build
       $(PYTHON3) is the build host's interpreter and can never load the
       target's 32-bit extension ("wrong ELF class: ELFCLASS32"). Replace
       the import smoke tests with compileall, which writes the same .pyc
       artifacts (pkgpylib_DATA installs them) without importing:
       bytecode is arch-independent and the host's cpython-314 cache tag
       equals the target's. Verified live 2026-12-07:
         compileall -o 0 -> __init__.cpython-314.pyc        (exact)
         compileall -o 1 -> __init__.cpython-314.opt-1.pyc  (exact)

  0004 configure: PYTHON3_EXT_SUFFIX is queried from $PYTHON3 (the host
       interpreter), yielding .cpython-314-x86_64-linux-gnu.so while the
       extension itself is compiled for i586. Honour an already-set
       PYTHON3_EXT_SUFFIX; the recipe derives it from the target's staged
       _sysconfigdata (__linux_i386-linux-musl.py ->
       .cpython-314-i386-linux-musl.so).

Usage: gen-xapian-py3-patches-0003-0004.py <extraction-dir> <patch-outdir>
"""
import os
import re
import shutil
import subprocess
import sys

workdir, outdir = sys.argv[1], sys.argv[2]
os.chdir(workdir)
assert os.path.isdir("python3"), "not an xapian-bindings extraction root"

# ---------- 0003: python3/Makefile.in ----------
p = "python3/Makefile.in"
s = open(p).read()
shutil.copy(p, p + ".orig")

old_rules = (
    "xapian/__pycache__/__init__.@PYTHON3_CACHE_TAG@.pyc: xapian/__init__.py "
    "xapian/_xapian$(PYTHON3_EXT_SUFFIX)\n"
    "\t$(MACOS_SIP_HACK_ENV) PYTHONOPTIMIZE= $(PYTHON3) -c "
    "'import os;os.chdir(\"xapian\");import _xapian'\n"
    "\t$(MACOS_SIP_HACK_ENV) PYTHONOPTIMIZE= $(PYTHON3) -c 'import xapian'\n"
    "\n"
    "xapian/__pycache__/__init__.@PYTHON3_CACHE_OPT1_EXT@: xapian/__init__.py "
    "xapian/_xapian$(PYTHON3_EXT_SUFFIX)\n"
    "\t$(MACOS_SIP_HACK_ENV) $(PYTHON3) -O -c "
    "'import os;os.chdir(\"xapian\");import _xapian'\n"
    "\t$(MACOS_SIP_HACK_ENV) $(PYTHON3) -O -c 'import xapian'"
)
new_rules = (
    "# BEETX/OLPC cross-build note (patch 0003): the import smoke tests are\n"
    "# replaced by compileall. $(PYTHON3) is the build host's interpreter and\n"
    "# can never import the target's 32-bit _xapian extension (ELFCLASS32 vs\n"
    "# the host's ELFCLASS64); compileall writes the same .pyc artifacts\n"
    "# without importing (bytecode is arch-independent, and the cpython-314\n"
    "# cache tag matches the target's).\n"
    "xapian/__pycache__/__init__.@PYTHON3_CACHE_TAG@.pyc: xapian/__init__.py\n"
    "\t$(PYTHON3) -m compileall -q -o 0 xapian/__init__.py\n"
    "\n"
    "xapian/__pycache__/__init__.@PYTHON3_CACHE_OPT1_EXT@: xapian/__init__.py\n"
    "\t$(PYTHON3) -m compileall -q -o 1 xapian/__init__.py"
)
n = s.count(old_rules)
assert n == 1, f"0003: rule block found {n}x, expected exactly 1"
open(p, "w").write(s.replace(old_rules, new_rules))
print("0003: Makefile.in bytecompile rules replaced with compileall")

# ---------- 0004: configure ----------
p = "configure"
s = open(p).read()
shutil.copy(p, p + ".orig")
pat = re.compile(
    r"^(\t*)PYTHON3_EXT_SUFFIX=`\$PYTHON3 -c 'import sysconfig;"
    r"print\(sysconfig\.get_config_var\(\"EXT_SUFFIX\"\)\)'`$",
    re.M,
)
hits = pat.findall(s)
assert len(hits) == 1, f"0004: EXT_SUFFIX query found {len(hits)}x, expected 1"


def rep(mo):
    tabs = mo.group(1)
    return tabs + 'test -n "$PYTHON3_EXT_SUFFIX" || ' + mo.group(0)[len(tabs):]


open(p, "w").write(pat.sub(rep, s))
print("0004: configure now honours a pre-set PYTHON3_EXT_SUFFIX")

# ---------- emit unified diffs (a/ b/ labels for patch -p1) ----------
os.makedirs(outdir, exist_ok=True)
for rel, name in [
    ("python3/Makefile.in", "0003-compileall-pyc-cross-safe.patch"),
    ("configure", "0004-honor-preset-python3-ext-suffix.patch"),
]:
    orig = rel + ".orig"
    r = subprocess.run(
        ["diff", "-u", "--label", f"a/{rel}", "--label", f"b/{rel}", orig, rel],
        capture_output=True,
        text=True,
    )
    assert r.stdout, f"empty diff for {rel}"
    path = os.path.join(outdir, name)
    open(path, "w").write(r.stdout)
    os.remove(orig)
    print(f"wrote {path} ({len(r.stdout.splitlines())} lines)")