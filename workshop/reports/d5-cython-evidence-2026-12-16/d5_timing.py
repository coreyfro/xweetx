#!/usr/bin/env python3
"""D5 indicative timing: sum of sugar3.* self-time under -X importtime,
compiled (.so) tree vs pristine (.py) tree, median of 3 runs each.

PI-ONLY INDICATION (aarch64, Python 3.13); the decision number is P3's
card A/B on v02cy (x86? no — i586, Python 3.14). GI/stdlib noise is
excluded by filtering to sugar3.* module names.
"""
import json
import os
import re
import statistics
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORK = os.path.join(ROOT, "work1")
PRISTINE = os.path.join(ROOT, "src", "sugar-toolkit-gtk3-0.122", "src")
VENV_PY = os.path.join(ROOT, "venv", "bin", "python")
HELPER = os.path.join(ROOT, "scripts", "time_one.py")
RESULTS = os.path.join(ROOT, "results")

MODULES = [
    "sugar3.graphics.icon",        # D1 REG top (0.71 s on card)
    "sugar3.graphics.window",
    "sugar3.graphics.alert",
    "sugar3.graphics.toolbox",
    "sugar3.graphics.menuitem",    # D1 REG list
    "sugar3.dispatch.dispatcher",
]
RUNS = 3
LINE = re.compile(r"import time:\s+(\d+)\s*\|\s+(\d+)\s*\|\s+(\S+)")


def one(mod, pythonpath, tag):
    # This 3.13.5 build's importtime hook does NOT log an importlib.import_module()
    # target (verified 2026-12-16); a static `import` statement IS logged
    # (parent + module + children). Use a generated static-import runner.
    runner = os.path.join(RESULTS, f"_t_{tag}.py")
    with open(runner, "w") as f:
        f.write(f"import {mod}\n")
    env = dict(os.environ)
    env["PYTHONPATH"] = pythonpath
    env["PYTHONDONTWRITEBYTECODE"] = "1"
    env.pop("DISPLAY", None)
    r = subprocess.run(
        [VENV_PY, "-X", "importtime", runner],
        capture_output=True, text=True, timeout=120, env=env, cwd=ROOT,
    )
    total = 0
    for m in LINE.finditer(r.stderr):
        name = m.group(3)
        if name == "sugar3" or name.startswith("sugar3."):
            total += int(m.group(1))
    return total / 1_000_000.0  # us -> s


def measure(mod):
    tag = mod.replace(".", "_")
    comp = [one(mod, WORK, f"c{tag}") for _ in range(RUNS)]
    ctrl = [one(mod, PRISTINE, f"p{tag}") for _ in range(RUNS)]
    return mod, {
        "compiled_s": round(statistics.median(comp), 3),
        "control_s": round(statistics.median(ctrl), 3),
        "compiled_runs": [round(x, 3) for x in comp],
        "control_runs": [round(x, 3) for x in ctrl],
    }


def main():
    out = {}
    with ThreadPoolExecutor(max_workers=2) as ex:
        for mod, res in ex.map(measure, MODULES):
            out[mod] = res
            d = res["control_s"] - res["compiled_s"]
            pct = (100.0 * d / res["control_s"]) if res["control_s"] else 0.0
            print(f"{mod}: control {res['control_s']*1000:.2f}ms -> compiled "
                  f"{res['compiled_s']*1000:.2f}ms  (delta {d*1000:+.2f}ms, {pct:+.1f}%)",
                  flush=True)
    with open(os.path.join(RESULTS, "timing-results.json"), "w") as f:
        json.dump({"runs": RUNS, "note": "Pi-only indication; sugar3.* self-time only",
                   "modules": out}, f, indent=1)


if __name__ == "__main__":
    main()