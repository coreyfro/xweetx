#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Does every fix that goes into an image have a test?

    fixes.py

Compares the patches of our images with fixes.map. Exit status: 0 if every fix
has a test; 77 if some are marked "later"; 1 if a patch is missing from the
map, or the map names a patch or a test that doesn't exist.
"""
import glob
import os
import sys

FOLDERS = ['package', 'patches/buildroot', 'patches/global', 'patches/v0.2',
           'patches/linux-xo1', 'patches/linux-xo1-6', 'patches/linux-xo4']
HERE = os.path.dirname(os.path.abspath(__file__))
os.chdir(os.path.join(HERE, '../..'))

fixes = {path for folder in FOLDERS
         for path in glob.glob(folder + '/**/*.patch', recursive=True)
         if '/on-hold/' not in path}
tests = {line.split('|')[1].strip() for line in open(HERE + '/xweetx.list')
         if '|' in line and not line.startswith('#')}
wrong, later, seen = [], [], set()

for line in open(HERE + '/fixes.map'):
    if '|' not in line or line.startswith('#'):
        continue
    pattern, test = (part.strip() for part in line.split('|'))
    found = fixes.intersection(glob.glob(pattern)) - seen
    seen |= found
    if not found:
        wrong.append('no such patch: ' + pattern)
    if test == 'later':
        later += sorted(found)
    elif test != 'build' and test not in tests:
        wrong.append('no such test: ' + test)

wrong += ['not in fixes.map: ' + path for path in sorted(fixes - seen)]
print('%d fixes, %d without a test:' % (len(fixes), len(later)))
print('\n'.join('  ' + path for path in later))
if wrong:
    sys.exit('\n'.join(wrong))
sys.exit(77 if later else 0)
