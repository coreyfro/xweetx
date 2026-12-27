#!/usr/bin/env python3
"""d46-viewtimer.py — view-switch timer for the VM bench (D46 / A-115).

Sugar's F1/F2/F3 (zoom_mesh/zoom_group/zoom_home, jarabe/view/keyhandler.py)
switch views INSIDE the one home window and map no new window, so the D35
window watcher (d35-watch.py / d36-winpoll.py, window-tree census) cannot
time them. This tool polls the ROOT WINDOW PIXELS instead (XGetImage, ZPixmap)
and reports, with host-clock epochs:

  * REF    — the first frame (the pre-press reference).
  * CHG    — every frame that differs from the previous one: epoch, hashes,
             exact changed-tile count (64x64 tiles, md5 per tile) and a
             sampled changed-pixel estimate (every 4th pixel, x4 — an exact
             count costs more than one poll interval). big=1 when the sampled
             count exceeds --noise (a real view change); big=0 frames are
             noise-level (e.g. a blinking caret) and do NOT reset the hold
             clock used for QUIET.
  * QUIET  — fired once per quiet period when nothing above --noise has
             changed for --stable seconds: the "first stable frame" report.
             stable_since = the epoch of the first observation of the frame
             that is stable (its CHG line, or REF if nothing ever changed).
  * DONE   — summary: polls, changes, quiet periods, poll gaps.

The driver presses keys (tools/xo-xtest.py key F1|F3) at known epochs and
correlates: onset latency = first big CHG after the press; settle = the QUIET
that follows (stable_since = the first stable frame). On the VM bench it runs
HOST-side against the Xvfb the guest's Sugar renders to (vxo.sh / A-88), so
the measurement path stays short and off the guest's slirp bridge; presses go
through the same X server (XTEST), so onset includes event delivery + Sugar
processing + render-back.

usage: d46-viewtimer.py [DURATION] [INTERVAL] [--stable SECS] [--noise PX]
env:   DISPLAY (default :0)
exit:  0 after DURATION or on SIGTERM (DONE is always printed).
"""
import ctypes
import hashlib
import os
import signal
import sys
import time

# ------------------------------------------------------------------- args
pos = []
STABLE_HOLD = 1.0
NOISE_PX = 300
args = sys.argv[1:]
i = 0
while i < len(args):
    if args[i] == "--stable" and i + 1 < len(args):
        STABLE_HOLD = float(args[i + 1]); i += 2
    elif args[i] == "--noise" and i + 1 < len(args):
        NOISE_PX = int(args[i + 1]); i += 2
    elif not args[i].startswith("--"):
        pos.append(args[i]); i += 1
    else:
        i += 1
DURATION = float(pos[0]) if len(pos) > 0 else 60.0
INTERVAL = float(pos[1]) if len(pos) > 1 else 0.1

# ------------------------------------------------------------- X bindings
x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XDefaultRootWindow.restype = ctypes.c_void_p
x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x11.XGetGeometry.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
                             ctypes.POINTER(ctypes.c_void_p),
                             ctypes.POINTER(ctypes.c_int),
                             ctypes.POINTER(ctypes.c_int),
                             ctypes.POINTER(ctypes.c_uint),
                             ctypes.POINTER(ctypes.c_uint),
                             ctypes.POINTER(ctypes.c_uint),
                             ctypes.POINTER(ctypes.c_uint)]
x11.XGetImage.restype = ctypes.c_void_p
x11.XGetImage.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_int,
                          ctypes.c_int, ctypes.c_uint, ctypes.c_uint,
                          ctypes.c_ulong, ctypes.c_int]
x11.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]
# ignore-all error handler (a BadWindow during Sugar churn must not kill us)
CFUNCTYPE = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p)
_err = CFUNCTYPE(lambda d, e: 0)
x11.XSetErrorHandler(_err)


class XImage(ctypes.Structure):
    """The Xlib ZPixmap image struct (Xlib.h _XImage); fields we read."""
    _fields_ = [
        ("width", ctypes.c_int), ("height", ctypes.c_int),
        ("xoffset", ctypes.c_int), ("format", ctypes.c_int),
        ("data", ctypes.c_void_p),
        ("byte_order", ctypes.c_int), ("bitmap_unit", ctypes.c_int),
        ("bitmap_bit_order", ctypes.c_int), ("bitmap_pad", ctypes.c_int),
        ("depth", ctypes.c_int), ("bytes_per_line", ctypes.c_int),
        ("bits_per_pixel", ctypes.c_int),
        ("red_mask", ctypes.c_ulong), ("green_mask", ctypes.c_ulong),
        ("blue_mask", ctypes.c_ulong),
        ("obd", ctypes.c_int), ("obp", ctypes.c_int), ("obl", ctypes.c_int),
        ("obr", ctypes.c_int), ("oxt", ctypes.c_int),
    ]


ZPixmap = 2
TILE = 64
SAMP_STRIDE = 4  # sample every 4th pixel in each direction; estimate = n*16

d = x11.XOpenDisplay(os.environ.get("DISPLAY", ":0").encode())
if not d:
    print("VIEWTIMER FATAL no display", flush=True)
    sys.exit(1)
root = x11.XDefaultRootWindow(d)
x11.XSync(d, 0)
gw = ctypes.c_uint(); gh = ctypes.c_uint()
gx = ctypes.c_int(); gy = ctypes.c_int()
_rr = ctypes.c_void_p(); _bw = ctypes.c_uint(); _dp = ctypes.c_uint()
# NB: this Xlib's XGetGeometry does NOT tolerate NULL output pointers
# (segfaults) — pass real objects for every out-arg.
if not x11.XGetGeometry(d, root, ctypes.byref(_rr), ctypes.byref(gx),
                        ctypes.byref(gy), ctypes.byref(gw), ctypes.byref(gh),
                        ctypes.byref(_bw), ctypes.byref(_dp)):
    print("VIEWTIMER FATAL XGetGeometry failed", flush=True)
    sys.exit(1)
W, H = gw.value, gh.value


def grab():
    """One root-window frame -> (bytes, bytes_per_line, bits_per_pixel), or
    None on failure. `data` is read as a raw pointer (c_void_p): a c_char_p
    field would NUL-truncate the pixel buffer and string_at past it."""
    img = x11.XGetImage(d, root, gx.value, gy.value, W, H,
                        ctypes.c_ulong(~0), ZPixmap)
    if not img:
        return None
    xi = XImage.from_address(img)
    bpp = xi.bits_per_pixel
    if bpp not in (8, 16, 24, 32):
        return None
    bpl = xi.bytes_per_line
    n = bpl * xi.height
    if n <= 0 or n > 64 * 1024 * 1024:  # sanity: wrong struct read guard
        return None
    return ctypes.string_at(xi.data, n), bpl, bpp


def tile_hashes(buf, bpl, bppb):
    """md5 per 64x64 tile, row-major; exact tile comparison basis."""
    tw, th = (W + TILE - 1) // TILE, (H + TILE - 1) // TILE
    out = []
    m = hashlib.md5
    for ty in range(th):
        y0 = ty * TILE
        y1 = min(y0 + TILE, H)
        for tx in range(tw):
            x0 = tx * TILE
            x1 = min(x0 + TILE, W)
            nb = (x1 - x0) * bppb
            out.append(m(b"".join(buf[y * bpl + x0 * bppb:
                                      y * bpl + x0 * bppb + nb]
                                  for y in range(y0, y1))).hexdigest())
    return out, tw * th


def samp_diff(a, b, bpl, bppb):
    """Sampled changed-pixel estimate (stride SAMP_STRIDE px both axes)."""
    n = 0
    for y in range(0, H, SAMP_STRIDE):
        base = y * bpl
        for x in range(0, W, SAMP_STRIDE):
            o = base + x * bppb
            if a[o:o + bppb] != b[o:o + bppb]:
                n += 1
    return n * SAMP_STRIDE * SAMP_STRIDE


stop = [False]


def on_term(signum, frame):
    stop[0] = True


signal.signal(signal.SIGTERM, on_term)
signal.signal(signal.SIGINT, on_term)

# ------------------------------------------------------------------- run
now = time.time
t0 = now()
g0 = grab()
if g0 is None:
    print("VIEWTIMER FATAL XGetImage failed", flush=True)
    sys.exit(1)
buf0, bpl, BPP = g0
bppb = BPP // 8
ref_hash = hashlib.sha1(buf0).hexdigest()[:10]

print("VIEWTIMER START %.3f display=%s %dx%d@%dbpp interval=%.3f stable=%.1f noise=%d"
      % (t0, os.environ.get("DISPLAY", "?"), W, H, BPP, INTERVAL,
         STABLE_HOLD, NOISE_PX), flush=True)
print("VIEWTIMER REF %.3f hash=%s" % (t0, ref_hash), flush=True)

prev_buf, prev_hash = buf0, ref_hash
prev_tiles, prev_ntiles = tile_hashes(buf0, bpl, bppb)
cur_view_t = t0          # first observation of the current view-level frame
quiet_fired = False
polls = chg = bigchg = quiet = gaps = 0
maxgap = 0.0
last_t = t0

while not stop[0] and now() - t0 < DURATION:
    time.sleep(max(0.0, INTERVAL - (now() - last_t)))
    t = now()
    gap = t - last_t
    if gap > maxgap:
        maxgap = gap
    if gap > INTERVAL * 2.5:
        gaps += 1
    last_t = t
    polls += 1
    g = grab()
    if g is None:
        continue
    buf = g[0]
    fh = hashlib.sha1(buf).hexdigest()[:10]
    if fh == prev_hash:
        if not quiet_fired and t - cur_view_t >= STABLE_HOLD:
            quiet += 1
            print("VIEWTIMER QUIET %.3f stable_since=%.3f held=%.3f"
                  % (t, cur_view_t, t - cur_view_t), flush=True)
            quiet_fired = True
        continue
    tiles, ntiles = tile_hashes(buf, bpl, bppb)
    changed = sum(1 for a, b in zip(prev_tiles, tiles) if a != b)
    samp = samp_diff(prev_buf, buf, bpl, bppb)
    big = 1 if samp > NOISE_PX else 0
    chg += 1
    if big:
        bigchg += 1
    print("VIEWTIMER CHG %.3f hash=%s prev=%s tiles=%d/%d ndiff~=%d big=%d"
          % (t, fh, prev_hash, changed, ntiles, samp, big), flush=True)
    if big:
        cur_view_t = t
        quiet_fired = False
    prev_buf, prev_hash = buf, fh
    prev_tiles, prev_ntiles = tiles, ntiles

print("VIEWTIMER DONE polls=%d chg=%d big=%d quiet=%d gaps=%d maxgap=%.3f"
      % (polls, chg, bigchg, quiet, gaps, maxgap), flush=True)
sys.exit(0)