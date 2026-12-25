#!/usr/bin/env python3
"""K43 analysis: medians per activity x arm, keep-rule checks, memory table.
Input: launches.csv, memory.csv, zstart.csv (collected from the card)."""
import csv, statistics, sys, json

EV = sys.argv[1] if len(sys.argv) > 1 else "."

rows = list(csv.DictReader(open(f"{EV}/launches.csv")))
ok = [r for r in rows if r["fail"] == "ok"]
miss = [r for r in rows if r["hit"] == "MISS"]
fails = [r for r in rows if r["fail"] not in ("ok", "")]

ARMS = ["plain", "z02", "z03"]
ACTS = ["Calculate", "Write", "Paint", "TurtleBlocks"]

print(f"rows={len(rows)} ok={len(ok)} MISS={len(miss)} fails={len(fails)}")
for r in fails:
    print("  FAIL ROW:", r)
for r in miss:
    print("  MISS ROW:", r)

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

print("\n== keep rule 1: 0.3 at least 5% faster than 0.2 on every activity's median ==")
allpass = True
for a in ACTS:
    if (a, "z02") in med and (a, "z03") in med:
        m2, m3 = med[(a, "z02")][0], med[(a, "z03")][0]
        gain = (m2 - m3) / m2 * 100
        verdict = "PASS" if m3 <= 0.95 * m2 else "FAIL"
        if verdict == "FAIL":
            allpass = False
        print(f"  {a:12s} z02={m2:.2f}s z03={m3:.2f}s gain={gain:.1f}%  {verdict}")
    else:
        allpass = False
        print(f"  {a:12s} missing data  FAIL")
print(f"  RULE 1: {'PASS' if allpass else 'FAIL'}")

print("\n== separation (min/max overlap per activity, z02 vs z03) ==")
for a in ACTS:
    if (a, "z02") in med and (a, "z03") in med:
        mn2 = med[(a, "z02")][1]
        mx3 = med[(a, "z03")][2]
        print(f"  {a:12s} z03 max={mx3:.2f} vs z02 min={mn2:.2f} -> {'separated' if mx3 < mn2 else 'OVERLAP'}")

print("\n== pooled medians ==")
for arm in ARMS:
    vals = [float(r["seconds"]) for r in ok if r["arm"] == arm]
    if vals:
        print(f"  {arm:6s} n={len(vals)} med={statistics.median(vals):.2f} [{min(vals):.2f},{max(vals):.2f}]")

print("\n== cpu@mapped and wall-minus-cpu (ok rows) ==")
for arm in ARMS:
    cpu = [float(r["cpu_s_at_mapped"]) for r in ok if r["arm"] == arm and r["cpu_s_at_mapped"] not in ("NA", "")]
    dlt = [float(r["delta_s"]) for r in ok if r["arm"] == arm and r["delta_s"] not in ("NA", "")]
    if cpu:
        print(f"  {arm:6s} cpu med={statistics.median(cpu):.2f}s  dlt med={statistics.median(dlt):.2f}s  n={len(cpu)}")

# ---- memory ----
print("\n== memory scenarios ==")
try:
    mem = list(csv.DictReader(open(f"{EV}/memory.csv")))
    print(f"  {'label':8s} {'arm':6s} {'MemAvail(pre)':>14s} {'MemAvail(main)':>14s} {'zygPSS(pre)':>11s} {'zygPSS(main)':>12s} {'swapFree(main)':>14s} {'pswpout(main)':>13s}")
    for i in range(0, len(mem), 2):
        pre, main = mem[i], mem[i + 1] if i + 1 < len(mem) else mem[i]
        ma_pre = int(pre["MemAvailable_kB"]) / 1024
        ma_main = int(main["MemAvailable_kB"]) / 1024
        print(f"  {pre['label']:8s} {pre['arm']:6s} {ma_pre:12.1f}MB {ma_main:12.1f}MB {pre['zygotePSS_kB']:>10s} {main['zygotePSS_kB']:>11s} {int(main['SwapFree_kB'])/1024:12.1f}MB {main['pswpout']:>13s}")
    print("\n== keep rule 2: >= 90 MB available with Calculate+Write open ==")
    for m in mem:
        if m["label"].endswith("-pre"):
            continue
        ma = int(m["MemAvailable_kB"]) / 1024
        v = "PASS" if ma >= 90 else "FAIL"
        print(f"  {m['label']:8s} ({m['arm']}): {ma:.1f} MB  {v}")
except FileNotFoundError:
    print("  (no memory.csv)")

# ---- zstart ----
print("\n== zygote start times ==")
try:
    z = list(csv.DictReader(open(f"{EV}/zstart.csv")))
    for v in ("0.2", "0.3"):
        vals = [float(r["start_s"]) for r in z if r["version"] == v]
        mods = {r["preload_modules"] for r in z if r["version"] == v}
        cls = {r["class"] for r in z if r["version"] == v}
        if vals:
            print(f"  {v}: med={statistics.median(vals):.2f}s [{min(vals):.2f},{max(vals):.2f}] n={len(vals)} modules={mods} class={cls}")
except FileNotFoundError:
    print("  (no zstart.csv)")