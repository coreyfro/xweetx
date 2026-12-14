#!/usr/bin/env python3
"""fb2png.py — decode a raw XO framebuffer dump (full frame) to PNG.

The XO-1's /dev/graphics/fb0 is 1200x900, RGB565 little-endian, stride
2400 B/row (no padding). This converts one such dump to a plain RGB PNG,
stdlib only (zlib + struct) — no ImageMagick needed on either end, which
matters because the card ships no image tools.

Usage:
    # card: dump the framebuffer, pipe it out (dropbear: no scp)
    cat /dev/graphics/fb0 | ssh root@192.168.3.152 'cat > /tmp/fb.raw'  # via hop
    python3 tools/fb2png.py /tmp/fb.raw /tmp/fb.png

Companion: fbcrop.py decodes a CROP of the same format (used to compare a
rendered region against AT-SPI-reported extents — the F1 evidence path).
"""
import zlib, struct, sys

def fb2png(src, dst):
    raw = open(src, 'rb').read()
    w, h = 1200, 900
    rows = []
    for y in range(h):
        base = y * 2400
        row = bytearray()
        for x in range(w):
            v = raw[base + 2*x] | (raw[base + 2*x + 1] << 8)
            row += bytes(((v >> 11) << 3, ((v >> 5) & 0x3F) << 2, (v & 0x1F) << 3))
        rows.append(b'\x00' + bytes(row))
    px = b''.join(rows)
    def chunk(t, data):
        c = struct.pack('>I', len(data)) + t + data
        return c + struct.pack('>I', zlib.crc32(t + data) & 0xffffffff)
    png = (b'\x89PNG\r\n\x1a\n'
           + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0))
           + chunk(b'IDAT', zlib.compress(px, 6))
           + chunk(b'IEND', b''))
    open(dst, 'wb').write(png)
    print('wrote', dst)

if __name__ == '__main__':
    fb2png(sys.argv[1], sys.argv[2])