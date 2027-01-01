#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Run patches/upstream-drafts/sugar/test-fixes.py on the sources of an image.

    sugar-fixes.py BUILD

BUILD is Buildroot's build/ folder. The test wants each project in a folder of its
own name, so give it links.
"key" is left out: our image has a longer fix, for which the test isn't made
(the first start on a virtual XO shows whether the key works).
"""
import glob
import os
import subprocess
import sys
import tempfile

NAMES = {'sugar': 'sugar3-[0-9]*',
         'sugar-toolkit-gtk3': 'sugar-toolkit-gtk3-[0-9]*',
         'calculate-activity': 'sugar-activity-calculate-*',
         'turtleart-activity': 'sugar-activity-turtleart-*'}
BUGS = ['network', 'unknown_bundle', 'open_twice', 'digits', 'right_to_left',
        'numbers', 'share_with_a_color', 'friend_without_a_color',
        'process_title']
HERE = os.path.dirname(os.path.abspath(__file__))
TEST = os.path.join(HERE, '../../patches/upstream-drafts/sugar/test-fixes.py')

with tempfile.TemporaryDirectory() as folder:
    for name, pattern in NAMES.items():
        found = glob.glob(os.path.join(sys.argv[1], pattern))
        if len(found) != 1:
            sys.exit('%s: expected one folder, found %s' % (pattern, found))
        os.symlink(os.path.abspath(found[0]), os.path.join(folder, name))
    sys.exit(subprocess.call([sys.executable, TEST, folder] + BUGS))
