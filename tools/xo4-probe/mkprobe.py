#!/usr/bin/env python3
"""mkprobe.py PROBE.bin ZIMAGE OUT: put the kernel (device tree appended, header fixed) behind the probe."""
import struct, sys
p = bytearray(open(sys.argv[1], 'rb').read()); k = open(sys.argv[2], 'rb').read()
k += b'\0' * (-len(k) % 4)
off = (len(p) + 0xffff) & ~0xffff
p += b'\0' * (off - len(p))
s = x = 0
for v, in struct.iter_unpack('<I', k):
    s = (s + v) & 0xffffffff; x = (((x << 1) | (x >> 31)) & 0xffffffff) ^ v
struct.pack_into('<IIII', p, 0x34, off, len(k), s, x)
struct.pack_into('<I', p, 0x2c, off + len(k))
assert struct.unpack_from('<I', p, 0x24)[0] == 0x016f2818
open(sys.argv[3], 'wb').write(p + k); print(sys.argv[3], off + len(k), 'kernel at', hex(off))
