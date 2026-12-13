import ctypes, struct, sys
x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
U = ctypes.c_ulong
d = x11.XOpenDisplay(None)

def grab(w, path):
    img = x11.XGetImage(d, U(w), 0, 0, 1200, 900, 0xFFFFFFFF, 2)  # ZPixmap
    if not img:
        print(f"0x{w:x}: XGetImage FAILED"); return
    head = ctypes.string_at(img, 96)
    # find the two ints 1200 and 900 near the start (width,height,xoffset layout)
    ints = struct.unpack_from("<24i", head, 0)
    print(f"0x{w:x} first 24 ints: {ints[:12]}")
    # locate data pointer: a plausible heap pointer value
    words = struct.unpack_from("<24I", head, 0)
    dp = None
    for off, val in enumerate(words):
        if 0x800000 <= val <= 0xf0000000 and off % 4 == 0:
            dp = (off, val); break
    if not dp:
        print("  no data pointer found"); return
    off, val = dp
    print(f"  candidate data ptr @off {off}: 0x{val:x}")
    raw = ctypes.string_at(val, 1200 * 900 * 4)
    open(path, "wb").write(raw)
    print(f"  wrote {path} ({len(raw)} bytes)")

for w, p in [(int(sys.argv[1], 16), sys.argv[2])]:
    grab(w, p)