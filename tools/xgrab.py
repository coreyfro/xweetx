#!/usr/bin/env python3
"""xgrab.py — screenshot the XO-1 screen through X itself (XGetImage), PNG out. K44 2026-12-28.

Why not /dev/fb0: on kernel 6.18.70-olpcmodern the geode fb0 read while X runs returns only the
top-left 600x450 quadrant, duplicated across the width, with the bottom half zero (verified
2026-12-28: rows 450-899 all zero, left 600 px == right 600 px, and no full-frame copy exists
anywhere in the 16 MB the device hands out). XGetImage reads X's own copy of the screen, which
is always complete. The bench camera went blind the same day, so this is the K44 picture path.

usage:  ssh root@192.168.3.152 'DISPLAY=:0 python /dev/stdin out.png' < tools/xgrab.py

The screen is depth 16 RGB565 (the panel's native format; XDefaultDepth says 16). The XImage
layout below is the one verified live on 2026-12-28 (data at 16, depth at 36, bytes_per_line at
40, bits_per_pixel at 44, masks at 48/52/56); sanity checks abort loudly if it ever differs.
Pixels are decoded from the masks (any bpp), written as RGB888 PNG. Stdlib only.
"""
import ctypes, struct, sys, zlib

ZPixmap = 2

x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XDefaultRootWindow.restype = ctypes.c_void_p
x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x11.XGetImage.restype = ctypes.c_void_p
x11.XGetImage.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
    ctypes.c_int, ctypes.c_int, ctypes.c_uint, ctypes.c_uint,
    ctypes.c_ulong, ctypes.c_int]
x11.XDestroyImage.argtypes = [ctypes.c_void_p]


def png(path, w, h, px):
    def chunk(t, data):
        c = struct.pack(">I", len(data)) + t + data
        return c + struct.pack(">I", zlib.crc32(t + data) & 0xffffffff)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n"
                + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(px, 6))
                + chunk(b"IEND", b""))


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "/tmp/xgrab.png"
    d = x11.XOpenDisplay(b":0")
    if not d:
        print("FAIL: no display :0"); return 1
    root = x11.XDefaultRootWindow(d)
    w, h = 1200, 900
    img = x11.XGetImage(d, root, 0, 0, w, h, 0xFFFFFFFF, ZPixmap)
    if not img:
        print("FAIL: XGetImage returned NULL"); return 1
    head = ctypes.string_at(img, 64)
    width, height = struct.unpack_from("<2i", head, 0)
    fmt = struct.unpack_from("<i", head, 12)[0]
    datap = struct.unpack_from("<I", head, 16)[0]
    byte_order = struct.unpack_from("<i", head, 20)[0]
    depth = struct.unpack_from("<i", head, 36)[0]
    bpl = struct.unpack_from("<i", head, 40)[0]
    bits = struct.unpack_from("<i", head, 44)[0]
    rmask, gmask, bmask = struct.unpack_from("<3I", head, 48)
    if not (width == w and height == h and fmt == ZPixmap and bpl == w * bits // 8
            and datap > 0x10000):
        print("FAIL: XImage layout unexpected: %dx%d fmt=%d bpl=%d bits=%d data=%08x"
              % (width, height, fmt, bpl, bits, datap)); return 1
    data = ctypes.string_at(datap, bpl * height)
    print("XImage %dx%d depth=%d bpp=%d bpl=%d byte_order=%d masks R=%08x G=%08x B=%08x"
          % (width, height, depth, bits, bpl, byte_order, rmask, gmask, bmask), file=sys.stderr)

    def shift(m):
        s = 0
        while m and not (m & 1):
            m >>= 1; s += 1
        return s
    def scale8(mask, s):
        n = bin(mask >> s).count("1")
        return (1 << n) - 1 if n else 0
    rs, gs, bs = shift(rmask), shift(gmask), shift(bmask)
    rmax, gmax, bmax = scale8(rmask, rs), scale8(gmask, gs), scale8(bmask, bs)
    if not (rmax and gmax and bmax):
        print("FAIL: unexpected masks"); return 1
    bpp = bits // 8
    if bpp == 2 and bpl == width * 2:
        # Fast path (16-bit, no row padding — the XO panel's RGB565 case): unpack the
        # pixels at C speed, map each through a precomputed 65536-entry RGB888 table,
        # and join per scanline. Pure stdlib; ~30x faster than the per-pixel loop on
        # the XO-1's CPU (the loop alone can take 30-120 s there, which looks like a hang).
        fmt = ("<%dH" if byte_order == 0 else ">%dH") % (width * height)
        pix = struct.unpack(fmt, data[:bpl * height])
        tab = [bytes((((v & rmask) >> rs) * 255 // rmax,
                      ((v & gmask) >> gs) * 255 // gmax,
                      ((v & bmask) >> bs) * 255 // bmax)) for v in range(65536)]
        px = bytearray()
        for y in range(height):
            px += b"\x00" + b"".join(map(tab.__getitem__,
                                         pix[y * width:(y + 1) * width]))
    else:
        px = bytearray()
        for y in range(height):
            row = data[y * bpl:(y + 1) * bpl]
            line = bytearray()
            for x in range(width):
                if bpp == 4:
                    p = (row[x * 4] | (row[x * 4 + 1] << 8)
                         | (row[x * 4 + 2] << 16) | (row[x * 4 + 3] << 24))
                elif bpp == 2:
                    p = row[x * 2] | (row[x * 2 + 1] << 8)
                else:
                    p = row[x]
                r = ((p & rmask) >> rs) * 255 // rmax
                g = ((p & gmask) >> gs) * 255 // gmax
                b = ((p & bmask) >> bs) * 255 // bmax
                line += bytes((r, g, b))
            px += b"\x00" + line
    png(out, width, height, bytes(px))
    x11.XDestroyImage(img)
    print("wrote %s %dx%d" % (out, width, height))
    return 0


sys.exit(main())