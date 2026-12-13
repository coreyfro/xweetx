#!/usr/bin/env python3
"""C4 tables: top-20 by cumulative + top-15 by self, per run; totals + variance."""
import re, os

d = os.path.dirname(os.path.abspath(__file__))
pat = re.compile(r'^import time:\s+(\d+) \|\s+(\d+) \|\s+(\S+)')

def parse(fn):
    rows = []
    with open(os.path.join(d, fn)) as f:
        for line in f:
            m = pat.match(line)
            if m:
                rows.append((int(m.group(1)), int(m.group(2)), m.group(3)))
    return rows

def table(rows, key_idx, n=20):
    top = sorted(rows, key=lambda r: -r[key_idx])[:n]
    out = []
    for i, (s, c, p) in enumerate(top, 1):
        out.append(f"| {i} | `{p}` | {c/1e6:.3f} | {s/1e6:.3f} |")
    return "\n".join(out)

TARGETS = {
    'Calculate': ['c4-calc.txt', 'c4-calc2.txt'],
    'jarabe (shell)': ['c4-jarabe2.txt', 'c4-jarabe3.txt'],
}

for name, files in TARGETS.items():
    print(f"\n########## {name} ##########")
    runs = {}
    for fn in files:
        rows = parse(fn)
        total = max(rows, key=lambda r: r[1])
        runs[fn] = rows
        print(f"\n--- {fn}: {len(rows)} modules, top-level total = {total[1]/1e6:.2f} s (self {total[0]/1e6:.3f} s)")
        print(f"\nTOP 20 BY CUMULATIVE ({fn}):")
        print("| # | package | cumulative (s) | self (s) |")
        print("|---|---|---|---|")
        print(table(rows, 1))
        print(f"\nTOP 15 BY SELF ({fn}):")
        print("| # | package | self (s) | cumulative (s) |")
        print("|---|---|---|---|")
        top = sorted(rows, key=lambda r: -r[0])[:15]
        for i, (s, c, p) in enumerate(top, 1):
            print(f"| {i} | `{p}` | {s/1e6:.3f} | {c/1e6:.3f} |")
    # variance between the two runs
    if len(files) == 2:
        a, b = runs[files[0]], runs[files[1]]
        da = {p: (s, c) for s, c, p in a}
        db = {p: (s, c) for s, c, p in b}
        ta = max(x[1] for x in a); tb = max(x[1] for x in b)
        print(f"\nVARIANCE: total {ta/1e6:.2f}s vs {tb/1e6:.2f}s ({abs(ta-tb)/1e6:.2f}s, {100*abs(ta-tb)/max(ta,tb):.1f}%)")
        # biggest cumulative deltas
        common = set(da) & set(db)
        deltas = sorted(((p, db[p][1]-da[p][1]) for p in common), key=lambda x: -abs(x[1]))[:8]
        print("biggest cumulative deltas (run2-run1):")
        for p, dv in deltas:
            print(f"  {p}: {da[p][1]/1e6:.3f} -> {db[p][1]/1e6:.3f} ({dv/1e6:+.3f} s)")
