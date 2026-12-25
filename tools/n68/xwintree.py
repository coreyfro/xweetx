#!/usr/bin/env python3
"""xwintree.py — minimal X window inspector for the N68 VM guest (no xwininfo
on the image). Plain Python 3 + ctypes on libX11, like xo-xtest.py.

usage: xwintree.py list            # every window under root: <id> <name>
       xwintree.py has <win-id>    # prints EXISTS or GONE (hex id)
"""
import ctypes
import sys

L, UL, UI, I, P = ctypes.c_long, ctypes.c_ulong, ctypes.c_uint, ctypes.c_int, ctypes.c_void_p
POINTER = ctypes.POINTER
x = ctypes.CDLL("libX11.so.6")
B = ctypes.byref

ERRHANDLER = ctypes.CFUNCTYPE(I, P, P)
silent = ERRHANDLER(lambda d, e: 0)

x.XOpenDisplay.restype = P
x.XOpenDisplay.argtypes = [ctypes.c_char_p]
x.XSetErrorHandler.restype = ERRHANDLER
x.XSetErrorHandler.argtypes = [ERRHANDLER]
x.XDefaultRootWindow.restype = UL
x.XDefaultRootWindow.argtypes = [P]
x.XQueryTree.restype = I
x.XQueryTree.argtypes = [P, UL, POINTER(UL), POINTER(UL), POINTER(POINTER(UL)), POINTER(UI)]
x.XFetchName.restype = I
x.XFetchName.argtypes = [P, UL, POINTER(ctypes.c_char_p)]
x.XFree.argtypes = [P]
x.XGetWindowAttributes.restype = I
x.XGetWindowAttributes.argtypes = [P, UL, P]
x.XSetInputFocus.restype = I
x.XSetInputFocus.argtypes = [P, UL, UL, ctypes.c_ulong]  # dpy, w, revert_to, time
x.XSync.restype = I
x.XSync.argtypes = [P, I]


class Attr(ctypes.Structure):
    _fields_ = ([(n, I) for n in ("x", "y", "width", "height", "border", "depth")] +
                [("visual", P), ("root", UL)] +
                [(n, I) for n in ("klass", "bit_gravity", "win_gravity", "backing_store")] +
                [("planes", UI), ("pixel", UL), ("save_under", I), ("colormap", P),
                 ("map_installed", I), ("map_state", I), ("pad", L * 16)])


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "list"
    x.XSetErrorHandler(silent)  # a dead window is a BadWindow error, not a crash
    d = x.XOpenDisplay(None)
    if not d:
        print("NO-DISPLAY")
        return 1
    root = x.XDefaultRootWindow(d)

    if mode == "has":
        wid = int(sys.argv[2], 16)
        a = Attr()
        r = x.XGetWindowAttributes(d, wid, B(a))
        print("EXISTS" if r else "GONE")
        return 0

    if mode == "focus":
        # give the window X input focus so XTEST keystrokes land in it
        # (a manual zygote launch is not jarabe-tracked, so nothing else
        # focuses it). revert_to = RevertToParent (2), time = CurrentTime (0).
        wid = int(sys.argv[2], 16)
        r = x.XSetInputFocus(d, wid, 2, 0)
        x.XSync(d, 0)
        print("FOCUS-SET" if r else "FOCUS-FAIL")
        return 0

    # list: root's children (activity windows live here; Sugar runs no WM
    # reparenting in this launch pattern)
    parent, nchildren = UL(), UI()
    children = POINTER(UL)()
    if not x.XQueryTree(d, root, B(parent), B(parent), B(children), B(nchildren)):
        print("QUERYTREE-FAIL")
        return 1
    for i in range(nchildren.value):
        wid = children[i]
        namep = ctypes.c_char_p()
        named = x.XFetchName(d, wid, B(namep))
        name = namep.value.decode("utf-8", "replace") if named and namep.value else ""
        print("%#x %s" % (wid, name))
    x.XFree(children)
    return 0


if __name__ == "__main__":
    sys.exit(main())