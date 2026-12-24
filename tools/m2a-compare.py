#!/usr/bin/env python3
"""m2a-compare.py -- M2a A/B: parse our run measurements, compare to the stock 11.3 recon.

Reads every workshop/reports/baseline-raw/ours-*/run*-measurement.txt (the `bench_*` key=value rows
written by tools/xo-bench.sh), computes the per-row MEDIAN across our runs, and prints a
markdown comparison against the stock OLPC OS 11.3.0 baseline from recon 2026-11-09.

Stock numbers are hardcoded from the recon archive (read-only, already in the repo):
  workshop/recon/2026-11-09/xo-recon2-xo-1-*/16_bench.txt  (awk/py/md5/sha1/sha256/dd)
  workshop/recon/2026-11-09/xo-recon2-xo-1-*/03_memory.txt (mem_used via the SPEC formula)

Usage: python3 m2a-compare.py [repo_root]
Re-run after each new run lands; it picks up whatever ours-* files exist.
"""
import os
import re
import sys
import glob
import statistics

REPO = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/Build/Apps/xweetx")

# --- Stock OLPC OS 11.3.0 build 883, kernel 2.6.35, Sugar 0.94.1 (recon 2026-11-09) ---
# mem_used uses the SPEC formula MemTotal-MemFree-Buffers-Cached = 231460-12996-0-95392.
# Stock's Buffers reads 0, so this equals the architect's "MemTotal-MemFree-Cached" figure.
STOCK = {
    "mem_used_kb":    123072,
    "awk_loop_s":     8.84,
    "py_loop_s":      10.80,
    "py_start_x5_s":  1.87,
    "md5_64mb_s":     2.77,
    "sha1_64mb_s":    6.95,
    "sha256_64mb_s":  12.80,
    "dd_zero_mbps":   576,
}

# (key, label, better)  better = which direction wins
ROWS = [
    ("mem_used_kb",   "Mem used, SPEC formula (kB)",  "lower"),
    ("awk_loop_s",    "awk loop 2e6 (s)",             "lower"),
    ("py_loop_s",     "Python loop 1e6 (s)",          "lower"),
    ("py_start_x5_s", "Python start x5 (s)",          "lower"),
    ("md5_64mb_s",    "md5 64 MB (s)",                "lower"),
    ("sha1_64mb_s",   "sha1 64 MB (s)",               "lower"),
    ("sha256_64mb_s", "sha256 64 MB (s)",             "lower"),
    ("dd_zero_mbps",  "dd zero 512 MB (MB/s)",        "higher"),
]


def parse_run(path):
    d = {}
    with open(path) as f:
        for line in f:
            m = re.match(r"bench_([A-Za-z0-9_]+)=(\S+)", line.strip())
            if not m:
                continue
            k, v = m.group(1), m.group(2)
            try:
                d[k] = float(v)
            except ValueError:
                d[k] = v
    return d


def fmt(v):
    if isinstance(v, float):
        return ("%.2f" % v).rstrip("0").rstrip(".") if v != int(v) else str(int(v))
    return str(v)


def main():
    run_files = sorted(glob.glob(os.path.join(REPO, "workshop/reports/baseline-raw/ours-*/run*-measurement.txt")))
    if not run_files:
        print("No run measurement files found under workshop/reports/baseline-raw/ours-*/", file=sys.stderr)
        return 1

    runs = {os.path.relpath(p, REPO): parse_run(p) for p in run_files}
    n = len(runs)
    print("## M2a comparison — %d ours run(s) vs stock 11.3 recon\n" % n)

    # Per-run detail
    print("### Ours, per run\n")
    hdr_keys = [k for k, _, _ in ROWS]
    print("| run | " + " | ".join(k for k in hdr_keys) + " |")
    print("|" + "---|" * (len(hdr_keys) + 1))
    for name, d in runs.items():
        cells = [fmt(d.get(k, "?")) for k in hdr_keys]
        print("| `%s` | " % os.path.basename(name) + " | ".join(cells) + " |")

    # Medians
    print("\n### Median of ours (n=%d) vs stock\n" % n)
    print("| bench | stock 11.3 | ours median | ours/runs | better |")
    print("|---|---|---|---|---|")
    for key, label, better in ROWS:
        vals = [d[key] for d in runs.values() if isinstance(d.get(key), (int, float))]
        med = statistics.median(vals) if vals else None
        stock = STOCK.get(key)
        if med is None:
            ours_s, better_s = "?", "?"
        else:
            ours_s = fmt(med)
            if stock is None:
                better_s = "?"
            elif better == "lower":
                better_s = "ours" if med < stock else ("stock" if med > stock else "tie")
            else:  # higher
                better_s = "ours" if med > stock else ("stock" if med < stock else "tie")
        raw = ", ".join(fmt(v) for v in vals) if vals else "?"
        print("| %s | %s | %s | %s | %s |" % (label, fmt(stock) if stock is not None else "?", ours_s, raw, better_s))

    return 0


if __name__ == "__main__":
    sys.exit(main())