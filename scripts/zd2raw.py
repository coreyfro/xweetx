#!/usr/bin/env python3
"""zd2raw.py — convert an OLPC .zd z-block container to a raw disk image.

Format (decoded 2026-12-15 from 32023o4.zd, A-75):
  line 1: "zblocks: <hex blocksize> <hex blockcount>"
  then repeated: "zblock: <dec index> <hex stored-size> sha256 <hash>\n"
                 followed by exactly <stored-size> bytes of ZLIB-compressed
                 block data, then a "\n" separator before the next header.
  Each stored block decompresses to exactly <blocksize> bytes; the manifest
  sha256 covers the DECOMPRESSED block (block 0 of 32023o4.zd = all zeros,
  sha256 matches sha256(b"\x00"*131072)). Blocks absent from the manifest are
  zero blocks (the container never stores them).

Usage: python3 zd2raw.py IN.zd OUT.raw
Verifies EVERY stored block (length + sha256) and fails closed on any mismatch.
Writes a sparse output of blockcount*blocksize bytes.
"""
import hashlib
import re
import sys
import zlib

zin, zout = sys.argv[1], sys.argv[2]
ZHDR = re.compile(rb"^zblock: ([0-9a-f]+) ([0-9a-f]+) sha256 ([0-9a-f]{64})\s*$")

with open(zin, "rb") as f:
    data = f.read()

first = data.split(b"\n", 1)[0].decode()
parts = first.split()
assert parts[0] == "zblocks:", f"unexpected header: {first!r}"
blocksize = int(parts[1], 16)
blockcount = int(parts[2], 16)
print(f"header: blocksize={blocksize} (0x{blocksize:x}) blockcount={blockcount} "
      f"-> raw size {blockcount * blocksize} bytes")

out = open(zout, "wb")
try:
    out.truncate(blockcount * blocksize)  # sparse file of the full raw size
    pos = data.find(b"\n", 0) + 1  # skip the "zblocks:" header line
    nblocks = 0
    seen = {}
    while True:
        nl = data.find(b"\n", pos)
        if nl < 0:
            break
        m = ZHDR.match(data[pos:nl])
        if not m:
            print(f"DIAG: stop after {nblocks} blocks at pos={pos} "
                  f"(file {len(data)}); next 120 bytes: {data[pos:pos + 120]!r}")
            break
        idx = int(m.group(1), 16)
        if idx >= blockcount:
            sys.exit(f"FATAL: block index {idx:x} >= blockcount {blockcount}")
        ssize = int(m.group(2), 16)
        sha = m.group(3)
        dstart = nl + 1
        dend = dstart + ssize
        if dend > len(data):
            sys.exit(f"FATAL: block {idx} data runs past EOF")
        comp = data[dstart:dend]
        try:
            raw = zlib.decompress(comp)
        except zlib.error as e:
            sys.exit(f"FATAL: block {idx}: zlib decompress failed: {e}")
        if len(raw) != blocksize:
            sys.exit(f"FATAL: block {idx}: decompressed {len(raw)} != {blocksize}")
        h = hashlib.sha256(raw).hexdigest().encode()
        if h != sha:
            sys.exit(f"FATAL: block {idx}: sha256 mismatch {h.decode()} != {sha.decode()}")
        if idx in seen:
            print(f"note: block {idx} stored twice (same sha as first occurrence: "
                  f"{seen[idx] == sha})")
        seen[idx] = (sha == seen.get(idx, sha)) if idx in seen else True
        out.seek(idx * blocksize)
        out.write(raw)
        nblocks += 1
        pos = dend
        # skip the separator newline(s) before the next header
        while pos < len(data) and data[pos:pos + 1] == b"\n":
            pos += 1
    print(f"stored+verified blocks: {nblocks} (of {blockcount}; "
          f"{blockcount - nblocks} zero blocks implied)")
    if nblocks == 0:
        sys.exit("FATAL: no blocks parsed")
    # verify sparseness/size
    out.flush()
    import os
    st = os.stat(zout)
    print(f"wrote {zout}: logical {st.st_size} bytes, on-disk {st.st_blocks * 512} bytes")
    if st.st_size != blockcount * blocksize:
        sys.exit("FATAL: output size mismatch")
finally:
    out.close()
print("ZD2RAW_OK")