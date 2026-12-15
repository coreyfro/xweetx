#!/usr/bin/env python3
"""fb2png.py -- decode a raw XO framebuffer dump (or a crop of it) to PNG. Stdlib only.

FORMAT (architect, 2026-12-15, A-61): while X runs, the XO-1 framebuffer holds X's own format: depth 24, so 32 bits
per pixel, XRGB8888 little-endian (bytes B, G, R, X), 1200x900, stride 4800 bytes. One full frame is 4,320,000
bytes. /sys/class/graphics/fb0 still says 16 bpp because that is the console's mode, set before X started; X
programs the geode hardware directly and fbdev's view goes stale. Decoding an X frame as RGB565 gives a 1-pixel
two-colour stripe everywhere (white XRGB 00FFFFFF reads as words FFFF, 00FF). That was Q-K1-1. Only a text
console with no X uses --bpp 16 (RGB565, stride 2400).

Usage:
    python3 tools/fb2png.py RAW PNG                      # full frame, X's format
    python3 tools/fb2png.py RAW PNG --crop X0 Y0 W H     # a rectangle (screen coordinates = X coordinates)
    python3 tools/fb2png.py RAW PNG --bpp 16             # text console only
A dump shorter than a full frame (the old 2,160,000-byte captures hold the top 450 rows) is decoded as far as it
goes, with a warning.
"""
import struct
import sys
import zlib

W, H = 1200, 900


def decode(raw, bpp=32, x0=0, y0=0, w=W, h=H):
    stride = W * bpp // 8
    have = len(raw) // stride
    if y0 + h > have:
        print(f'fb2png: dump holds {have} rows; decoding rows {y0}..{min(y0 + h, have) - 1} only', file=sys.stderr)
        h = max(0, have - y0)
    rows = []
    for y in range(y0, y0 + h):
        base = y * stride
        out = bytearray()
        if bpp == 32:
            line = raw[base + 4 * x0: base + 4 * (x0 + w)]
            for i in range(0, len(line), 4):
                out += bytes((line[i + 2], line[i + 1], line[i]))      # B,G,R,X -> R,G,B
        else:
            for x in range(x0, x0 + w):
                v = raw[base + 2 * x] | (raw[base + 2 * x + 1] << 8)
                out += bytes(((v >> 11) << 3, ((v >> 5) & 0x3F) << 2, (v & 0x1F) << 3))
        rows.append(b'\x00' + bytes(out))
    return w, h, b''.join(rows)


def png(path, w, h, px):
    def chunk(t, data):
        c = struct.pack('>I', len(data)) + t + data
        return c + struct.pack('>I', zlib.crc32(t + data) & 0xffffffff)
    with open(path, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n'
                + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0))
                + chunk(b'IDAT', zlib.compress(px, 6))
                + chunk(b'IEND', b''))


def main(argv):
    if len(argv) < 2:
        print(__doc__, file=sys.stderr)
        return 2
    src, dst, rest = argv[0], argv[1], argv[2:]
    bpp, crop = 32, (0, 0, W, H)
    while rest:
        a = rest.pop(0)
        if a == '--bpp':
            bpp = int(rest.pop(0))
        elif a == '--crop':
            crop = tuple(int(rest.pop(0)) for _ in range(4))
        else:
            print(f'fb2png: unknown argument {a}', file=sys.stderr)
            return 2
    if bpp not in (16, 32):
        print('fb2png: --bpp is 32 (X running) or 16 (text console)', file=sys.stderr)
        return 2
    raw = open(src, 'rb').read()
    w, h, px = decode(raw, bpp, *crop)
    png(dst, w, h, px)
    print(f'wrote {dst} {w}x{h} from ({crop[0]},{crop[1]}) at {bpp} bpp')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
