#!/usr/bin/env python3
"""mk-k15-pdf.py — build a small, valid one-page PDF for K15-Read.

A-79 (2026-12-16): "Use any small PDF of ours (e.g. one built with python3
from text), never a file from the internet." Pure stdlib; the xref offsets are
computed, so the file is structurally valid for Evince (Read's engine).
"""
import sys

LINES = [
    "BEETX K15 Read test",
    "",
    "Generated locally by Hermes for work package K15",
    "(Read on a real document in the Journal).",
    "",
    "If Read renders this page, the",
    "Journal -> Read path works end to end.",
]

def esc(s):
    return s.replace("\\", r"\\").replace("(", r"\(").replace(")", r"\)")

content = "BT\n/F1 22 Tf\n72 720 Td\n30 TL\n"
for ln in LINES:
    content += "(%s) Tj T*\n" % esc(ln)
content += "ET"
cb = content.encode("ascii")

objs = [
    b"<< /Type /Catalog /Pages 2 0 R >>",
    b"<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
    b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] "
    b"/Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>",
    b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
    b"<< /Length " + str(len(cb)).encode() + b" >>\nstream\n" + cb + b"\nendstream",
]

out = bytearray(b"%PDF-1.4\n%\xe2\xe3\xcf\xd3\n")
offsets = []
for i, o in enumerate(objs, 1):
    offsets.append(len(out))
    out += ("%d 0 obj\n" % i).encode() + o + b"\nendobj\n"
xref_pos = len(out)
out += b"xref\n0 %d\n" % (len(objs) + 1)
out += b"0000000000 65535 f \n"
for off in offsets:
    out += ("%010d 00000 n \n" % off).encode()
out += (b"trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n"
        % (len(objs) + 1, xref_pos))

path = sys.argv[1]
with open(path, "wb") as f:
    f.write(bytes(out))
print("wrote %s (%d bytes)" % (path, len(out)))