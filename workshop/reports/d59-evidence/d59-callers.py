#!/usr/bin/python3
"""D59 caller attribution — who drives the big import-time mechanisms
(__build_class__, re._compile, gi get_name, marshal.loads, posix.stat).
Usage: d59-callers.py <profile.bin> [funcname-substr ...]"""
import pstats
import sys

path = sys.argv[1]
pats = sys.argv[2:] or ['__build_class__', '_compile', 'get_name',
                        'marshal.loads', 'stat', 'read']
s = pstats.Stats(path)
for key, v in s.stats.items():
    fname, lineno, name = key
    if not any(p in name for p in pats):
        continue
    cc, nc, tt, ct, callers = v
    if nc < 20:
        continue
    print('== %s %s:%d  nc=%d tt=%.3f ==' % (name, fname, lineno, nc, tt))
    items = sorted(callers.items(), key=lambda kv: -kv[1][0])[:8]
    for ck, vals in items:
        print('   %6d  <- %s:%d %s' % (vals[0], ck[0], ck[1], ck[2]))
    print()