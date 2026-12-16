#!/usr/bin/env python3
"""D11: per-repo survey facts for all 28 cloned candidate activities."""
import json, os, re, subprocess, sys

BASE = "/home/skorpin/.hermes/cache/scratch/d11"
OURS = ["calculate-activity", "chat", "maze-activity", "memorize-activity", "paint-activity",
        "read-activity", "terminal-activity", "turtleart-activity", "write-activity"]
THEIRS = ["activity-abacus", "browse-activity", "chart", "clock-activity", "distance-activity",
          "imageviewer-activity", "implode-activity", "jukebox-activity", "labyrinth-activity",
          "log-activity", "Measure", "moon-activity", "physics", "portfolio-activity",
          "record-activity", "speak", "Pippy", "words-activity", "music-keyboard-activity",
          "tamtam"]

def sh(repo, *args):
    return subprocess.run(args, cwd=repo, capture_output=True, text=True).stdout

def analyze(repo, in_ours):
    r = {"repo": os.path.basename(repo), "in_our_image": in_ours}
    # last commit
    r["last_commit"] = sh(repo, "git", "log", "-1", "--format=%ci")[:10].strip()
    # walk once
    py_files, c_files, so_files, po_files = [], [], [], []
    info_files = []
    total = 0
    for root, dirs, files in os.walk(repo):
        dirs[:] = [d for d in dirs if d not in (".git",)]
        for f in files:
            p = os.path.join(root, f)
            try:
                sz = os.path.getsize(p)
            except OSError:
                continue
            total += sz
            if f.endswith(".py"): py_files.append(p)
            elif f.endswith(".c"): c_files.append(p)
            elif f.endswith(".so"): so_files.append(p)
            elif f.endswith(".po"): po_files.append(p)
            elif f == "activity.info": info_files.append(p)
    r["tree_kb"] = total // 1024
    r["py_count"] = len(py_files)
    r["c_count"] = len(c_files)
    r["so_count"] = len(so_files)
    r["po_count"] = len(po_files)
    # activity.info
    if info_files:
        txt = open(info_files[0], errors="replace").read()
        def g(k):
            m = re.search(rf"^{k}\s*=\s*(.+)$", txt, re.M)
            return m.group(1).strip() if m else ""
        r["a_name"] = g("name"); r["a_summary"] = g("summary")[:70]
        r["a_exec"] = g("exec"); r["a_version"] = g("activity_version")
        r["a_icons"] = g("icon")[:40]
    # scan a sample of python for markers (cap at 400 files, prefer bigger ones)
    py_files.sort(key=lambda p: -os.path.getsize(p))
    sample = py_files[:400]
    py2 = py3 = gi3 = gi2 = gtk2imp = sugar3imp = sugarsmall = 0
    reqs = set(); extbin = set()
    BINRE = re.compile(r"\b(espeak-ng|espeak|ffmpeg|ffplay|mplayer|gst-launch|avconv|convert|identify|aplay|paplay|sox|lame|ogg123|madplay|flac|scp|ssh|wget|curl|bluetooth-sendto|gnome-screenshot)\b")
    REQRE = re.compile(r"require_version\(\s*['\"]([\w\.]+)['\"]\s*,\s*['\"]([\d\.]+)['\"]")
    for p in sample:
        try:
            t = open(p, errors="replace").read()
        except OSError:
            continue
        if re.search(r"^\s*print\s+[^(=]", t, re.M): py2 += 1
        if re.search(r"f['\"][^'\"]*\{", t) or re.search(r"^\s*print\(", t, re.M): py3 += 1
        if "gi.repository" in t: gi3 += 1
        if re.search(r"^\s*import gtk\b|^\s*from gtk\b|import pygtk|pygobject.*gtk\b|^\s*import gdk\b", t, re.M): gtk2imp += 1
        if re.search(r"^\s*(from|import) sugar3\b", t, re.M): sugar3imp += 1
        elif re.search(r"^\s*(from|import) sugar\b|from sugar\.|import sugar\.graphics", t, re.M): sugarsmall += 1
        for m in REQRE.finditer(t):
            reqs.add(f"{m.group(1)} {m.group(2)}")
        for m in BINRE.finditer(t):
            extbin.add(m.group(1))
    r["py2_marker_files"] = py2; r["py3_marker_files"] = py3
    r["gi_files"] = gi3; r["gtk2_import_files"] = gtk2imp
    r["sugar3_files"] = sugar3imp; r["oldsugar_files"] = sugarsmall
    r["typelibs"] = sorted(reqs); r["ext_bins"] = sorted(extbin)
    # build system
    r["has_setup_py"] = os.path.exists(os.path.join(repo, "setup.py"))
    r["has_makefile_am"] = os.path.exists(os.path.join(repo, "Makefile.am"))
    mk = os.path.join(repo, "Makefile.am")
    if os.path.exists(mk):
        t = open(mk, errors="replace").read()
        r["mk_programs"] = bool(re.search(r"^(bin_PROGRAMS|pkgprogram_PROGRAMS|pkglibPROGRAMS|AM_LDADD|.*_LTLIBRARIES)", t, re.M))
    return r

results = []
for name in OURS:
    results.append(analyze(f"{BASE}/repos-ours/{name}", True))
for name in THEIRS:
    results.append(analyze(f"{BASE}/repos/{name}", False))

json.dump(results, open(f"{BASE}/analysis.json", "w"), indent=1)

hdr = f"{'repo':>26} {'ours':>4} {'kb':>7} {'py':>4} {'c':>2} {'po':>3} {'py2!':>4} {'py3':>4} {'gi':>3} {'gtk2':>4} {'s3':>3} {'oldS':>4} {'commit':>10}"
print(hdr)
for r in results:
    print(f"{r['repo']:>26} {'Y' if r['in_our_image'] else '.':>4} {r['tree_kb']:>7} {r['py_count']:>4} {r['c_count']:>2} {r['po_count']:>3} {r['py2_marker_files']:>4} {r['py3_marker_files']:>4} {r['gi_files']:>3} {r['gtk2_import_files']:>4} {r['sugar3_files']:>3} {r['oldsugar_files']:>4} {r['last_commit']:>10}")
print()
for r in results:
    tl = ",".join(r["typelibs"])[:90]
    eb = ",".join(r["ext_bins"])[:60]
    print(f"== {r['repo']}: exec={r.get('a_exec','?')} ver={r.get('a_version','?')}")
    if tl: print(f"   typelibs: {tl}")
    if eb: print(f"   ext-bins: {eb}")
