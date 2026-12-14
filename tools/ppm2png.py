#!/usr/bin/env python3
"""ppm2png.py — convert a P6 PPM image to PNG (stdlib only).

Third leg of the cron-1030 fb-decode chain: when a capture comes out as
netpbm PPM (P6: "P6", "<w> <h>", "255", then raw RGB rows) instead of a raw
framebuffer dump, this turns it into a viewable PNG without ImageMagick.

Usage:
    python3 tools/ppm2png.py /tmp/capture.ppm /tmp/capture.png

Sibling tools: fb2png.py (full raw fb0 dump) and fbcrop.py (crop of the
same raw format).
"""
import zlib, struct

def read_ppm(p):
    d = open(p, 'rb').read()
    hdr = []
    i = 0
    while len(hdr) < 3:
        j = d.index(b'\n', i)
        hdr.append(d[i:j])
        i = j + 1
    return int(hdr[1].split()[0]), int(hdr[1].split()[1]), d[i:]

def ppm2png(src, dst):
    w, h, px = read_ppm(src)
    raw = b''.join(b'\x00' + px[y*w*3:(y+1)*w*3] for y in range(h))
    def chunk(t, data):
        c = struct.pack('>I', len(data)) + t + data
        return c + struct.pack('>I', zlib.crc32(t + data) & 0xffffffff)
    png = (b'\x89PNG\r\n\x1a\n'
           + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0))
           + chunk(b'IDAT', zlib.compress(raw, 6))
           + chunk(b'IEND', b''))
    open(dst, 'wb').write(png)
    print('wrote', dst, w, 'x', h)

if __name__ == '__main__':
    import sys
    ppm2png(sys.argv[1], sys.argv[2])