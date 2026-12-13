#!/usr/bin/env python3
"""C4 analysis: parse python3 -X importtime captures, validate completeness, top-20 by cumulative."""
import re, os, sys

d = os.path.dirname(os.path.abspath(__file__))
pat = re.compile(r'^import time:\s+(\d+) \|\s+(\d+) \|\s+(\S+)')

def parse(fn):
    rows, other = [], []
    with open(os.path.join(d, fn)) as f:
        for i, line in enumerate(f, 1):
            m = pat.match(line)
            if m:
                rows.append({'self': int(m.group(1)), 'cum': int(m.group(2)),
                             'pkg': m.group(3), 'line': i, 'indent': len(line) - len(line.lstrip())})
            elif line.strip():
                other.append((i, line.rstrip()[:110]))
    return rows, other

FILES = ['c4-calc.txt', 'c4-calc2.txt', 'c4-jarabe.txt', 'c4-jarabe2.txt', 'c4-jarabe3.txt']

for fn in FILES:
    rows, other = parse(fn)
    print(f"== {fn}: {len(rows)} import lines, {len(other)} non-import lines")
    if rows:
        r = rows[-1]
        print(f"   first: cum={rows[0]['cum']} pkg={rows[0]['pkg']}")
        print(f"   last : indent={r['indent']} self={r['self']} cum={r['cum']} pkg={r['pkg']} (L{r['line']})")
        top = sorted(rows, key=lambda x: -x['cum'])[:5]
        print(f"   top5 by cum: {[(t['pkg'], round(t['cum']/1e6, 2)) for t in top]}")
    for i, txt in other[:5]:
        print(f"   non-import L{i}: {txt}")
    print()

# duplicate-run comparison for same target
def summ(fn):
    rows, _ = parse(fn)
    return {r['pkg']: (r['self'], r['cum']) for r in rows}

for a, b in [('c4-calc.txt', 'c4-calc2.txt'), ('c4-jarabe2.txt', 'c4-jarabe3.txt')]:
    sa, sb = summ(a), summ(b)
    common = set(sa) & set(sb)
    diffs = [(p, sa[p][1], sb[p][1]) for p in common if sa[p][1] != sb[p][1]]
    only_a, only_b = set(sa) - set(sb), set(sb) - set(sa)
    print(f"RUN COMPARE {a} vs {b}: common={len(common)} differing_cum={len(diffs)} only_{a}={len(only_a)} only_{b}={len(only_b)}")
    if only_a: print("   only in A:", sorted(only_a)[:8])
    if only_b: print("   only in B:", sorted(only_b)[:8])
