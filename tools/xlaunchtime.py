#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""xlaunchtime.py -- the moment an activity's window appears, without polling (A-265).

usage: xlaunchtime.py BUNDLE_ID [TIMEOUT_S]
  Start it BEFORE the launch and wait for its READY line; it prints
    READY <uptime>
    MAPPED <uptime> <window id>      exit 0   first NEW window of that bundle, mapped (launch screens skipped)
    TIMEOUT                          exit 2
  <uptime> is on /proc/uptime's clock, so subtract the caller's `cut -d' ' -f1 /proc/uptime` taken at exec.

Why: the older loop (win_count.py, then `sleep 2`) looks only every ~2.5 s and starts a Python each time on the
one CPU the activity needs. K8's 81 launches fell on three values 2.5 s apart. This sleeps in the kernel
until the X server sends an event, so it costs the launch almost nothing. Run it as the session user.
"""
import ctypes
import os
import select
import sys
import time

L, UL, I, P = ctypes.c_long, ctypes.c_ulong, ctypes.c_int, ctypes.c_void_p
x = ctypes.CDLL("libX11.so.6")
B = ctypes.byref


class Attr(ctypes.Structure):
    _fields_ = ([(n, I) for n in ("x", "y", "width", "height", "border", "depth")] + [("visual", P), ("root", UL)] +
                [(n, I) for n in ("klass", "bit_gravity", "win_gravity", "backing_store")] +
                [("planes", UL), ("pixel", UL), ("save_under", I), ("colormap", UL), ("map_installed", I),
                 ("map_state", I), ("pad", L * 16)])


class Ev(ctypes.Structure):              # the common head of the window events
    _fields_ = [("type", I), ("serial", UL), ("send", I), ("display", P), ("a", UL), ("b", UL), ("pad", L * 24)]


for name, res, args in (
        ("XOpenDisplay", P, [ctypes.c_char_p]), ("XDefaultRootWindow", UL, [P]), ("XConnectionNumber", I, [P]),
        ("XInternAtom", UL, [P, ctypes.c_char_p, I]), ("XSelectInput", I, [P, UL, L]), ("XPending", I, [P]),
        ("XNextEvent", I, [P, P]), ("XFree", I, [P]), ("XSync", I, [P, I]),
        ("XGetWindowAttributes", I, [P, UL, P]),
        ("XGetWindowProperty", I, [P, UL, UL, L, L, I, UL, P, P, P, P, P])):
    f = getattr(x, name)
    f.restype, f.argtypes = res, args

HANDLER = ctypes.CFUNCTYPE(I, P, P)
ignore = HANDLER(lambda d, e: 0)         # windows vanish while we look at them: not an error here
x.XSetErrorHandler.argtypes = [HANDLER]
x.XSetErrorHandler(ignore)

CREATE, MAP, PROPERTY = 16, 19, 28
SUBSTRUCTURE, STRUCTURE, PROPCHANGE = 1 << 19, 1 << 17, 1 << 22


def uptime():
    return time.clock_gettime(time.CLOCK_BOOTTIME)


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    want, limit = sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 120.0
    d = x.XOpenDisplay((os.environ.get("DISPLAY") or ":0").encode())
    if not d:
        sys.exit("xlaunchtime: no display")
    root = x.XDefaultRootWindow(d)
    a_bundle, a_type = x.XInternAtom(d, b"_SUGAR_BUNDLE_ID", 0), x.XInternAtom(d, b"_SUGAR_WINDOW_TYPE", 0)

    def prop(w, atom):
        t, f, n, more, data = UL(), I(), UL(), UL(), P()
        if x.XGetWindowProperty(d, w, atom, 0, 1024, 0, 0, B(t), B(f), B(n), B(more), B(data)) or not data:
            return ""
        s = ctypes.string_at(data, n.value).decode("utf-8", "replace").strip("\0") if f.value == 8 else ""
        x.XFree(data)
        return s

    def mapped(w):
        at = Attr()
        return bool(x.XGetWindowAttributes(d, w, B(at))) and at.map_state != 0

    x.XSelectInput(d, root, SUBSTRUCTURE)
    x.XSync(d, 0)
    new, ev, end = set(), Ev(), uptime() + limit
    print("READY %.3f" % uptime(), flush=True)
    while True:
        while x.XPending(d):
            x.XNextEvent(d, B(ev))
            now = uptime()
            if ev.type == CREATE and ev.a == root:
                w = ev.b
                new.add(w)
                x.XSelectInput(d, w, STRUCTURE | PROPCHANGE)
            elif ev.type == MAP:
                w = ev.b
            elif ev.type == PROPERTY:
                w = ev.a
            else:
                continue
            if w in new and prop(w, a_bundle) == want and prop(w, a_type) != "launcher" and mapped(w):
                print("MAPPED %.3f 0x%x" % (now, w), flush=True)
                return 0
        left = end - uptime()
        if left <= 0:
            print("TIMEOUT", flush=True)
            return 2
        select.select([x.XConnectionNumber(d)], [], [], left)


if __name__ == "__main__":
    sys.exit(main())
