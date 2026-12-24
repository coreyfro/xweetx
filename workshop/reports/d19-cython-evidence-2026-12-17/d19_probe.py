#!/usr/bin/env python3
"""D19 phase 3 — import matrix: compiled (.so) jarabe vs pure-.py control.

For every leaf module with a built .so:
  1. import it with PYTHONPATH=work1:<sugar3 background>   (extension shadows source)
  2. import it with PYTHONPATH=<patched pristine src>:<same background>  (control)
Both run as fresh subprocesses via scripts/probe_import.py.
Writes results/import-results.json.

Background note: jarabe imports the sugar3 toolkit library; both arms get the
SAME sugar3 background (D5's compiled tree, ~/Build/Personal/d5-cython/work1)
so the only variable under test is jarabe .so vs jarabe .py.
"""
import json
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORK = os.path.join(ROOT, "work1")
PRISTINE = os.path.join(ROOT, "src", "pristine", "src")
SUGAR3_BG = os.path.expanduser("~/Build/Personal/d5-cython/work1")
PROBE = os.path.join(ROOT, "scripts", "probe_import.py")
VENV_PY = os.path.join(ROOT, "venv", "bin", "python")
RESULTS = os.path.join(ROOT, "results")
TIMEOUT = 60


def leaf_modules():
    with open(os.path.join(RESULTS, "compile-results.json")) as f:
        data = json.load(f)
    mods = []
    for mod, phases in sorted(data["modules"].items()):
        gcc = phases.get("gcc")
        if gcc and gcc.get("so_made"):
            mods.append(mod)
    return mods


def run_probe(mod, pythonpath):
    env = dict(os.environ)
    env["PYTHONPATH"] = pythonpath
    env["PYTHONDONTWRITEBYTECODE"] = "1"
    env.pop("DISPLAY", None)
    try:
        r = subprocess.run(
            [VENV_PY, PROBE, mod], capture_output=True, text=True,
            timeout=TIMEOUT, env=env, cwd=ROOT,
        )
    except subprocess.TimeoutExpired:
        return {"module": mod, "status": "TIMEOUT", "detail": f">{TIMEOUT}s"}
    last = [l for l in r.stdout.strip().splitlines() if l.startswith("RESULT")]
    if not last:
        detail = (r.stderr or r.stdout).strip()[-600:]
        return {"module": mod, "status": "CRASH", "detail": detail}
    line = last[-1]
    if "IMPORT_OK" in line:
        via = "SO" if " via SO" in line else "PY"
        gtype = ""
        if "gtypes=" in line:
            gtype = line.split("gtypes=", 1)[1].split(" [")[0]
        return {"module": mod, "status": "OK", "via": via,
                "gtypes": int(gtype) if gtype.isdigit() else None,
                "names": line.split("[", 1)[1].rstrip("]") if "[" in line else ""}
    err = ""
    if "Error" in (r.stderr or ""):
        err = [l for l in r.stderr.strip().splitlines() if "Error" in l][-1]
    return {"module": mod, "status": "FAIL", "detail": err or line}


def main():
    mods = leaf_modules()
    print(f"leaf modules to probe: {len(mods)}", flush=True)

    def both(mod):
        comp = run_probe(mod, f"{WORK}:{SUGAR3_BG}")
        ctrl = run_probe(mod, f"{PRISTINE}:{SUGAR3_BG}")
        return mod, comp, ctrl

    out = {}
    with ThreadPoolExecutor(max_workers=4) as ex:
        for mod, comp, ctrl in ex.map(both, mods):
            out[mod] = {"compiled": comp, "control": ctrl}
            flag = ""
            if comp["status"] != ctrl["status"]:
                flag = "  <<< DIVERGES"
            elif comp["status"] == "OK" and comp.get("via") != "SO":
                flag = "  <<< .so NOT loaded (fell back to .py)"
            print(f"{mod}: compiled={comp['status']}"
                  f"{('/' + comp.get('via', '')) if comp['status'] == 'OK' else ''}"
                  f" control={ctrl['status']}{flag}", flush=True)

    with open(os.path.join(RESULTS, "import-results.json"), "w") as f:
        json.dump(out, f, indent=1)

    ok_so = sum(1 for v in out.values() if v["compiled"]["status"] == "OK"
                and v["compiled"].get("via") == "SO")
    same = sum(1 for v in out.values()
               if v["compiled"]["status"] == v["control"]["status"])
    diverge = [m for m, v in out.items()
               if v["compiled"]["status"] != v["control"]["status"]]
    gt = sum(v["compiled"].get("gtypes") or 0 for v in out.values())
    print(f"\nSUMMARY: {ok_so}/{len(out)} compiled imports OK via .so; "
          f"{same}/{len(out)} same status as control; "
          f"divergent: {diverge or 'none'}; total GTypes registered: {gt}")


if __name__ == "__main__":
    main()
