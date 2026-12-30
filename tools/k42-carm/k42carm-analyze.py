#!/usr/bin/env python3
"""K42-C-arm analysis: the C client vs the Python client on zygote 0.3.
Input: launches.csv (collected from the card). Columns:
act,arm,note,seconds,hit,act_pid,cpu_s_at_mapped,delta_s,fail
Arms: py = D26 Python client, c = the C client (N67). No keep rule is set
for this comparison (N67's row asks for the matrix, not a threshold): the
output is medians, spread, separation, histograms and the wall-CPU gap
(the client overhead the C binary should remove)."""
import csv, statistics, sys

EV = sys.argv[1] if len(sys.argv) > 1 else "."

rows = list(csv.DictReader(open(f"{EV}/launches.csv")))
ok = [r for r in rows if r["fail"] == "ok" and r["note"] != "smoke"]
smoke = [r for r in rows if r["note"] == "smoke"]
miss = [r for r in rows if r["hit"] == "MISS"]
fails = [r for r in rows if r["fail"] not in ("ok", "")]

ARMS = ["py", "c"]
ACTS = ["Calculate", "Write", "Paint", "TurtleBlocks"]

print(f"rows={len(rows)} ok={len(ok)} MISS={len(miss)} fails={len(fails)} smoke={len(smoke)}")
for r in fails:
    print("  FAIL ROW:", r)
for r in miss:
    print("  MISS ROW:", r)
for r in smoke:
    print(f"  SMOKE {r['act']} {r['arm']}: s={r['seconds']} hit={r['hit']} cpu={r['cpu_s_at_mapped']}")

print("\n== per-activity medians (seconds, READY->MAPPED) ==")
med = {}
for a in ACTS:
    line = [f"{a:12s}"]
    for arm in ARMS:
        vals = [float(r["seconds"]) for r in ok if r["act"] == a and r["arm"] == arm]
        if vals:
            med[(a, arm)] = (statistics.median(vals), min(vals), max(vals), len(vals))
            line.append(f"{arm}: n={len(vals)} med={statistics.median(vals):.2f} [{min(vals):.2f},{max(vals):.2f}]")
        else:
            line.append(f"{arm}: n=0")
    print("  " + " | ".join(line))

print("\n== pooled per arm ==")
pooled = {}
for arm in ARMS:
    vals = [float(r["seconds"]) for r in ok if r["arm"] == arm]
    cpus = [float(r["cpu_s_at_mapped"]) for r in ok if r["arm"] == arm and r["cpu_s_at_mapped"] not in ("NA", "")]
    gaps = [float(r["seconds"]) - float(r["cpu_s_at_mapped"])
            for r in ok if r["arm"] == arm and r["cpu_s_at_mapped"] not in ("NA", "")]
    if vals:
        pooled[arm] = (statistics.median(vals), min(vals), max(vals), len(vals))
        m = statistics.median(vals)
        out = (f"  {arm}: n={len(vals)} med={m:.2f} [{min(vals):.2f},{max(vals):.2f}]"
               f" cpu@mapped med={statistics.median(cpus):.2f}" if cpus else "")
        if gaps:
            out += f" wall-CPU med={statistics.median(gaps):.2f}"
        print(out)
if "py" in pooled and "c" in pooled:
    mp, mc = pooled["py"][0], pooled["c"][0]
    gain = (mp - mc) / mp * 100
    sep = "complete separation (c max < py min)" if pooled["c"][2] < pooled["py"][1] else "overlap"
    print(f"  C-vs-py: {mp:.2f} -> {mc:.2f} s = {mp-mc:+.2f} s ({gain:+.1f} %); {sep}")

print("\n== separation per activity (c max vs py min) ==")
for a in ACTS:
    if (a, "py") in med and (a, "c") in med:
        pmin = med[(a, "py")][1]
        cmax = med[(a, "c")][2]
        pm, cm = med[(a, "py")][0], med[(a, "c")][0]
        print(f"  {a:12s} py med={pm:.2f} min={pmin:.2f} | c med={cm:.2f} max={cmax:.2f} | "
              f"{'COMPLETE SEPARATION' if cmax < pmin else 'overlap'} gain={(pm-cm)/pm*100:.1f}%")

print("\n== histograms (0.5 s bins, per arm) ==")
for arm in ARMS:
    vals = sorted(float(r["seconds"]) for r in ok if r["arm"] == arm)
    if not vals:
        continue
    lo = int(vals[0] * 2) / 2
    hi = int(vals[-1] * 2) / 2 + 0.5
    print(f"  {arm}:")
    b = lo
    while b < hi:
        n = sum(1 for v in vals if b <= v < b + 0.5)
        if n:
            print(f"    [{b:5.1f},{b+0.5:5.1f}) {'#' * n} {n}")
        b += 0.5