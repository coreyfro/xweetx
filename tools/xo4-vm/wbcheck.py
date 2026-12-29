#!/usr/bin/env python3
# wbcheck.py -- brightness gate for XO-4 VM frames (N86 round 6; N85 uses it).
# N86 found the display can stay dark for 60+ s after boot while the kernel
# console is already up, so fixed waits raced it and wizard clicks landed on a
# dark screen. Gate the clicks on a frame that is actually bright.
# The wizard screen measures ~253 mean grayscale; the darkest dark frame
# measured well under 20, so THRESH=100 has ~20x margin on both sides.
# Usage: wbcheck.py FILE.png   (exit 0 = bright enough, 1 = still dark)
import sys
from PIL import Image

THRESH = 100
img = Image.open(sys.argv[1]).convert("L")
mean = sum(img.getdata()) / (img.width * img.height)
print("%.1f" % mean)
sys.exit(0 if mean >= THRESH else 1)