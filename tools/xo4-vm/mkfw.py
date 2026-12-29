#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""mkfw.py ROM DIR: from OLPC's firmware file (q7c07.rom) make what the virtual XO-4 starts from:
dropins.bin and stub.bin (what the XO-4's first boot stage leaves in memory) and flash.bin (the ROM with made-up
manufacturing data: serial number TEST0000001; without it the firmware stops and waits)."""
import os, struct, sys
r = open(sys.argv[1], 'rb').read(); d = sys.argv[2]; os.makedirs(d, exist_ok=True); assert len(r) == 0x200000
a, off = 0x20000, None
while r[a:a+4] == b'OBMD':
    n = struct.unpack('>I', r[a+4:a+8])[0]
    if r[a+16:a+32].split(b'\0')[0] == b'reset': off = a + 32 - 0x20000
    a = (a + 32 + n + 3) & ~3
open(d + '/dropins.bin', 'wb').write(r[0x20000:0x120000])
open(d + '/stub.bin', 'wb').write(struct.pack('<8I', *([0xe1a00000] * 4 + [0xea000000, 0x09000000 + off, 0xe51f000c, 0xe1a0f000])))
m = b''
for k, v in (('SN', b'TEST0000001\0'), ('U#', b'00000000-0000-0000-0000-000000000001\0'), ('cv', b'\0'), ('TS', b'SHIP\0'),
             ('KL', b'us\0'), ('KM', b'olpcm\0'), ('LO', b'en_US.UTF-8\0')):
    m = v + bytes([~len(v) & 255, len(v)]) + k.encode() + m
f = bytearray(r); f[0x1f0000:] = b'\xff' * 0x10000; f[-len(m):] = m; open(d + '/flash.bin', 'wb').write(f)
print('reset module at %#x' % (0x09000000 + off))
