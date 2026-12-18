#!/usr/bin/env python3
"""D19 — sequential re-probe of jarabe.main, both arms, clean state between.

jarabe.main redirects its output into ~/.sugar/default/logs/<epoch>/shell.log
during import, which defeated the parallel matrix's stdout capture and made
the two arms race on the same-second log dir. This re-probe runs the arms
one after the other with a gap (distinct epoch dirs) and reads each arm's
shell.log so the record shows both arms failing identically (environmental).
"""
import os
import shutil
import subprocess
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BG = os.path.expanduser("~/Build/Personal/d5-cython/work1")
VENV_PY = os.path.join(ROOT, "venv", "bin", "python")
PROBE = os.path.join(ROOT, "scripts", "probe_import.py")
LOGS = os.path.expanduser("~/.sugar/default/logs")
MOD = "jarabe.main"


def run_arm(name, tree):
    before = set(os.listdir(LOGS)) if os.path.isdir(LOGS) else set()
    env = dict(os.environ)
    env["PYTHONPATH"] = f"{tree}:{BG}"
    env["PYTHONDONTWRITEBYTECODE"] = "1"
    env.pop("DISPLAY", None)
    r = subprocess.run([VENV_PY, PROBE, MOD], capture_output=True, text=True,
                       timeout=120, env=env, cwd=ROOT)
    after = set(os.listdir(LOGS)) if os.path.isdir(LOGS) else set()
    new = sorted(after - before)
    print(f"--- arm {name}: rc={r.returncode}, stdout={r.stdout.strip()[-200:]!r}")
    for d in new:
        p = os.path.join(LOGS, d, "shell.log")
        if os.path.exists(p):
            tail = open(p).read().strip().splitlines()
            print(f"    shell.log[{d}] last lines:")
            for line in tail[-4:]:
                print(f"      {line}")


# clean any stale dirs from previous probe runs (my own artifacts, minutes old)
if os.path.isdir(LOGS):
    for d in os.listdir(LOGS):
        p = os.path.join(LOGS, d)
        if os.path.isdir(p) and d.isdigit():
            shutil.rmtree(p)
    print("cleared stale log dirs:", sorted(os.listdir(LOGS)))

run_arm("compiled(work1)", os.path.join(ROOT, "work1"))
time.sleep(2)
run_arm("control(pristine)", os.path.join(ROOT, "src", "pristine", "src"))
