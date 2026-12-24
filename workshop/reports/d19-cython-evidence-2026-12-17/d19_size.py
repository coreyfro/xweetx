#!/usr/bin/env python3
"""D19 phase 4 — expected size cost of cythonizing jarabe.

Compares, per subpackage and total:
  - .py source bytes (the patched tree as configure leaves it)
  - .pyc bytes (what v02chat ships: PYC_ONLY target)
  - .so bytes (what an N19-style hook would ship for the cleared leaves)
The N19 delta model: for each module whose .so builds, the .pyc+.py twins are
dropped and the .so ships (N18/A-83 recipe) -> delta = so - pyc per module.
__init__ modules stay .pyc (D5 s3: a package __init__ .so can never load).
"""
import json
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORK = os.path.join(ROOT, "work1", "jarabe")
PRISTINE = os.path.join(ROOT, "src", "pristine", "src", "jarabe")
PYC_STAGING = os.path.join(ROOT, "results", "pyc-staging")
RESULTS = os.path.join(ROOT, "results")


def dir_bytes(base, suffix):
    total, n = 0, 0
    for dirpath, _, filenames in os.walk(base):
        for fn in filenames:
            if fn.endswith(suffix):
                total += os.path.getsize(os.path.join(dirpath, fn))
                n += 1
    return total, n


def main():
    # 1. Build .pyc for the pristine tree exactly like buildroot's
    #    finalize pass does (compileall -b -> .pyc beside .py, then we read
    #    sizes and discard the tree).
    if os.path.exists(PYC_STAGING):
        shutil.rmtree(PYC_STAGING)
    shutil.copytree(PRISTINE, PYC_STAGING)
    subprocess.run([sys.executable, "-m", "compileall", "-b", "-q", PYC_STAGING],
                   check=True)

    py_total, py_n = dir_bytes(PRISTINE, ".py")
    pyc_total, pyc_n = dir_bytes(PYC_STAGING, ".pyc")
    so_total, so_n = dir_bytes(WORK, ".so")

    # 2. Per-module accounting from the compile results
    with open(os.path.join(RESULTS, "compile-results.json")) as f:
        data = json.load(f)

    per_mod = {}
    for mod, phases in data["modules"].items():
        rel = phases["cythonize"]["py"]          # jarabe/... relative to work1
        inner = rel[len("jarabe/"):]             # path inside the jarabe pkg
        src = os.path.join(WORK, inner)
        pyc = os.path.join(PYC_STAGING, rel[:-3][len("jarabe/"): ] + ".pyc")
        so = rel[:-3] + ".so"
        entry = {
            "py": os.path.getsize(src) if os.path.exists(src) else 0,
            "pyc": os.path.getsize(pyc) if os.path.exists(pyc) else 0,
            "so": os.path.getsize(os.path.join(WORK, so[len("jarabe/"):]))
                  if os.path.exists(os.path.join(WORK, so[len("jarabe/"):])) else 0,
            "is_init": rel.endswith("__init__.py"),
            "built": bool(phases.get("gcc", {}).get("so_made")),
            "transpiled": phases["cythonize"]["rc"] == 0 and phases["cythonize"]["c_made"],
        }
        per_mod[mod] = entry

    # 3. Subpackage rollup (by file location, so package __init__ files land
    #    in their own subpackage)
    subs = {}
    for mod, e in per_mod.items():
        rel = data["modules"][mod]["cythonize"]["py"]
        inner = rel[len("jarabe/"):]
        sub = inner.split("/")[0] if "/" in inner else "(top)"
        s = subs.setdefault(sub, {"py": 0, "pyc": 0, "so": 0, "mods": 0,
                                  "built": 0, "delta_if_shipped": 0})
        s["py"] += e["py"]; s["pyc"] += e["pyc"]; s["so"] += e["so"]
        s["mods"] += 1
        if e["built"]:
            s["built"] += 1
            # N19 recipe: .so replaces .pyc (+ dropped .py) for this module
            s["delta_if_shipped"] += e["so"] - e["pyc"]

    out = {
        "generated": __import__("time").strftime("%Y-%m-%dT%H:%M:%S%z"),
        "totals": {
            "py": {"bytes": py_total, "files": py_n},
            "pyc": {"bytes": pyc_total, "files": pyc_n},
            "so": {"bytes": so_total, "files": so_n},
        },
        "n19_delta_model_bytes": sum(s["delta_if_shipped"] for s in subs.values()),
        "subpackages": subs,
        "per_module": per_mod,
    }
    with open(os.path.join(RESULTS, "size-results.json"), "w") as f:
        json.dump(out, f, indent=1)

    print(f".py : {py_total:>10,} B ({py_n} files)")
    print(f".pyc: {pyc_total:>10,} B ({pyc_n} files)")
    print(f".so : {so_total:>10,} B ({so_n} files)")
    print(f"N19 delta model (so - pyc over built leaves): "
          f"{out['n19_delta_model_bytes']:+,} B")
    print()
    print(f"{'subpackage':<16}{'mods':>5}{'built':>6}{'pyc B':>10}{'so B':>10}{'delta B':>10}")
    for sub in sorted(subs):
        s = subs[sub]
        print(f"{sub:<16}{s['mods']:>5}{s['built']:>6}{s['pyc']:>10,}{s['so']:>10,}{s['delta_if_shipped']:>+10,}")


if __name__ == "__main__":
    main()
