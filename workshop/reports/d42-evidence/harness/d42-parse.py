#!/usr/bin/env python3
"""d42-parse.py — D42: parse the VM importtime capture (both halves) + the
boot timeline; emit buckets, top tables and the phase split.

Inputs (evidence dir): guest-session.log (HEAD half: interpreter start ->
sugar3.logger, before sugar3.logger.start() dup2'd fd 1/2), guest-sugar-logs.txt
(TAIL half: the shell.log section, after the dup2), guest-d35-times.log,
guest-d35-windows.log.

Buckets follow D1 (workshop/reports/d1-bucket-analysis-2026-12-16/buckets.py):
GI / REG / BODY / STDLIB / OTHER, with the REG detection re-run against the
v0.122 sources (sugar-toolkit-gtk3 + sugar repos, fetched for D42).
"""
import os, re, sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
EV = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "evidence")
TK = os.path.expanduser("~/.hermes/cache/scratch/sugar-toolkit-gtk3-0.122/src")
JAR = os.path.expanduser("~/.hermes/cache/scratch/sugar-0.122/src")

LINE = re.compile(r"^import time:\s+(\d+)\s+\|\s+(\d+)\s+\|\s+(\S.*?)\s*$")
D35T = re.compile(r"^D35T\s+(\S+)\s+(\S+)\s+(.*)$")

STDLIB = set(sys.stdlib_module_names) | {
    "_frozen_importlib", "_frozen_importlib_external", "_bootstrap",
    "_bootstrap_external", "_io", "posix", "marshal", "time", "zipimport",
    "encodings", "codecs", "site", "sysconfig", "builtins", "sys", "_thread",
    # new in Python 3.14 (the guest's version); absent from the Pi 3.13 list.
    "annotationlib", "compression", "compression._common",
    "compression._common._streams", "compression.zstd", "_zstd",
}

GTYPE_PAT = re.compile(
    r"__gsignals__|__gproperties__|GObject\.Property|GObject\.type_register|"
    r"class\s+\w+\s*\(\s*(GObject\.GObject|GObject\.Object|Gtk\.\w+|Gdk\.\w+|"
    r"Sugar3\.\w+[\w.]*|sugar3\.\w+[\w.]*)")

def src_path(mod):
    parts = mod.split(".")
    if parts[0] == "sugar3":
        root = TK
    elif parts[0] == "jarabe":
        root = JAR
    else:
        return None
    for cand in (os.path.join(root, *parts) + ".py",
                 os.path.join(root, *parts, "__init__.py")):
        if os.path.exists(cand):
            return cand
    return None

_gtype_cache = {}
def is_reg_candidate(mod):
    p = src_path(mod)
    if not p:
        return None
    if p not in _gtype_cache:
        try:
            with open(p, "r", errors="replace") as f:
                _gtype_cache[p] = bool(GTYPE_PAT.search(f.read()))
        except OSError:
            _gtype_cache[p] = False
    return _gtype_cache[p]

def classify(mod):
    top = mod.split(".")[0]
    if top == "gi" or mod == "gi":
        return "GI"
    if mod in STDLIB or top in STDLIB:
        return "STDLIB"
    if top in ("sugar3", "jarabe"):
        r = is_reg_candidate(mod)
        if r is True:
            return "REG"
        if r is False:
            return "BODY"
        return "BODY?"
    return "OTHER"

def read_lines(path):
    try:
        with open(path, "r", errors="replace") as f:
            return f.read().splitlines()
    except OSError:
        return []

# --- importtime rows: HEAD half then TAIL half (shell.log section only) -----
rows = []          # (self_us, cum_us, module)
seen = {}
head_n = tail_n = 0
for ln in read_lines(os.path.join(EV, "guest-session.log")):
    m = LINE.match(ln)
    if m:
        rows.append((int(m.group(1)), int(m.group(2)), m.group(3)))
        seen[m.group(3)] = seen.get(m.group(3), 0) + 1; head_n += 1

in_shell = False
for ln in read_lines(os.path.join(EV, "guest-sugar-logs.txt")):
    if ln.startswith("=== FILE:"):
        in_shell = ln.rstrip().endswith("shell.log ===")
        continue
    if not in_shell:
        continue
    m = LINE.match(ln)
    if m:
        seen[m.group(3)] = seen.get(m.group(3), 0) + 1
        rows.append((int(m.group(1)), int(m.group(2)), m.group(3)))
        tail_n += 1

# Repeated module names are EXPECTED, not corruption: importtime also logs
# failed/optional import ATTEMPTS (msvcrt/nt/_winapi probes from subprocess/
# shutil on Linux; bz2/lzma/zstd archiver probes), each a separate event with
# its own cost. All rows are real; every row is kept.
dupes = sorted(k for k, v in seen.items() if v > 1)

# --- timeline ----------------------------------------------------------------
marks = {}
for ln in read_lines(os.path.join(EV, "guest-d35-times.log")):
    m = D35T.match(ln)
    if m:
        marks.setdefault(m.group(3).split()[0], (float(m.group(1)), float(m.group(2))))

first_win = None       # first main.pyc window
all_wnew = []
for ln in read_lines(os.path.join(EV, "guest-d35-windows.log")):
    if not ln.startswith("WNEW"):
        continue
    f = ln.split()
    up, ep = float(f[1]), float(f[2])
    all_wnew.append((up, ln))
    if "name='main.pyc'" in ln and first_win is None:
        first_win = (up, ep, ln)

# --- aggregates ---------------------------------------------------------------
tot_self = sum(r[0] for r in rows)
buckets = defaultdict(lambda: [0, 0])   # bucket -> [self_us, count]
for s, c, mod in rows:
    b = classify(mod)
    buckets[b][0] += s
    buckets[b][1] += 1

print("=== D42 importtime analysis (VM, run evidence %s) ===" % os.path.basename(EV.rstrip("/")))
print("rows: %d (head %d + tail %d; repeated names kept as separate attempts: %s)"
      % (len(rows), head_n, tail_n, dupes or "none"))
print("modules: %d unique" % len(seen))
print("self-sum: %.3f s" % (tot_self / 1e6))
print()
print("--- buckets (self-time) ---")
for b in ("GI", "REG", "BODY", "BODY?", "STDLIB", "OTHER"):
    if b in buckets:
        s, n = buckets[b]
        print("  %-6s %7.3f s (%5.1f%%)  %3d modules" % (b, s / 1e6, 100.0 * s / tot_self, n))
print()
top_cum = sorted(rows, key=lambda r: -r[1])[:20]
top_self = sorted(rows, key=lambda r: -r[0])[:20]
print("--- top 20 by CUMULATIVE (the row's table) ---")
for s, c, mod in top_cum:
    print("  %8.3f s cum | %7.3f s self | %-45s %s" % (c / 1e6, s / 1e6, mod, classify(mod)))
print()
print("--- top 20 by SELF ---")
for s, c, mod in top_self:
    print("  %7.3f s self | %-45s %s" % (s / 1e6, mod, classify(mod)))
print()
print("--- timeline (guest uptime s) ---")
for k in ("INIT-START", "RC-BEGIN", "RC-DONE", "WATCH-START", "SESSION-EXEC", "D42-WRAP-ARMED"):
    if k in marks:
        print("  %-16s %.2f" % (k, marks[k][0]))
if first_win:
    print("  first main.pyc window %.2f" % first_win[0])
    if "SESSION-EXEC" in marks:
        print("  T_total (SESSION-EXEC -> first window): %.2f s" % (first_win[0] - marks["SESSION-EXEC"][0]))
print()
print("--- phase split ---")
if first_win and "SESSION-EXEC" in marks:
    t_total = first_win[0] - marks["SESSION-EXEC"][0]
    imp = tot_self / 1e6
    print("  imports (self-sum):            %.2f s (%.0f%% of T_total)" % (imp, 100 * imp / t_total))
    print("  post-import to first window:   %.2f s (%.0f%%)  [jarabe body init + C-level GTK/GI init + X connect/paint + watcher granularity ~0.2 s]" % (t_total - imp, 100 * (t_total - imp) / t_total))
print()
print("--- GI bucket detail (top 10 self) ---")
gi_rows = sorted([r for r in rows if classify(r[2]) == "GI"], key=lambda r: -r[0])[:10]
for s, c, mod in gi_rows:
    print("  %7.3f s self | %7.3f s cum | %s" % (s / 1e6, c / 1e6, mod))
print()
print("--- SUGAR-side detail (top 12 self, REG/BODY split) ---")
sg = sorted([r for r in rows if classify(r[2]) in ("REG", "BODY", "BODY?")], key=lambda r: -r[0])[:12]
for s, c, mod in sg:
    print("  %7.3f s self | %-45s %s" % (s / 1e6, mod, classify(mod)))
print()
und = [m for _, _, m in rows if classify(m) == "BODY?"]
if und:
    print("BODY? (source not found locally): %s" % ", ".join(sorted(und)[:20]))
oth = sorted(set(m for _, _, m in rows if classify(m) == "OTHER"))
print("OTHER members (%d): %s" % (len(oth), ", ".join(oth[:40])))