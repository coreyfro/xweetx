#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""zimage-dtb-fix.py [--check] FILE...

Make an ARM zImage with an APPENDED device tree loadable by OLPC Open Firmware (XO-4).

The firmware's zImage loader (ofw: cpu/arm/linux.fth, init-zimage?) copies only the range the zImage
header declares -- offset 0x28 (start) to offset 0x2c (end, = _edata) -- to linux-base. A device tree
appended after the zImage is outside that range, so it is silently dropped; the kernel then falls back
to the firmware's own tree (root compatible "olpc,xo-cl4" only), matches no machine and stops before it
can print anything. That was the XO-4's first boot (2026-11-12).

This sets the header's end field to cover the appended tree. The decompressor itself never reads that
field (it finds _edata through its own LC1 table, then looks for the DTB right after it), so only loaders
see the change. Refuses anything that isn't a zImage with a DTB directly after the declared end.
Idempotent. --check only verifies (exit 1 if a file still drops its DTB).
"""
import struct
import sys

ZMAGIC = 0x016F2818
FDT_MAGIC = b"\xd0\x0d\xfe\xed"


def fix(path, check_only):
    data = bytearray(open(path, "rb").read())
    if len(data) < 0x30:
        return f"{path}: too short for a zImage", False
    magic, start, end = struct.unpack_from("<III", data, 0x24)
    if magic != ZMAGIC:
        return f"{path}: not an ARM zImage (magic {magic:#x})", False
    if end - start == len(data):
        # already covers the whole file: fine if a DTB sits somewhere after the kernel proper
        has_dtb = data.find(FDT_MAGIC, 0x30) != -1
        return f"{path}: OK, firmware loads all {len(data)} bytes" + ("" if has_dtb else " (no DTB appended?)"), True
    if end - start > len(data):
        return f"{path}: header end {end:#x} is beyond the file ({len(data):#x})", False
    tail = end - start                       # where the kernel proper ends in the file
    if data[tail:tail + 4] != FDT_MAGIC:
        return f"{path}: no device tree right after the zImage (at {tail:#x})", False
    dtb_size = struct.unpack_from(">I", data, tail + 4)[0]
    if tail + dtb_size > len(data):
        return f"{path}: appended DTB claims {dtb_size} bytes, only {len(data) - tail} present", False
    if check_only:
        return f"{path}: DROPS its DTB (header end {end:#x}, file {len(data):#x}); run without --check", False
    struct.pack_into("<I", data, 0x2c, start + len(data))
    open(path, "wb").write(data)
    return f"{path}: fixed: header end {end:#x} -> {start + len(data):#x} (DTB {dtb_size} bytes now loaded)", True


def main(argv):
    check = "--check" in argv
    files = [a for a in argv if a != "--check"]
    if not files:
        print(__doc__)
        return 2
    ok = True
    for f in files:
        msg, good = fix(f, check)
        print(msg)
        ok = ok and good
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
