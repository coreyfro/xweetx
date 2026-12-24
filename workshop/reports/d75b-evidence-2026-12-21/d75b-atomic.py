#!/usr/bin/env python3
"""d75b-atomic.py — D75b: locate + click + palette + Connect for the SAVED
connection case (profile D75B-TEST / NETGEAR63_EXT, no psk stored).

Adapted from d75r2-atomic.py (D75, cron-2330) with one addition: after the
disc click, NM/sa activity is checked BEFORE hunting for a palette — a
saved-profile click may activate immediately (no palette). T0 = the click
that triggered activation (disc click or Connect click, printed as such).
Search filter NETGEAR63_EXT is active (verified: single bright disc).
No password is ever typed or stored (D75b row).
"""
import subprocess, sys, time
from PIL import Image
import numpy as np
from collections import defaultdict

CARD = "root@192.168.3.152"
CAM = "/home/skorpin/Build/Apps/artifacts/cam"

def sh(cmd, timeout=30):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=timeout)
    return r.stdout + r.stderr

def xtest(args):
    return sh(f"ssh -o BatchMode=yes {CARD} 'export DISPLAY=:0; python3 /tmp/d75b-holdclick.py {args}'")

def capture(name):
    sh(f"cd /home/skorpin/Build/Personal/xweetx && bash tools/fbcap.sh {name}")
    return np.asarray(Image.open(f"{CAM}/{name}.png").convert("RGB")).astype(int)

def blobs(img):
    mx = img.max(axis=2); mn = img.min(axis=2)
    colorful = ((mx - mn) > 60) & (mx > 80)
    colorful[:60, :] = False
    ys, xs = np.where(colorful)
    cells = defaultdict(list)
    for y, x in zip(ys, xs):
        cells[(y // 25, x // 25)].append((y, x))
    occupied = set(cells.keys()); seen = set(); out = []
    for c in sorted(occupied):
        if c in seen: continue
        stack = [c]; comp = set(); pts = []
        while stack:
            cur = stack.pop()
            if cur in seen or cur not in occupied: continue
            seen.add(cur); comp.add(cur); pts.extend(cells[cur])
            cy, cx = cur
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    n = (cy + dy, cx + dx)
                    if n in occupied and n not in seen: stack.append(n)
        if len(pts) < 200: continue
        pys = np.array([p[0] for p in pts]); pxs = np.array([p[1] for p in pts])
        w = pxs.max() - pxs.min() + 1; h = pys.max() - pys.min() + 1
        if not (18 <= w <= 45 and 18 <= h <= 45): continue
        cols = img[pys, pxs]
        meansat = float((cols.max(axis=1) - cols.min(axis=1)).mean())
        out.append((int(pxs.mean()), int(pys.mean()), meansat, len(pts)))
    return out

def dark_bbox(img):
    lum = img.sum(axis=2); dark = lum < 260; dark[:60, :] = False
    if dark.sum() < 1500: return None
    ys, xs = np.where(dark)
    cells = set(zip((ys // 20).tolist(), (xs // 20).tolist()))
    seen = set(); best = None
    for c in sorted(cells):
        if c in seen: continue
        stack = [c]; comp = set()
        while stack:
            cur = stack.pop()
            if cur in seen or cur not in cells: continue
            seen.add(cur); comp.add(cur)
            cy, cx = cur
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    n = (cy + dy, cx + dx)
                    if n in cells and n not in seen: stack.append(n)
        if best is None or len(comp) > best[0]: best = (len(comp), comp)
    comp = best[1]
    return (min(c for _, c in comp) * 20, min(r for r, _ in comp) * 20,
            (max(c for _, c in comp) + 1) * 20, (max(r for r, _ in comp) + 1) * 20)

def nm_state():
    return sh(f"ssh -o BatchMode=yes {CARD} "
              "'nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev | grep wifi; "
              "nmcli -t -f NAME,TYPE,DEVICE con show --active | grep -i wifi'")

def sa_size():
    return sh(f"ssh -o BatchMode=yes {CARD} 'wc -c < /tmp/d75b-sa.log'").strip()

def activity(base_conns, base_sa):
    st = nm_state(); sa_new = int(sa_size())
    return (st != base_conns or sa_new > int(base_sa)), st, sa_new

base_sa = sa_size()
base_conns = nm_state()
print(f"baseline sa.log bytes: {base_sa}")
print("baseline wifi state:", base_conns.replace("\n", " | "))

for attempt in range(1, 4):
    print(f"--- attempt {attempt} ---")
    sh(f"ssh -o BatchMode=yes {CARD} 'nmcli dev wifi rescan'")
    time.sleep(4)
    img = capture(f"d75b-att{attempt}")
    cands = sorted(blobs(img), key=lambda b: -b[2])
    if not cands:
        print("  no disc-sized saturated blob; retrying"); continue
    cx, cy, ms, n = cands[0]
    print(f"  brightest disc: ({cx},{cy}) meansat={ms:.0f} n={n}; "
          f"others: {[(b[0], b[1], round(b[2])) for b in cands[1:4]]}")
    t_disc = int(time.time())
    out = xtest(f"{cx} {cy} 150")
    print("  disc click:", out.strip(), f"t_disc={t_disc}")
    time.sleep(2.0)
    act, st, sa_new = activity(base_conns, base_sa)
    if act:
        print("  IMMEDIATE ACTIVATION after disc click (saved profile path)")
        print("  wifi state now:", st.replace("\n", " | "))
        print(f"  sa.log bytes: {base_sa} -> {sa_new}")
        print(f"T0_KIND=disc_click")
        print(f"CONNECT_CLICKED_T0 {t_disc}")
        sys.exit(0)
    time.sleep(0.5)
    img2 = capture(f"d75b-att{attempt}-pal")
    bbox = dark_bbox(img2)
    print("  palette bbox:", bbox)
    if bbox is None:
        print("  no palette detected; retrying"); continue
    x0, y0, x1, y1 = bbox
    tx, ty = cx + 88, cy + 86
    if not (x0 <= tx <= x1 and y0 <= ty <= y1):
        tx = (x0 + x1) // 2; ty = y0 + 66
        print(f"  offset target outside palette; using ({tx},{ty})")
    t_conn = int(time.time())
    out = xtest(f"{tx} {ty} 150")
    print("  connect click:", out.strip(), f"at ({tx},{ty}) t={t_conn}")
    time.sleep(4)
    act, st, sa_new = activity(base_conns, base_sa)
    print("  wifi state now:", st.replace("\n", " | "))
    print(f"  sa.log bytes: {base_sa} -> {sa_new}")
    if act:
        print(f"T0_KIND=connect_click")
        print(f"CONNECT_CLICKED_T0 {t_conn}")
        sys.exit(0)

print("FAILED: no NM activity after 3 attempts")
sys.exit(1)
