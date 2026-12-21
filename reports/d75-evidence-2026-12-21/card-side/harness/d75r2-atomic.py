#!/usr/bin/env python3
"""d75r2-atomic.py — identify + click + palette + Connect in one tight loop.

D75 chain capture, cron-2330. The AP cache churns every ~10-30 s, so the
mesh icon for the target network must be located and clicked within seconds
of a capture. Steps per attempt:
  1. fb capture (filter NETGEAR63 already active -> matching disc is bright,
     non-matching dimmed to alpha 0.33).
  2. pixel-find the brightest saturated disc-like blob on the canvas.
  3. single-process 150 ms holdclick on it (K4 prescription).
  4. capture again; a palette is a large DARK region outside the toolbar.
  5. holdclick Connect at disc+(88,86) (K4/K11 verified offsets), validated
     to land inside the palette bbox.
  6. success signal = NM side: a new connection activating / device state
     change / GetSecrets in sa.log. Up to 3 attempts.
No passwords are ever typed (D75 row: this test needs none).
"""
import subprocess
import sys
import time

from PIL import Image
import numpy as np
from collections import defaultdict

CARD = "root@192.168.3.152"
CAM = "/home/skorpin/Build/Apps/artifacts/cam"


def sh(cmd, timeout=30):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True,
                       timeout=timeout)
    return r.stdout + r.stderr


def xtest(args):
    return sh(f"ssh -o BatchMode=yes {CARD} 'export DISPLAY=:0; "
              f"python3 /tmp/d75r2-holdclick.py {args}'")


def capture(name):
    sh(f"cd /home/skorpin/Build/Personal/xweetx && bash tools/fbcap.sh {name}")
    return np.asarray(Image.open(f"{CAM}/{name}.png").convert("RGB")).astype(int)


def blobs(img):
    """Saturated blobs on the canvas (toolbar rows excluded)."""
    mx = img.max(axis=2)
    mn = img.min(axis=2)
    colorful = ((mx - mn) > 60) & (mx > 80)
    colorful[:60, :] = False
    ys, xs = np.where(colorful)
    cells = defaultdict(list)
    for y, x in zip(ys, xs):
        cells[(y // 25, x // 25)].append((y, x))
    occupied = set(cells.keys())
    seen = set()
    out = []
    for c in sorted(occupied):
        if c in seen:
            continue
        stack = [c]
        comp = set()
        pts = []
        while stack:
            cur = stack.pop()
            if cur in seen or cur not in occupied:
                continue
            seen.add(cur)
            comp.add(cur)
            pts.extend(cells[cur])
            cy, cx = cur
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    n = (cy + dy, cx + dx)
                    if n in occupied and n not in seen:
                        stack.append(n)
        if len(pts) < 200:
            continue
        pys = np.array([p[0] for p in pts])
        pxs = np.array([p[1] for p in pts])
        w = pxs.max() - pxs.min() + 1
        h = pys.max() - pys.min() + 1
        if not (18 <= w <= 45 and 18 <= h <= 45):
            continue  # disc-sized only
        cols = img[pys, pxs]
        meansat = float((cols.max(axis=1) - cols.min(axis=1)).mean())
        out.append((int(pxs.mean()), int(pys.mean()), meansat, len(pts)))
    return out


def dark_bbox(img):
    """Bounding box of the largest dark region outside the toolbar (palette)."""
    lum = img.sum(axis=2)
    dark = lum < 260
    dark[:60, :] = False
    if dark.sum() < 1500:
        return None
    ys, xs = np.where(dark)
    # keep the largest connected component (coarse grid flood)
    cells = set(zip((ys // 20).tolist(), (xs // 20).tolist()))
    seen = set()
    best = None
    for c in sorted(cells):
        if c in seen:
            continue
        stack = [c]
        comp = set()
        while stack:
            cur = stack.pop()
            if cur in seen or cur not in cells:
                continue
            seen.add(cur)
            comp.add(cur)
            cy, cx = cur
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    n = (cy + dy, cx + dx)
                    if n in cells and n not in seen:
                        stack.append(n)
        if best is None or len(comp) > best[0]:
            best = (len(comp), comp)
    comp = best[1]
    y0 = min(r for r, _ in comp) * 20
    y1 = (max(r for r, _ in comp) + 1) * 20
    x0 = min(c for _, c in comp) * 20
    x1 = (max(c for _, c in comp) + 1) * 20
    return (x0, y0, x1, y1)


def nm_state():
    return sh(f"ssh -o BatchMode=yes {CARD} "
              "'nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev | grep wifi; "
              "nmcli -t -f NAME,TYPE,DEVICE con show --active | grep -i wifi'")


def sa_size():
    return sh(f"ssh -o BatchMode=yes {CARD} 'wc -c < /tmp/d75r2-sa.log'").strip()


base_sa = sa_size()
base_conns = nm_state()
print(f"baseline sa.log bytes: {base_sa}")
print("baseline wifi state:", base_conns.replace("\n", " | "))

for attempt in range(1, 4):
    print(f"--- attempt {attempt} ---")
    sh(f"ssh -o BatchMode=yes {CARD} 'nmcli dev wifi rescan' ")
    time.sleep(4)
    img = capture(f"d75r2-att{attempt}")
    cands = sorted(blobs(img), key=lambda b: -b[2])
    if not cands:
        print("  no disc-sized saturated blob; retrying")
        continue
    cx, cy, ms, n = cands[0]
    print(f"  brightest disc: ({cx},{cy}) meansat={ms:.0f} n={n}; "
          f"others: {[(b[0], b[1], round(b[2])) for b in cands[1:4]]}")
    out = xtest(f"{cx} {cy} 150")
    print("  click:", out.strip())
    time.sleep(1.8)
    img2 = capture(f"d75r2-att{attempt}-pal")
    bbox = dark_bbox(img2)
    print("  palette bbox:", bbox)
    if bbox is None:
        print("  no palette detected; retrying")
        continue
    x0, y0, x1, y1 = bbox
    tx, ty = cx + 88, cy + 86
    if not (x0 <= tx <= x1 and y0 <= ty <= y1):
        # fall back: first row centre inside the palette, below its header
        tx = (x0 + x1) // 2
        ty = y0 + 66
        print(f"  offset target outside palette; using ({tx},{ty})")
    out = xtest(f"{tx} {ty} 150")
    print("  connect click:", out.strip(), f"at ({tx},{ty})")
    time.sleep(4)
    st = nm_state()
    sa_new = sa_size()
    print("  wifi state now:", st.replace("\n", " | "))
    print(f"  sa.log bytes: {base_sa} -> {sa_new}")
    if st != base_conns or int(sa_new) > int(base_sa):
        print(f"SUCCESS attempt {attempt}: NM/sa activity detected; "
              f"t0 approx {int(time.time())}")
        print(f"CONNECT_CLICKED_T0 {int(time.time())}")
        sys.exit(0)

print("FAILED: no NM activity after 3 attempts")
sys.exit(1)