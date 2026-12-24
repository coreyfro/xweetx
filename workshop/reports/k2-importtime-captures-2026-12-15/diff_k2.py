#!/usr/bin/env python3
"""K2 follow-up: where does the time go? Per-module self-time diff between
with/without arms, plus position-wise cumulative trace."""
import os, re

CAP = os.path.join(os.path.dirname(os.path.abspath(__file__)), "captures")
LINE = re.compile(r"^import time:\s+(\d+)\s+\|\s+(\d+)\s+\|\s+(\S+)\s*$")

def parse(path):
    rows = []
    with open(path) as f:
        for ln in f:
            m = LINE.match(ln.rstrip("\n"))
            if m:
                rows.append((int(m.group(1)), int(m.group(2)), m.group(3)))
    return rows

def cmp_pair(prefix, target_note):
    w = parse(os.path.join(CAP, f"k2-{prefix}-with-2.txt"))
    wo = parse(os.path.join(CAP, f"k2-{prefix}-without-2.txt"))
    wmap = {r[2]: r for r in w}
    womap = {r[2]: r for r in wo}
    print(f"== {prefix} (run 2 pair) {target_note} ==")
    only_wo = [m for m in womap if m not in wmap]
    only_w = [m for m in wmap if m not in womap]
    print(f"  modules only in WITHOUT: {[(m, womap[m][0], womap[m][1]) for m in only_wo]}")
    print(f"  modules only in WITH:    {[(m, wmap[m][0], wmap[m][1]) for m in only_w]}")
    diffs = []
    for m in womap:
        if m in wmap:
            d = wmap[m][0] - womap[m][0]  # with self - without self
            if abs(d) > 20000:  # >20 ms
                diffs.append((d, m, womap[m][0], wmap[m][0]))
    diffs.sort(reverse=True)
    print("  self-time deltas >20ms (with - without), us:")
    for d, m, a, b in diffs[:12]:
        print(f"    {d:+9,}  {m:40s} without={a:>9,} with={b:>9,}")
    tot_w = sum(r[0] for r in w); tot_wo = sum(r[0] for r in wo)
    print(f"  self-sums: with={tot_w:,}  without={tot_wo:,}  delta(with-without)={tot_w-tot_wo:+,}")
    # position-wise cumulative trace: first divergence point
    print("  first 6 positions around the _colorize region (pos, with, without):")
    for i in range(68, 78):
        if i < len(w) and i < len(wo):
            print(f"    {i:3d}  with={w[i][1]:>10,} {w[i][2][:30]:30s} | without={wo[i][1]:>10,} {wo[i][2][:30]}")
    print()

cmp_pair("calc", "Calculate")
cmp_pair("jarabe", "jarabe.main harness")