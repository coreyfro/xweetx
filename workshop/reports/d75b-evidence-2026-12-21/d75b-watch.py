#!/usr/bin/env python3
"""d75b-watch.py — D75b observation window around t0 (activation click).

Milestones (s after t0): 25, 60, 95, 108, 112, 118, 125, 150, 180, 245.
TASKS row requires fb at +95/+125/+180; the 108-125 band brackets 0007's
~110 s fire and NM's 120 s abort. At each: fb capture + shell.log tail from
the pre-test offset + sa.log + nm state snapshot -> scratch/d75b-snap-t<N>/.
Nothing is typed into the dialog (test needs none).
"""
import os, subprocess, time

CARD = "root@192.168.3.152"
CAM = "/home/skorpin/Build/Apps/artifacts/cam"
OUT = "/home/skorpin/.hermes/cache/scratch"
SHELL_OFF = int(open(f"{OUT}/d75b-shell-off.txt").read().strip())
T0 = int(open(f"{OUT}/d75b-t0.txt").read().strip())
MILESTONES = [25, 60, 95, 108, 112, 118, 125, 150, 180, 245]

def sh(cmd, timeout=40):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=timeout)
    return r.stdout + r.stderr

def log(msg):
    line = f"[{time.strftime('%H:%M:%S')} t+{int(time.time()-T0):3d}] {msg}"
    print(line, flush=True)
    with open(f"{OUT}/d75b-timeline.log", "a") as f:
        f.write(line + "\n")

for m in MILESTONES:
    target = T0 + m
    while time.time() < target:
        time.sleep(min(2.0, target - time.time()))
    snap = f"{OUT}/d75b-snap-t{m}"
    os.makedirs(snap, exist_ok=True)
    ep = int(time.time())
    sh(f"cd /home/skorpin/Build/Personal/xweetx && bash tools/fbcap.sh d75b-t{m}")
    try:
        os.replace(f"{CAM}/d75b-t{m}.png", f"{snap}/screen.png")
    except OSError:
        pass
    sh(f"ssh -o BatchMode=yes {CARD} 'tail -c +{SHELL_OFF+1} "
       f"/home/olpc/.sugar/default/logs/shell.log' > {snap}/shell.log.tail")
    sh(f"ssh -o BatchMode=yes {CARD} 'cat /tmp/d75b-sa.log' > {snap}/sa.log")
    sh(f"ssh -o BatchMode=yes {CARD} 'nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev | grep wifi; "
       f"nmcli -t -f NAME,TYPE,DEVICE con show --active; "
       f"ls /etc/NetworkManager/system-connections/; "
       f"tail -3 /tmp/d75b-nmwatch.log' > {snap}/nm.txt")
    with open(f"{snap}/epoch.txt", "w") as f:
        f.write(f"{ep}\n")
    nl = sh(f"ssh -o BatchMode=yes {CARD} 'wc -c < /tmp/d75b-sa.log'").strip()
    sl = sh(f"ssh -o BatchMode=yes {CARD} 'wc -l < /home/olpc/.sugar/default/logs/shell.log'").strip()
    st = sh(f"ssh -o BatchMode=yes {CARD} 'nmcli -t -f STATE wlp0s15f5u1 2>/dev/null'").strip().replace("\n", "|")
    log(f"snapshot t+{m}: sa={nl}B shell_lines={sl} state={st}")

log("observation window complete")
