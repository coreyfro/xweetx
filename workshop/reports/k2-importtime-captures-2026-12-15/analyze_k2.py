#!/usr/bin/env python3
"""K2 analysis: parse importtime captures, compute with/without deltas for the
lazy-_colorize traceback patch decision (A-60 drop rule: <0.5 s/process = drop)."""
import os, re, sys

CAP = os.path.join(os.path.dirname(os.path.abspath(__file__)), "captures")
LINE = re.compile(r"^import time:\s+(\d+)\s+\|\s+(\d+)\s+\|\s+(\S+)\s*$")

def parse(path):
    rows = []
    with open(path) as f:
        for i, ln in enumerate(f):
            m = LINE.match(ln.rstrip("\n"))
            if m:
                rows.append((i, int(m.group(1)), int(m.group(2)), m.group(3)))
    return rows

def summarize(path):
    rows = parse(path)
    if not rows:
        return None
    self_sum = sum(r[1] for r in rows)
    top = max(rows, key=lambda r: r[2])  # largest cumulative = top-level total
    colorize = [r for r in rows if r[3] == "_colorize"]
    # modules imported at/after the top-level line's position are post-completion
    # (e.g. the lazy _colorize firing while the crash traceback prints)
    post = [r for r in colorize if r[0] > top[0]]
    return {
        "n_modules": len(rows),
        "self_sum_us": self_sum,
        "top_name": top[3],
        "top_cum_us": top[2],
        "colorize": [(r[0], r[1], r[2], r[0] > top[0]) for r in colorize],
        "post_top_colorize_cum_us": sum(r[2] for r in post),
    }

def mean(xs): return sum(xs) / len(xs)

def report(target, prefix):
    arms = {}
    for arm in ("with", "without"):
        sums = []
        for n in (1, 2, 3):
            p = os.path.join(CAP, f"k2-{prefix}-{arm}-{n}.txt")
            s = summarize(p)
            assert s, p
            sums.append(s)
        arms[arm] = sums
    print(f"== {target} ==")
    for arm in ("with", "without"):
        cums = [s["top_cum_us"] for s in arms[arm]]
        mods = [s["n_modules"] for s in arms[arm]]
        col = arms[arm][0]["colorize"]
        postcum = [s["post_top_colorize_cum_us"] for s in arms[arm]]
        print(f"  {arm:8s}: top_cum us per run = {cums}  mean={mean(cums):,.0f}  "
              f"spread={(max(cums)-min(cums)):,}")
        print(f"           modules/run = {mods}  top={arms[arm][0]['top_name']}")
        print(f"           _colorize lines (pos,self,cum,post_top) = {col}  post_top_cum={postcum}")
    d = mean([s["top_cum_us"] for s in arms["without"]]) - mean([s["top_cum_us"] for s in arms["with"]])
    print(f"  DELTA (without - with), top-level cumulative: {d:+,.0f} us = {d/1e6:+.3f} s")
    # also self-sum delta (cross-check; includes post-top lazy import in 'with')
    ds = mean([s["self_sum_us"] for s in arms["without"]]) - mean([s["self_sum_us"] for s in arms["with"]])
    print(f"  DELTA self-sum cross-check: {ds/1e6:+.3f} s")
    return d

d_calc = report("Calculate (import calculate)", "calc")
d_jar = report("jarabe.main (harness, headless crash expected)", "jarabe")

print()
print("A-60 drop rule (<0.5 s per process = drop):")
for name, d in (("calculate", d_calc), ("jarabe.main", d_jar)):
    verdict = "KEEP (>= 0.5 s)" if d >= 0.5e6 else "DROP (< 0.5 s)"
    print(f"  {name}: {d/1e6:+.3f} s -> {verdict}")