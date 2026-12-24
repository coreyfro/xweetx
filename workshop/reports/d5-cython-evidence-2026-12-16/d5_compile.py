#!/usr/bin/env python3
"""D5 — Cython-compile sugar3's pure-Python modules (A-49 P3, Pi half).

Phase 1: cythonize each non-test .py -> .c (per-module rc/stderr).
Phase 2: gcc -shared -fPIC each .c -> .so in place (per-module rc/stderr).
Writes results to ../results/compile-results.json
"""
import json
import os
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORK = os.path.join(ROOT, "work1")            # contains sugar3/
VENV_PY = os.path.join(ROOT, "venv", "bin", "python")
CYTHONIZE = os.path.join(ROOT, "venv", "bin", "cythonize")
RESULTS = os.path.join(ROOT, "results")
JOBS = 8

os.makedirs(RESULTS, exist_ok=True)


def module_names():
    mods = []
    for dirpath, dirnames, filenames in os.walk(os.path.join(WORK, "sugar3")):
        dirnames.sort()
        rel = os.path.relpath(dirpath, WORK)
        if "/test" in rel or rel.endswith("/test") or rel == "sugar3/test":
            continue
        for fn in sorted(filenames):
            if fn.endswith(".py"):
                path = os.path.join(dirpath, fn)
                if fn == "__init__.py":
                    mod = rel.replace(os.sep, ".") if rel != "." else "sugar3"
                    if rel != "." and not mod.startswith("sugar3"):
                        mod = "sugar3." + mod
                else:
                    stem = fn[:-3]
                    base = rel.replace(os.sep, ".")
                    mod = f"{base}.{stem}" if base != "." else stem
                mods.append((mod, os.path.relpath(path, WORK)))
    return sorted(mods)


PY_INCLUDES = subprocess.run(
    ["python3-config", "--includes"],
    capture_output=True, text=True, check=True,
).stdout.strip()


def transpile(item):
    mod, rel = item
    t0 = time.time()
    r = subprocess.run(
        [CYTHONIZE, rel], cwd=WORK, capture_output=True, text=True, timeout=300,
    )
    cfile = rel[:-3] + ".c"
    made = os.path.exists(os.path.join(WORK, cfile))
    return {
        "module": mod, "py": rel,
        "phase": "cythonize", "rc": r.returncode,
        "c_made": made, "seconds": round(time.time() - t0, 2),
        "stderr_tail": (r.stderr or "").strip()[-2000:],
    }


def compile_c(t):
    mod, rel = t["module"], t["py"]
    cfile = rel[:-3] + ".c"
    sofile = rel[:-3] + ".so"
    t0 = time.time()
    r = subprocess.run(
        ["gcc", "-shared", "-fPIC", "-O2", "-DNDEBUG"] + PY_INCLUDES.split()
        + [cfile, "-o", sofile],
        cwd=WORK, capture_output=True, text=True, timeout=300,
    )
    made = os.path.exists(os.path.join(WORK, sofile))
    return {
        "module": mod, "c": cfile,
        "phase": "gcc", "rc": r.returncode,
        "so_made": made, "seconds": round(time.time() - t0, 2),
        "stderr_tail": (r.stderr or "").strip()[-2000:],
    }


def main():
    mods = module_names()
    print(f"modules: {len(mods)}", flush=True)

    t0 = time.time()
    with ThreadPoolExecutor(max_workers=JOBS) as ex:
        tr = list(ex.map(transpile, mods))
    print(f"cythonize phase: {time.time()-t0:.1f}s", flush=True)

    ok = [t for t in tr if t["rc"] == 0 and t["c_made"]]
    # __init__ modules: transpiled for the census, but their .so can never be
    # imported (a package directory always wins over the extension loader;
    # __init__ always runs from source). Skip the gcc phase for them.
    buildable = [t for t in ok if not t["py"].endswith("__init__.py")]
    with ThreadPoolExecutor(max_workers=JOBS) as ex:
        cc = list(ex.map(compile_c, buildable))
    print(f"gcc phase: done", flush=True)

    by_mod = {}
    for t in tr:
        by_mod.setdefault(t["module"], {})["cythonize"] = t
    for c in cc:
        by_mod.setdefault(c["module"], {})["gcc"] = c

    out = {
        "generated": time.strftime("%Y-%m-%dT%H:%M:%S%z"),
        "python": sys.version.split()[0],
        "cythonize_rc0_and_c": len(ok),
        "total": len(mods),
        "modules": by_mod,
    }
    with open(os.path.join(RESULTS, "compile-results.json"), "w") as f:
        json.dump(out, f, indent=1)

    fails = [t for t in tr if not (t["rc"] == 0 and t["c_made"])]
    cfails = [c for c in cc if not (c["rc"] == 0 and c["so_made"])]
    print(f"cythonize: {len(tr)-len(fails)}/{len(tr)} ok; gcc: {len(cc)-len(cfails)}/{len(cc)} ok")
    for t in fails:
        print(f"TRANSPILE FAIL {t['module']}: rc={t['rc']}")
        print("  " + t["stderr_tail"].replace("\n", "\n  ")[:800])
    for c in cfails:
        print(f"C COMPILE FAIL {c['module']}: rc={c['rc']}")
        print("  " + c["stderr_tail"].replace("\n", "\n  ")[:800])


if __name__ == "__main__":
    main()