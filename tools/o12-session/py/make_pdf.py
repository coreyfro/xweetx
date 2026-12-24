#!/usr/bin/env python3
"""make_pdf.py — build a small, valid one-page PDF locally (never from the
internet; A-79). Copy of workshop/reports/k15-read-evidence-2026-12-16/mk-k15-pdf.py
(proven: Evince/Poppler accept the structure), retitled for the O12 re-test.
Pure stdlib; xref offsets computed.

usage: make_pdf.py OUTPATH
"""
import sys

LINES = [
    "BEETX O12 Read re-test",
    "",
    "Generated locally by Hermes for the O12 card session",
    "(K15 Read re-test on the N17 image with shared-mime-info).",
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
    out += ("%d 0 obj\n" % i).encode() + o + b"\nendobj"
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
