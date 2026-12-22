#!/usr/bin/env python3
"""Generate bench/realworld/test.pdf for the real-world benchmark (A-185/D83).

Stdlib only. Writes a classic PDF 1.4: uncompressed object bodies, plain xref
table, no object streams, no cross-reference streams, no transparency, no
embedded fonts (base-14 Helvetica only) -- everything a 2008 Evince/poppler
renders without complaint. 12 pages, each with a heading, body text and one
simple vector drawing; page numbers are big so the row-12 jump to page 10 is
verifiable from phone video.

Usage: python3 make-test-pdf.py [output.pdf]   (default: test.pdf beside it)
"""
import sys, os

PAGE_W, PAGE_H = 595, 842  # A4 portrait

# ---------------------------------------------------------------- drawings
# Each drawing: a list of path ops emitted into the content stream.
# Ops use user-space coords (origin bottom-left). Keep them simple: lines,
# rectangles, circles via bezier, polygons. Stroke only, black, 2 pt.

def _circle(cx, cy, r):
    # 4-arc circle approximation, kappa = 0.5522847498
    k = 0.5522847498 * r
    return [
        f"{cx-r:.1f} {cy:.1f} m",
        f"{cx-r:.1f} {cy+k:.1f} {cx-k:.1f} {cy+r:.1f} {cx:.1f} {cy+r:.1f} c",
        f"{cx+k:.1f} {cy+r:.1f} {cx+r:.1f} {cy+k:.1f} {cx+r:.1f} {cy:.1f} c",
        f"{cx+r:.1f} {cy-k:.1f} {cx+k:.1f} {cy-r:.1f} {cx:.1f} {cy-r:.1f} c",
        f"{cx-k:.1f} {cy-r:.1f} {cx-r:.1f} {cy-k:.1f} {cx-r:.1f} {cy:.1f} c",
    ]

def _poly(pts, close=True):
    ops = [f"{pts[0][0]:.1f} {pts[0][1]:.1f} m"]
    ops += [f"{x:.1f} {y:.1f} l" for x, y in pts[1:]]
    if close:
        ops.append("h")
    return ops

def drawing(name):
    cx, cy = 297, 430          # centre of the drawing area
    if name == "axes-and-diagonal":
        return [f"120 330 m 475 330 l S", f"120 330 m 120 560 l S",
                f"120 330 m 475 560 l S"]
    if name == "nested-rectangles":
        return [f"170 350 255 190 re S", f"210 390 175 110 re S"]
    if name == "circle":
        return _circle(cx, cy, 110) + ["S"]
    if name == "triangle":
        return _poly([(cx, cy+120), (cx-130, cy-90), (cx+130, cy-90)]) + ["S"]
    if name == "star":
        import math
        pts = []
        for i in range(10):
            ang = math.pi/2 + i*math.pi/5
            r = 125 if i % 2 == 0 else 52
            pts.append((cx + r*math.cos(ang), cy + r*math.sin(ang)))
        return _poly(pts) + ["S"]
    if name == "zigzag":
        pts = [(120 + i*44, 380 + (70 if i % 2 else 0)) for i in range(9)]
        return _poly(pts, close=False) + ["S"]
    if name == "grid":
        ops = []
        for i in range(5):
            ops.append(f"{150+i*74} 330 m {150+i*74} 560 l S")
            ops.append(f"150 {330+i*57} m {446} {330+i*57} l S")
        return ops
    if name == "concentric-circles":
        ops = []
        for r in (120, 85, 50):
            ops += _circle(cx, cy, r) + ["S"]
        return ops
    if name == "diamond":
        return _poly([(cx, cy+130), (cx+110, cy), (cx, cy-130), (cx-110, cy)]) + ["S"]
    if name == "bar-chart":
        ops = []
        heights = (70, 130, 95, 160, 115)
        for i, h in enumerate(heights):
            x = 165 + i*58
            ops.append(f"{x} 330 40 {h} re S")
        ops.append(f"150 330 m 460 330 l S")
        return ops
    if name == "spiral":
        import math
        pts = []
        for i in range(120):
            t = i / 119.0
            ang = t * 4 * math.pi
            r = 12 + t * 115
            pts.append((cx + r*math.cos(ang), cy + r*math.sin(ang)))
        return _poly(pts, close=False) + ["S"]
    if name == "house":
        return [f"200 340 195 130 re S",          # body
                f"185 470 m 297 570 l 410 470 l h S",  # roof
                f"270 340 55 85 re S"]            # door
    raise SystemExit(f"unknown drawing {name!r}")

PAGES = [
    ("axes-and-diagonal", "Two axes and a diagonal line."),
    ("nested-rectangles", "One rectangle inside another."),
    ("circle", "A single circle drawn with four bezier arcs."),
    ("triangle", "A triangle."),
    ("star", "A five-pointed star."),
    ("zigzag", "A zigzag polyline."),
    ("grid", "A five-by-five grid of lines."),
    ("concentric-circles", "Three concentric circles."),
    ("diamond", "A diamond."),
    ("bar-chart", "Five bars over a baseline. The jump target."),
    ("spiral", "A spiral drawn as a polyline."),
    ("house", "A house: body, roof and door."),
]

BODY = ("This file exists only to time page rendering in the Read activity. "
        "Each page carries a heading, a short paragraph and one simple vector "
        "drawing, so the renderer has real work to do but nothing exotic. "
        "The file is deliberately boring: plain PDF 1.4, no transparency, no "
        "compressed object streams, no embedded fonts, because a 2008 Evince "
        "must render every page identically to a modern one. Page numbers are "
        "large and distinct on purpose: the benchmark jumps straight to page "
        "ten, and that jump has to be visible from the phone video.")

def esc(s):
    return s.replace("\\", r"\\").replace("(", r"\(").replace(")", r"\)")

def page_content(idx, name, caption):
    heading = f"Page {idx+1} of 12"
    ops = [
        # heading
        "BT /F2 30 Tf 72 750 Td (" + esc(heading) + ") Tj ET",
        # caption line
        "BT /F1 12 Tf 72 720 Td (" + esc(name.replace("-", " ")) + ": " + esc(caption) + ") Tj ET",
        # drawing
        "2 w 0 G 0 g",
    ]
    ops += drawing(name)
    # body text, wrapped manually at ~88 chars
    words = BODY.split()
    lines, cur = [], ""
    for w in words:
        if len(cur) + len(w) + 1 > 88:
            lines.append(cur); cur = w
        else:
            cur = (cur + " " + w).strip()
    if cur:
        lines.append(cur)
    y = 250
    for ln in lines:
        ops.append(f"BT /F1 12 Tf 72 {y} Td (" + esc(ln) + ") Tj ET")
        y -= 18
    return "\n".join(ops) + "\n"

def build_pdf(path):
    objs = {}          # objnum -> bytes body (without "N 0 obj" wrapper)
    n_pages = len(PAGES)
    # 1 catalog, 2 pages tree, then per page: page obj + content obj
    # layout: 1=catalog 2=pages 3=font F1 4=font F2
    # page i (0-based): page obj = 5+2i, content obj = 6+2i
    kids = " ".join(f"{5+2*i} 0 R" for i in range(n_pages))
    objs[1] = b"<< /Type /Catalog /Pages 2 0 R >>"
    objs[2] = (f"<< /Type /Pages /Kids [{kids}] /Count {n_pages} >>").encode()
    objs[3] = b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"
    objs[4] = b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>"
    for i, (name, caption) in enumerate(PAGES):
        pnum, cnum = 5 + 2*i, 6 + 2*i
        objs[pnum] = (f"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {PAGE_W} {PAGE_H}] "
                      f"/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents {cnum} 0 R >>").encode()
        stream = page_content(i, name, caption).encode("latin-1")
        objs[cnum] = (f"<< /Length {len(stream)} >>\nstream\n").encode() + stream + b"\nendstream"

    out = bytearray(b"%PDF-1.4\n%\xe2\xe3\xcf\xd3\n")   # binary comment line per spec
    offsets = {}
    for num in sorted(objs):
        offsets[num] = len(out)
        out += f"{num} 0 obj\n".encode() + objs[num] + b"\nendobj\n"
    xref_pos = len(out)
    size = max(objs) + 1
    out += f"xref\n0 {size}\n".encode()
    out += b"0000000000 65535 f \n"
    for num in range(1, size):
        out += f"{offsets[num]:010d} 00000 n \n".encode()
    out += (f"trailer\n<< /Size {size} /Root 1 0 R >>\nstartxref\n{xref_pos}\n%%EOF\n").encode()
    with open(path, "wb") as f:
        f.write(bytes(out))
    return len(out)

if __name__ == "__main__":
    dest = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "test.pdf")
    n = build_pdf(dest)
    print(f"wrote {dest} ({n} bytes, {len(PAGES)} pages)")