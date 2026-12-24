#!/usr/bin/python3
"""D59 name lookup — print stats entries whose func name matches any
substring given on the command line. Usage: d59-names.py <profile> n1 n2 ..."""
import pstats
import sys

path = sys.argv[1]
pats = [p.lower() for p in sys.argv[2:]]
s = pstats.Stats(path)
rows = []
for key, v in s.stats.items():
    fname, lineno, name = key
    if any(p in name.lower() for p in pats):
        cc, nc, tt, ct, callers = v
        rows.append((ct, tt, nc, name, fname, lineno))
for ct, tt, nc, name, fname, lineno in sorted(rows, reverse=True)[:40]:
    print('%8.3f cum %8.3f self %7d nc  %-40s %s:%d'
          % (ct, tt, nc, name, fname, lineno))