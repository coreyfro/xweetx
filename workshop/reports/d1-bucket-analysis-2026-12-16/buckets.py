#!/usr/bin/env python3
"""D1/P1 (A-49): import cost by cause — bucket every module in the C4 captures.

Buckets (cost-cause, per A-49):
  GI      — gi.* (PyGObject core, typelib parsing, overrides)
  REG     — modules that DEFINE/REGISTER GObject classes or properties
            (import self-time attributed to GType registration; upper bound —
            the cProfile split of registration-vs-bytecode is the pending card check)
  STDLIB  — CPython stdlib (incl. frozen/builtin)
  BODY    — remaining Sugar-side pure-Python bodies (sugar3/jarabe/activity logic)
  OTHER   — residue (non-GI native deps etc.); membership printed for review

Sources for the REG detection (v0.122 trees, pulled from smarty dl cache):
  sugar3 : tk/sugar-toolkit-gtk3-0.122/src/sugar3/
  jarabe : sugar-0.122/src/jarabe/
  calc   : sugar-activity-calculate-v47/
"""
import re, sys, os
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
CAPDIR = os.path.join(HERE, "..", "..", "Build", "Personal", "xweetx",
                      "reports", "c4-importtime-captures-2026-12-13")
CAPDIR = os.environ.get("CAPDIR", os.path.abspath(CAPDIR))
TK = os.path.join(HERE, "tk", "sugar-toolkit-gtk3-0.122", "src")
JAR = os.path.join(HERE, "sugar-0.122", "src")
CALC = os.path.join(HERE, "sugar-activity-calculate-v47")

TARGETS = {
    "calculate": ["c4-calc.txt", "c4-calc2.txt"],
    "shell":     ["c4-jarabe2.txt", "c4-jarabe3.txt"],
}

LINE = re.compile(r"^import time:\s+(\d+)\s+\|\s+(\d+)\s+\|\s+(\S.*?)\s*$")

STDLIB = set(sys.stdlib_module_names) | {
    # frozen / builtin / platform bits not always in stdlib_module_names
    "_frozen_importlib", "_frozen_importlib_external", "_bootstrap",
    "_bootstrap_external", "_io", "posix", "marshal", "time", "zipimport",
    "encodings", "codecs", "site", "sysconfig", "builtins", "sys", "_thread",
    # new in Python 3.14 (the card's version); absent from the Pi 3.13 list.
    # Captures show them, so they are stdlib there.
    "annotationlib", "compression", "compression._common",
    "compression._common._streams", "compression.zstd", "_zstd",
}

GTYPE_PAT = re.compile(
    r"__gsignals__|__gproperties__|GObject\.Property|GObject\.type_register|"
    r"class\s+\w+\s*\(\s*(GObject\.GObject|GObject\.Object|Gtk\.\w+|Gdk\.\w+|"
    r"Sugar3\.\w+[\w.]*|sugar3\.\w+[\w.]*)"
)

def src_path(mod):
    """Map a captured module name to its source file, if we have the tree."""
    parts = mod.split(".")
    if parts[0] == "sugar3":
        for cand in (os.path.join(TK, *parts) + ".py",
                     os.path.join(TK, *parts, "__init__.py")):
            if os.path.exists(cand):
                return cand
    elif parts[0] == "jarabe":
        for cand in (os.path.join(JAR, *parts) + ".py",
                     os.path.join(JAR, *parts, "__init__.py")):
            if os.path.exists(cand):
                return cand
    else:
        # calculate activity: top-level modules (calculate.py, layout.py, ...)
        root = os.path.join(CALC, parts[0] + ".py")
        if os.path.exists(root):
            return root
        pkg = os.path.join(CALC, *parts)
        for cand in (pkg + ".py", os.path.join(pkg, "__init__.py")):
            if os.path.exists(cand):
                return cand
    return None

def defines_gtype(path):
    try:
        with open(path, "r", errors="replace") as f:
            return bool(GTYPE_PAT.search(f.read()))
    except OSError:
        return False

_gtype_cache = {}
def is_reg_candidate(mod):
    p = src_path(mod)
    if not p:
        return None  # source not available -> undetermined
    if p not in _gtype_cache:
        _gtype_cache[p] = defines_gtype(p)
    return _gtype_cache[p]

def classify(mod):
    top = mod.split(".")[0]
    if top == "gi" or mod == "gi":
        return "GI"
    if mod in STDLIB or top in STDLIB:
        return "STDLIB"
    if top in ("sugar3", "jarabe") or src_path(mod) is not None:
        r = is_reg_candidate(mod)
        if r is True:
            return "REG"
        if r is False:
            return "BODY"
        # sugar-side module whose source we lack -> BODY, flagged
        return "BODY?"
    return "OTHER"

def parse(fname):
    rows = []
    with open(os.path.join(CAPDIR, fname), errors="replace") as f:
        for ln in f:
            m = LINE.match(ln.rstrip("\n"))
            if m:
                rows.append((int(m.group(1)), int(m.group(2)), m.group(3)))
    return rows

def main():
    out = {}
    for target, files in TARGETS.items():
        per_run = []
        for fn in files:
            rows = parse(fn)
            total_self = sum(r[0] for r in rows)
            buckets = defaultdict(int)          # bucket -> self us
            members = defaultdict(list)         # bucket -> [(mod, self)]
            other_names = set()
            bodyq_names = set()
            for self_us, cum, mod in rows:
                b = classify(mod)
                buckets[b] += self_us
                members[b].append((mod, self_us))
                if b == "OTHER":
                    other_names.add(mod)
                if b == "BODY?":
                    bodyq_names.add(mod)
            per_run.append({"file": fn, "modules": len(rows),
                            "total_s": total_self / 1e6,
                            "buckets": {k: v / 1e6 for k, v in buckets.items()},
                            "members": members,
                            "other": sorted(other_names),
                            "bodyq": sorted(bodyq_names)})
        out[target] = per_run

    # ---- print report tables ----
    BUCKETS = ["GI", "REG", "BODY", "BODY?", "STDLIB", "OTHER"]
    for target, runs in out.items():
        print(f"\n=== {target.upper()} ===")
        for r in runs:
            print(f"  {r['file']}: {r['modules']} modules, self-sum {r['total_s']:.3f} s")
            for b in BUCKETS:
                if b in r["buckets"]:
                    s = r["buckets"][b]
                    print(f"    {b:7s} {s:8.3f} s  ({100*s/r['total_s']:5.1f}%)")
        # average across runs
        avg = defaultdict(float)
        for r in runs:
            for b, s in r["buckets"].items():
                avg[b] += s
        n = len(runs)
        tot = sum(avg.values()) / n  # true per-run total
        print(f"  -- average of {n} runs (total {tot:.3f} s):")
        for b in BUCKETS:
            if b in avg:
                s = avg[b] / n
                print(f"    {b:7s} {s:8.3f} s  ({100*s/tot:5.1f}%)")
        # top members per bucket (run 1)
        r0 = runs[0]
        for b in ["GI", "REG", "BODY", "STDLIB", "OTHER"]:
            mem = sorted(r0["members"].get(b, []), key=lambda x: -x[1])[:6]
            if mem:
                print(f"    top {b}: " + ", ".join(f"{m}({s/1e6:.2f})" for m, s in mem))
        if r0["other"]:
            print(f"    OTHER members ({len(r0['other'])}): {', '.join(r0['other'][:20])}")
        if r0["bodyq"]:
            print(f"    BODY? (sugar-side, source not local) ({len(r0['bodyq'])}): "
                  f"{', '.join(r0['bodyq'][:12])}")

    # ---- cause chains A-49/K2 care about (self seconds, run 1 / average) ----
    CHAINS = {
        "P2 chain: logging->traceback->_colorize": ["logging", "traceback", "_colorize"],
        "K2 suspects: inspect / dataclasses": ["inspect", "dataclasses"],
        "other big stdlib": ["configparser", "socket", "_ast", "ast"],
    }
    print("\n=== CAUSE CHAINS (self s) ===")
    for label, mods in CHAINS.items():
        print(f"  {label}:")
        for target, runs in out.items():
            vals = []
            for r in runs:
                per = {m: 0.0 for m in mods}
                for b, mem in r["members"].items():
                    for mod, s in mem:
                        if mod in per:
                            per[mod] += s / 1e6
                vals.append(per)
            avg = {m: sum(v[m] for v in vals) / len(vals) for m in mods}
            print(f"    {target:10s} " + "  ".join(f"{m}={avg[m]:.3f}" for m in mods))

    # ---- root-tree structure per capture (methodology note) ----
    print("\n=== ROOT TREES (indent-0 events) ===")
    ROOTLINE = re.compile(r"^import time:\s+(\d+)\s+\|\s+(\d+)\s+\|\s(\S.*)$")
    for target, files in TARGETS.items():
        for fn in files:
            roots = []
            with open(os.path.join(CAPDIR, fn), errors="replace") as f:
                for i, line in enumerate(f, 1):
                    m = ROOTLINE.match(line.rstrip("\n"))
                    if m:
                        roots.append((m.group(3).strip(), int(m.group(2)), i))
            big = [(mod, c / 1e6, ln) for mod, c, ln in roots if c > 100_000]
            print(f"  {fn}: roots={len(roots)}; >0.1s: " +
                  ", ".join(f"{m}({c:.2f}s@L{l})" for m, c, l in big))

if __name__ == "__main__":
    main()
