#!/usr/bin/env python3
"""fbcrop.py — decode a CROP of a raw XO framebuffer dump to PNG.

Same format as fb2png.py (1200x900 overall, RGB565 LE, stride 2400 B/row)
but writes only the rectangle (x0, y0, w, h) — used to compare a RENDERED
screen region against the extents AT-SPI reports for the same widget (the
cron-1030 Finding F1 evidence: rendered toolbar vs reported button extents
did not match).

Usage:
    python3 tools/fbcrop.py /tmp/fb.raw /tmp/crop.png <x0> <y0> <w> <h>

Runs on the card or the Pi (stdlib only). See fb2png.py for how to pull the
raw dump off the card (SSH pipe; no scp on dropbear).
"""
import zlib, struct, sys

def fb2crop(src, dst, x0, y0, w, h):
    raw = open(src, 'rb').read()
    rows = []
    for y in range(y0, y0 + h):
        base = y * 2400
        row = bytearray()
        for x in range(x0, x0 + w):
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
    print('wrote', dst, f'{w}x{h} from ({x0},{y0})')

if __name__ == '__main__':
    src, dst = sys.argv[1], sys.argv[2]
    x0, y0, w, h = map(int, sys.argv[3:7])
    fb2crop(src, dst, x0, y0, w, h)