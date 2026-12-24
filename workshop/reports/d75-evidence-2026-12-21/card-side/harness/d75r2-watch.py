#!/usr/bin/env python3
"""d75r2-watch.py — D75 observation window around t0 (Connect click).

Milestones (seconds after t0): 25 (dialog expected up), 60, 108 (pre-fire),
112 (0007 fire ~110 s), 118, 125 (NM 120 s abort), 150, 245 (end state).
At each: fb capture + snapshot of shell.log tail, sa.log, nmcli state,
nmwatch tail -> /tmp/d75r2-snap-t<N>/ on the Pi. Timeline log appended to
d75r2-timeline.log. Nothing is typed into the dialog (D75: test needs none).
"""
import os
import subprocess
import time

CARD = "root@192.168.3.152"
CAM = "/home/skorpin/Build/Apps/artifacts/cam"
OUT = "/home/skorpin/.hermes/cache/scratch"
T0 = 1797841549          # Connect holdclick epoch (card+Pi agree: NTP-ish)
SHELL_OFF = 19406        # shell.log byte offset before the Connect click
MILESTONES = [25, 60, 108, 112, 118, 125, 150, 245]


def sh(cmd, timeout=40):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True,
                       timeout=timeout)
    return r.stdout + r.stderr


def log(msg):
    line = f"[{time.strftime('%H:%M:%S')} t+{int(time.time()-T0):3d}] {msg}"
    print(line, flush=True)
    with open(f"{OUT}/d75r2-timeline.log", "a") as f:
        f.write(line + "\n")


for m in MILESTONES:
    target = T0 + m
    while time.time() < target:
        time.sleep(min(2.0, target - time.time()))
    snap = f"{OUT}/d75r2-snap-t{m}"
    os.makedirs(snap, exist_ok=True)
    ep = int(time.time())
    sh(f"cd /home/skorpin/Build/Personal/xweetx && bash tools/fbcap.sh d75r2-t{m}")
    try:
        os.replace(f"{CAM}/d75r2-t{m}.png", f"{snap}/screen.png")
    except OSError:
        pass
    sh(f"ssh -o BatchMode=yes {CARD} 'tail -c +{SHELL_OFF+1} "
       f"/home/olpc/.sugar/default/logs/shell.log' > {snap}/shell.log.tail")
    sh(f"ssh -o BatchMode=yes {CARD} 'cat /tmp/d75r2-sa.log' > {snap}/sa.log")
    sh(f"ssh -o BatchMode=yes {CARD} 'nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev | grep wifi; "
       f"nmcli -t -f NAME,TYPE,DEVICE con show --active; "
       f"ls /etc/NetworkManager/system-connections/; "
       f"tail -3 /tmp/d75r2-nmwatch.log' > {snap}/nm.txt")
    with open(f"{snap}/epoch.txt", "w") as f:
        f.write(f"{ep}\n")
    nl = sh(f"ssh -o BatchMode=yes {CARD} 'wc -c < /tmp/d75r2-sa.log'").strip()
    sl = sh(f"ssh -o BatchMode=yes {CARD} 'wc -l < /home/olpc/.sugar/default/logs/shell.log'").strip()
    st = sh(f"ssh -o BatchMode=yes {CARD} 'nmcli -t -f STATE,CONNECTION dev show wlp0s15f5u1 2>/dev/null | head -2'").strip().replace("\n", "|")
    log(f"snapshot t+{m}: sa={nl}B shell_lines={sl} state={st}")

log("observation window complete")