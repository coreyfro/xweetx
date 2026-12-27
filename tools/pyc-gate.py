#!/usr/bin/env python3
"""Check every compiled Python file of a new image against an old one.

    tools/pyc-gate.py OLD_ROOT NEW_ROOT

OLD_ROOT and NEW_ROOT are unpacked root filesystems (debugfs rdump keeps the
file times, which this needs). Prints:

  CODE    the code differs (the 16-byte header is ignored)
  ADDED / REMOVED
  STALE   in NEW_ROOT, a .pyc whose stamp doesn't fit the .py beside it.
          Python then compiles that .py again at every start, which is slow,
          and it means that the .pyc was made from another version of it.

  KNOWN   stale, but looked at and harmless (see the list below)

Exit 1 if anything is STALE, else 0. Read the CODE list yourself: it must be
exactly the files that were meant to change.
"""
import os
import struct
import sys

# Paint brings its own .pyc for this .py, which is empty: compiling nothing
# again costs nothing. The same in v0.1 (A-305).
KNOWN = {'usr/share/sugar/activities/Paint.activity/fill/xo_py3/__pycache__/'
         '__init__.cpython-314.pyc'}


def find(root):
    out = set()
    for d, dirs, files in os.walk(root):     # doesn't follow links (lib32)
        for f in files:
            p = os.path.join(d, f)
            if f.endswith('.pyc') and not os.path.islink(p):
                out.add(os.path.relpath(p, root))
    return out


def source(rel):
    d, f = os.path.split(rel)
    if os.path.basename(d) == '__pycache__':
        return os.path.join(os.path.dirname(d), f.split('.')[0] + '.py')
    return rel[:-1]


def read(root, rel):
    with open(os.path.join(root, rel), 'rb') as f:
        return f.read()


def main(old, new):
    a, b = find(old), find(new)
    if not a or not b:
        sys.exit('no .pyc files found: wrong directory?')
    header = same = checked = nosource = 0
    code, stale, known_stale = [], [], []
    for rel in sorted(a & b):
        x, y = read(old, rel), read(new, rel)
        if x == y:
            same += 1
        elif x[16:] == y[16:]:
            header += 1
        else:
            code.append(rel)
    for rel in sorted(b):
        py = os.path.join(new, source(rel))
        if not os.path.isfile(py):
            nosource += 1
            continue
        flags, mtime, size = struct.unpack('<III', read(new, rel)[4:16])
        if flags & 1:       # stamped with a hash of the source, not its time
            continue
        checked += 1
        st = os.stat(py)
        if (int(st.st_mtime) & 0xffffffff, st.st_size & 0xffffffff) != \
                (mtime, size):
            known = rel in KNOWN and st.st_size == 0
            (known_stale if known else stale).append(rel)
    for name, rels in (('CODE', code), ('ADDED', sorted(b - a)),
                       ('REMOVED', sorted(a - b)), ('STALE', stale),
                       ('KNOWN', known_stale)):
        for rel in rels:
            print('%-8s%s' % (name, rel))
    print('%d the same, %d only the header, %d code, %d added, %d removed' %
          (same, header, len(code), len(b - a), len(a - b)))
    print('%d stamps checked against their .py, %d stale; %d without a .py' %
          (checked, len(stale), nosource))
    return 1 if stale else 0


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    sys.exit(main(*sys.argv[1:]))
