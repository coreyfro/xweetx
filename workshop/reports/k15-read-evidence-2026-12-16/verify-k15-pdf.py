#!/usr/bin/env python3
"""verify-k15-pdf.py — structural check of the generated test PDF (no external tools)."""
import re
import sys

data = open(sys.argv[1], "rb").read()
assert data.startswith(b"%PDF-1.4"), "bad header"
assert b"%%EOF" in data, "no EOF marker"
assert data.count(b" 0 obj") == 5, "unexpected object count"

startxref = int(data.rsplit(b"startxref", 1)[1].split(b"%%EOF")[0].strip())
xref = data[startxref:]
offs = [int(m) for m in re.findall(rb"(\d{10}) 00000 n", xref)]
assert len(offs) == 5, "xref entry count %d" % len(offs)
for i, off in enumerate(offs, 1):
    needle = ("%d 0 obj" % i).encode()
    assert data[off:off + len(needle)] == needle, "xref offset %d wrong" % i

# content stream present with the test text
assert b"BEETX K15 Read test" in data, "test text missing"
print("structure OK: 5 objects, xref offsets verified, %d bytes" % len(data))