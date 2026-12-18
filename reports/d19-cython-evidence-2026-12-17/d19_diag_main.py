#!/usr/bin/env python3
"""D19 — compiled-arm jarabe.main diagnosis: full stderr + log-dir delta."""
import os
import subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BG = os.path.expanduser("~/Build/Personal/d5-cython/work1")
VENV_PY = os.path.join(ROOT, "venv", "bin", "python")
PROBE = os.path.join(ROOT, "scripts", "probe_import.py")
LOGS = os.path.expanduser("~/.sugar/default/logs")

before = set(os.listdir(LOGS)) if os.path.isdir(LOGS) else set()
env = dict(os.environ)
env["PYTHONPATH"] = f"{os.path.join(ROOT, 'work1')}:{BG}"
env["PYTHONDONTWRITEBYTECODE"] = "1"
env.pop("DISPLAY", None)
r = subprocess.run([VENV_PY, PROBE, "jarabe.main"], capture_output=True,
                   text=True, timeout=120, env=env, cwd=ROOT)
after = set(os.listdir(LOGS)) if os.path.isdir(LOGS) else set()
print(f"rc={r.returncode}")
print(f"--- STDOUT ---\n{r.stdout}")
print(f"--- STDERR ---\n{r.stderr[-3000:]}")
print(f"--- new log dirs: {sorted(after - before)}")
for d in sorted(after - before):
    p = os.path.join(LOGS, d, "shell.log")
    if os.path.exists(p):
        print(f"--- shell.log[{d}] tail ---")
        print(open(p).read()[-2000:])
