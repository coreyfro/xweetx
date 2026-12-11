#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""homeview.py — crop-only xwd analysis for the start->home-view timing.

Decodes just the frame-bar band and a subsampled viewport (no full PNG), so a
4.3 MB geode frame checks in well under a second. Calibrated 2026-12-10:
  home view:    viewport mean > 200, bar p50 < 100   (geode 252/40, fbdev 251/65)
  activity UI:  viewport ~147 (Memorize), fails the viewport test
Usage: homeview.py file.xwd [file2.xwd ...]
Prints: <path> bar_p50=<n> viewport_mean=<n> HOME|not-home
"""
import struct, sys

def _shift(mask):
    s = 0
    while not (mask & 1):
        mask >>= 1
        s += 1
    return s

def crop_stats(path):
    d = open(path, "rb").read()
    w, h = struct.unpack_from(">II", d, 16)
    bpl = struct.unpack_from(">I", d, 48)[0]
    rm, gm, bm = struct.unpack_from(">III", d, 56)
    bpp = bpl // w
    off = len(d) - h * bpl
    fmt = "<I" if bpp == 4 else "<H"
    sz = 4 if bpp == 4 else 2
    rs, gs, bs = _shift(rm), _shift(gm), _shift(bm)
    rmax = (rm >> rs)
    gmax = (gm >> gs)
    bmax = (bm >> bs)

    def lum(px):
        r = ((px & rm) >> rs) * 255 // rmax
        g = ((px & gm) >> gs) * 255 // gmax
        b = ((px & bm) >> bs) * 255 // bmax
        return (r + g + b) // 3

    def row_y(y):
        return off + y * bpl

    # bar band: y 30..80, x 100..1100
    vals = []
    for y in range(30, 80):
        base = row_y(y) + 100 * sz
        for x in range(100, 1100):
            vals.append(lum(struct.unpack_from(fmt, d, base + (x - 100) * sz)[0]))
    vals.sort()
    bar_p50 = vals[len(vals) // 2]

    # viewport: y 150..800, x 100..1100, every 4th pixel each way
    tot = n = 0
    for y in range(150, 800, 4):
        base = row_y(y) + 100 * sz
        for x in range(100, 1100, 4):
            tot += lum(struct.unpack_from(fmt, d, base + (x - 100) * sz)[0])
            n += 1
    return bar_p50, tot // n

def main():
    for path in sys.argv[1:]:
        try:
            bar, view = crop_stats(path)
            verdict = "HOME" if (view > 200 and bar < 100) else "not-home"
            print("%s bar_p50=%d viewport_mean=%d %s" % (path, bar, view, verdict))
        except Exception as e:
            print("%s ERROR %s" % (path, e))

if __name__ == "__main__":
    main()