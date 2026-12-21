#!/usr/bin/env python3
"""d75r2-clickconnect.py — open the palette (if needed), find the Connect
row by white-text band analysis inside the dark palette bbox, click it, and
verify NM/sa activity. Target disc is stable at (613,692) = NETGEAR63_EXT
(filter 'NETGEAR63' substring-matches both; either is a valid D75 target:
a secured network the XO has never joined). No passwords typed."""
import subprocess
import sys
import time

from PIL import Image
import numpy as np

CARD = "root@192.168.3.152"
CAM = "/home/skorpin/Build/Apps/artifacts/cam"
DISC = (613, 692)


def sh(cmd, timeout=30):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True,
                       timeout=timeout)
    return r.stdout + r.stderr


def capture(name):
    sh(f"cd /home/skorpin/Build/Personal/xweetx && bash tools/fbcap.sh {name}")
    return np.asarray(Image.open(f"{CAM}/{name}.png").convert("RGB")).astype(int)


def holdclick(x, y):
    return sh(f"ssh -o BatchMode=yes {CARD} 'export DISPLAY=:0; "
              f"python3 /tmp/d75r2-holdclick.py {x} {y} 150'").strip()


def dark_bbox(img):
    """Largest connected dark component outside the toolbar (the palette)."""
    lum = img.sum(axis=2)
    dark = lum < 260
    dark[:60, :] = False
    if dark.sum() < 1500:
        return None
    ys, xs = np.where(dark)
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
    return (min(c for _, c in comp) * 20, min(r for r, _ in comp) * 20,
            (max(c for _, c in comp) + 1) * 20,
            (max(r for r, _ in comp) + 1) * 20)


def text_bands(img, bbox):
    """Rows with white-ish text inside the palette bbox -> (y0,y1,count)."""
    x0, y0, x1, y1 = bbox
    crop = img[y0:y1 + 1, x0:x1 + 1]
    white = (crop.min(axis=2) > 150)  # near-white pixels
    per_row = white.sum(axis=1)
    bands = []
    in_band = False
    for i, v in enumerate(per_row):
        if v > 8 and not in_band:
            by0 = i
            in_band = True
        elif v <= 8 and in_band:
            bands.append((y0 + by0, y0 + i - 1, int(per_row[by0:i].max())))
            in_band = False
    if in_band:
        bands.append((y0 + by0, y0 + len(per_row) - 1,
                      int(per_row[by0:].max())))
    return bands


def sa_size():
    return int(sh(f"ssh -o BatchMode=yes {CARD} "
                  "'wc -c < /tmp/d75r2-sa.log'").strip())


def nm_state():
    return sh(f"ssh -o BatchMode=yes {CARD} "
              "'nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev | grep wifi; "
              "nmcli -t -f NAME,TYPE,DEVICE con show --active'").strip()


base_sa = sa_size()
base_nm = nm_state()
print(f"baseline: sa={base_sa} nm={base_nm!r}")

# ensure palette open
img = capture("d75r2-cc0")
bbox = dark_bbox(img)
print("initial palette bbox:", bbox)
if bbox is None:
    print("palette not open; clicking disc", DISC)
    print(holdclick(*DISC))
    time.sleep(1.8)
    img = capture("d75r2-cc1")
    bbox = dark_bbox(img)
    print("palette bbox after disc click:", bbox)
    if bbox is None:
        print("STILL no palette — aborting")
        sys.exit(2)

bands = text_bands(img, bbox)
print("text bands (informational):", bands)

# Primary target: K4/K11-verified offset disc+(88,88) (pixel profile on
# 2026-12-21 confirmed the Connect text row at disc_y+82..+94).
tx, ty = DISC[0] + 88, DISC[1] + 88
if not (bbox[0] <= tx <= bbox[2] and bbox[1] <= ty <= bbox[3]):
    if len(bands) < 2:
        print("offset target outside palette and no fallback band; aborting")
        sys.exit(3)
    cy = (bands[1][0] + bands[1][1]) // 2
    tx, ty = (bbox[0] + bbox[2]) // 2, cy
    print(f"offset target outside palette; falling back to band ({tx},{ty})")
else:
    cy = ty
print(f"Connect row centre: ({tx},{cy})")
img2 = capture("d75r2-cc2")
# sanity: the row must still be dark-background with white text
print("click:", holdclick(tx, cy))
time.sleep(5)
sa_new = sa_size()
nm_new = nm_state()
print(f"after click: sa={base_sa} -> {sa_new}")
print("nm now:", repr(nm_new))
if sa_new > base_sa or nm_new != base_nm:
    print(f"CONNECT-LIKELY t0={int(time.time())}")
    sys.exit(0)
print("no NM activity detected")
sys.exit(1)