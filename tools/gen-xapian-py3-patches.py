#!/usr/bin/env python3
"""Generate the two python3-xapian configure/Makefile patches (WP-18 step 2).

Mirrors package/python2-xapian/0001 (sphinx check non-fatal) and 0002
(honor a pre-set PYTHON2_INC -> here PYTHON3_INC), generated with diff so
the hunk headers are exact. Then dry-runs both patches, sequentially, on a
fresh extraction, the way buildroot applies them (from the source root).
"""
import os
import re
import shutil
import subprocess

HOME = os.path.expanduser('~')
DL = f'{HOME}/Build/dl/python3-xapian/xapian-bindings-1.4.30.tar.xz'
W = '/tmp/wp18/xpatch'
OUT = '/tmp/wp18/xpatches'
CONF = 'xapian-bindings-1.4.30/configure'
MIN = 'xapian-bindings-1.4.30/python3/Makefile.in'

os.makedirs(OUT, exist_ok=True)
subprocess.run(f'rm -rf {W} && mkdir -p {W}/orig {W}/new {W}/new2 {W}/verify',
               shell=True, check=True)
subprocess.run(f'tar -xJf {DL} -C {W}/orig {CONF} {MIN}', shell=True, check=True)
shutil.copytree(f'{W}/orig/xapian-bindings-1.4.30', f'{W}/new/xapian-bindings-1.4.30')
shutil.copytree(f'{W}/orig/xapian-bindings-1.4.30', f'{W}/new2/xapian-bindings-1.4.30')

# ---- 0001: sphinx check non-fatal + Makefile.in sphinxdocs empty ----
p = f'{W}/new/{CONF}'
lines = open(p).readlines()
idx = None
for i, l in enumerate(lines):
    if 'python3-sphinx' in l and 'result: no' in l:
        for j in (i + 1, i + 2, i + 3):
            if lines[j].strip() == 'python3_ok=no':
                idx = j
                break
    if idx is not None:
        break
assert idx is not None, 'FAIL: sphinx python3_ok=no not found'
lines[idx:idx + 1] = [
    '\t{ printf "%s\\n" "$as_me:${as_lineno-$LINENO}: result: no (docs skipped)" >&5\n',
    'printf "%s\\n" "no (docs skipped)" >&6; }\n',
]
open(p, 'w').writelines(lines)
print(f'0001 configure: replaced python3_ok=no at line {idx + 1}')

mp = f'{W}/new/{MIN}'
m = open(mp).read()
mm = re.search(r'^sphinxdocs\s*=.*$', m, re.M)
assert mm, 'FAIL: sphinxdocs line not found in python3/Makefile.in'
print('0001 Makefile.in original line:', repr(mm.group(0)))
m = m[:mm.start()] + 'sphinxdocs =' + m[mm.end():]
open(mp, 'w').write(m)

p1 = f'{OUT}/0001-python3-sphinx-nonfatal.patch'
with open(p1, 'w') as out:
    out.write(
        'do not let the sphinx docs check disable the python3 bindings\n'
        '\n'
        'xapian-bindings 1.4.30 python3 block: a missing host sphinx module\n'
        'clears python3_ok=no, silently dropping the bindings even though\n'
        'sphinx is only used for the (uninstalled) docs. Same pathology as\n'
        'python2-xapian/0001 fixed for the python2 block. Make the check\n'
        'non-fatal and empty sphinxdocs in python3/Makefile.in so all-local\n'
        'does not depend on docs/html/index.html.\n'
        '\n'
        'Written by Hermes (WP-18 step 2).\n')
    subprocess.run(f'diff -u --label a/configure --label b/configure '
                   f'{W}/orig/{CONF} {W}/new/{CONF}', shell=True, stdout=out)
    subprocess.run(f'diff -u --label a/python3/Makefile.in --label b/python3/Makefile.in '
                   f'{W}/orig/{MIN} {W}/new/{MIN}', shell=True, stdout=out)
print('wrote', p1, os.path.getsize(p1), 'bytes')

# ---- 0002: honor a pre-set PYTHON3_INC ----
p2 = f'{W}/new2/{CONF}'
lines = open(p2).readlines()
idx2 = None
for i, l in enumerate(lines):
    if l.lstrip().startswith('PYTHON3_INC=') and 'get_path("include")' in l:
        idx2 = i
        break
assert idx2 is not None, 'FAIL: PYTHON3_INC assignment not found'
lines[idx2:idx2 + 1] = [
    '\tif test -z "$PYTHON3_INC" ; then\n',
    lines[idx2],
    '\tfi\n',
]
open(p2, 'w').writelines(lines)
print(f'0002 configure: guarded PYTHON3_INC at line {idx2 + 1}')

p2f = f'{OUT}/0002-python3-inc-guard.patch'
with open(p2f, 'w') as out:
    out.write(
        'honor a pre-set PYTHON3_INC\n'
        '\n'
        'The python3 block overwrites PYTHON3_INC unconditionally with\n'
        'sysconfig.get_path("include") from $(PYTHON3) -- the HOST python3.\n'
        'For cross builds that is the wrong header set (host pyconfig.h\n'
        'asserts LONG_BIT against the host word size; xapian_wrap.cc for\n'
        'i586 dies with "LONG_BIT definition appears wrong for platform").\n'
        'PYTHON3_LIB is already honored-if-set a few lines below; do the\n'
        'same for PYTHON3_INC so the recipe PYTHON3_INC pointing at\n'
        '$(STAGING_DIR)/usr/include/python3.14 is used. Mirrors\n'
        'python2-xapian/0002.\n'
        '\n'
        'Written by Hermes (WP-18 step 2).\n')
    subprocess.run(f'diff -u --label a/configure --label b/configure '
                   f'{W}/orig/{CONF} {W}/new2/{CONF}', shell=True, stdout=out)
print('wrote', p2f, os.path.getsize(p2f), 'bytes')

# ---- dry-run: apply both sequentially the way buildroot does ----
subprocess.run(f'tar -xJf {DL} -C {W}/verify {CONF} {MIN}', shell=True, check=True)
r = subprocess.run(f'cd {W}/verify/xapian-bindings-1.4.30 && '
                   f'patch -p1 --no-backup-if-mismatch -i {p1} && '
                   f'patch -p1 --no-backup-if-mismatch -i {p2f} && echo DRYRUN_APPLIED',
                   shell=True, capture_output=True, text=True)
print(r.stdout, r.stderr)
vc = open(f'{W}/verify/{CONF}').read()
vm = open(f'{W}/verify/{MIN}').read()
assert 'no (docs skipped)' in vc, 'VERIFY FAIL: 0001 configure edit missing'
assert 'if test -z "$PYTHON3_INC" ; then' in vc, 'VERIFY FAIL: 0002 guard missing'
assert vc.count('python3_ok=no') == 1, f'VERIFY FAIL: python3_ok=no count = {vc.count("python3_ok=no")} (want 1, the too-old branch)'
assert 'sphinxdocs = docs/html/index.html' not in vm, 'VERIFY FAIL: sphinxdocs not cleared'
assert 'DRYRUN_APPLIED' in r.stdout, 'VERIFY FAIL: patches did not apply'
print('VERIFY_OK: both patches apply cleanly and contain the intended changes')
