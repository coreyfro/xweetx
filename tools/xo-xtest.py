#!/usr/bin/env python3
# xo-xtest.py - minimal XTEST input injector for the XO-1 / Sugar (no xdotool on the card).
# Plain Python 3 + ctypes on libX11/libXtst; no other dependencies. Synthesizes
# pointer/keyboard input so activity launch + resume tests can be driven headlessly.
# Runs inside the chroot as olpc, same env Sugar gets: DISPLAY=:0, no XAUTHORITY.
# usage: xo-xtest.py pos
#        xo-xtest.py move X Y
#        xo-xtest.py click [button]        (button default 1)
#        xo-xtest.py dclick [X Y]          (double-click at pointer or X Y;
#                                           journal rows open on a real
#                                           double-click — select+Return is
#                                           focus-flaky)
#        xo-xtest.py type TEXT             (lowercase letters; A-Z via shift)
#        xo-xtest.py type -                (text from stdin; for secrets — never
#                                           echoed, never in argv)
#        xo-xtest.py key KEYSYM            (e.g. Return, space, Tab)
#        xo-xtest.py drag X1 Y1 X2 Y2 [steps]  (press-move-release; Paint lines, block snaps)
import ctypes, os, sys, time

x11 = ctypes.CDLL("libX11.so.6")
xtst = ctypes.CDLL("libXtst.so.6")

x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XCloseDisplay.argtypes = [ctypes.c_void_p]
x11.XFlush.argtypes = [ctypes.c_void_p]
x11.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]
x11.XDefaultRootWindow.restype = ctypes.c_void_p
x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x11.XQueryPointer.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
    ctypes.POINTER(ctypes.c_void_p), ctypes.POINTER(ctypes.c_void_p),
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_uint)]
x11.XStringToKeysym.restype = ctypes.c_ulong
x11.XStringToKeysym.argtypes = [ctypes.c_char_p]
x11.XKeysymToKeycode.restype = ctypes.c_uint
x11.XKeysymToKeycode.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XKeycodeToKeysym.restype = ctypes.c_ulong
x11.XKeycodeToKeysym.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int]

xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int,
    ctypes.c_int, ctypes.c_int, ctypes.c_ulong]
xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
    ctypes.c_int, ctypes.c_ulong]
xtst.XTestFakeKeyEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
    ctypes.c_int, ctypes.c_ulong]

def pos(d):
    root = x11.XDefaultRootWindow(d)
    rx, ry = ctypes.c_int(), ctypes.c_int()
    wx, wy = ctypes.c_int(), ctypes.c_int()
    r, c = ctypes.c_void_p(), ctypes.c_void_p()
    mask = ctypes.c_uint()
    x11.XQueryPointer(d, root, ctypes.byref(r), ctypes.byref(c),
        ctypes.byref(rx), ctypes.byref(ry), ctypes.byref(wx), ctypes.byref(wy),
        ctypes.byref(mask))
    return rx.value, ry.value

KEYSYM_NAMES = {
    "*": "asterisk", "=": "equal", "+": "plus", "-": "minus", "/": "slash",
    "(": "parenleft", ")": "parenright", ".": "period", ",": "comma",
    "?": "question", "!": "exclam", '"': "quotedbl", "'": "apostrophe",
    ":": "colon", ";": "semicolon", "<": "less", ">": "greater",
    "[": "bracketleft", "]": "bracketright", "{": "braceleft",
    "}": "braceright", "\\": "backslash", "|": "bar", "_": "underscore",
    "#": "numbersign", "$": "dollar", "%": "percent", "&": "ampersand",
    "@": "at", "~": "asciitilde", "^": "asciicircum", "`": "grave",
}

def _fake(d, kc, press):
    xtst.XTestFakeKeyEvent(d, kc, 1 if press else 0, 0)

def key(d, sym, press):
    ks = x11.XStringToKeysym(KEYSYM_NAMES.get(sym, sym).encode())
    if not ks:
        print("no keysym", sym); return False
    kc = x11.XKeysymToKeycode(d, ks)
    if not kc:
        print("no keycode for", sym); return False
    # A symbol can live on a shifted keymap level (e.g. * = shift+8 on US):
    # XKeysymToKeycode finds it, but pressing the keycode alone would type the
    # level-0 character (8, not *). Hold Shift when the symbol is not level 0.
    hold_shift = False
    if x11.XKeycodeToKeysym(d, kc, 0) != ks:
        for lvl in (1, 2):
            if x11.XKeycodeToKeysym(d, kc, lvl) == ks:
                hold_shift = (lvl == 1)
                break
    if hold_shift and press:
        _fake(d, x11.XKeysymToKeycode(d, x11.XStringToKeysym(b"Shift_L")), True)
    _fake(d, kc, press)
    if hold_shift and not press:
        _fake(d, x11.XKeysymToKeycode(d, x11.XStringToKeysym(b"Shift_L")), False)
    return True

def main():
    _d = os.environ.get("DISPLAY", ":0")   # card default; VM runs point DISPLAY at the Xvfb
    d = x11.XOpenDisplay(_d if isinstance(_d, bytes) else _d.encode())
    if not d:
        print("FAIL: XOpenDisplay(:0) returned NULL"); sys.exit(1)
    cmd = sys.argv[1] if len(sys.argv) > 1 else "pos"
    if cmd == "pos":
        x, y = pos(d)
        print("pointer at", x, y)
    elif cmd == "move":
        x, y = int(sys.argv[2]), int(sys.argv[3])
        xtst.XTestFakeMotionEvent(d, -1, x, y, 0)
        x11.XFlush(d); time.sleep(0.1); x11.XSync(d, 0)
        print("moved to", pos(d))
    elif cmd == "click":
        b = int(sys.argv[2]) if len(sys.argv) > 2 else 1
        xtst.XTestFakeButtonEvent(d, b, 1, 0)
        x11.XFlush(d); time.sleep(0.08)
        xtst.XTestFakeButtonEvent(d, b, 0, 0)
        x11.XFlush(d); x11.XSync(d, 0)
        print("clicked button", b, "at", pos(d), "t=%.3f" % time.time())
    elif cmd == "dclick":
        # Real double-click: two press/release pairs ~150 ms apart, inside the
        # double-click window. Needed to OPEN journal entries (single click only
        # selects; Return activation depends on which widget has focus).
        if len(sys.argv) > 3:
            xtst.XTestFakeMotionEvent(d, -1, int(sys.argv[2]), int(sys.argv[3]), 0)
            x11.XFlush(d); time.sleep(0.12)
        for i in range(2):
            xtst.XTestFakeButtonEvent(d, 1, 1, 0)
            x11.XFlush(d); time.sleep(0.05)
            xtst.XTestFakeButtonEvent(d, 1, 0, 0)
            x11.XFlush(d); time.sleep(0.1 if i == 0 else 0.05)
        x11.XSync(d, 0)
        print("double-clicked at", pos(d), "t=%.3f" % time.time())
    elif cmd == "drag":
        x1, y1 = int(sys.argv[2]), int(sys.argv[3])
        x2, y2 = int(sys.argv[4]), int(sys.argv[5])
        steps = int(sys.argv[6]) if len(sys.argv) > 6 else 12
        xtst.XTestFakeMotionEvent(d, -1, x1, y1, 0)
        x11.XFlush(d); time.sleep(0.15)
        xtst.XTestFakeButtonEvent(d, 1, 1, 0)
        x11.XFlush(d); time.sleep(0.15)
        for i in range(1, steps + 1):
            xtst.XTestFakeMotionEvent(d, -1,
                x1 + (x2 - x1) * i // steps, y1 + (y2 - y1) * i // steps, 0)
            x11.XFlush(d); time.sleep(0.03)
        xtst.XTestFakeButtonEvent(d, 1, 0, 0)
        x11.XFlush(d); time.sleep(0.1)
        x11.XSync(d, 0)
        print("dragged", (x1, y1), "->", (x2, y2))
    elif cmd == "type":
        # "type -" reads the text from stdin instead of argv: for secrets
        # (e.g. the WP-HW2 throwaway passphrase) that must never appear in
        # ps/argv/transcripts. Stdin mode never echoes the text either.
        from_stdin = len(sys.argv) > 2 and sys.argv[2] == "-"
        if from_stdin:
            text = sys.stdin.read().rstrip("\n")
        else:
            text = sys.argv[2]
        for ch in text:
            if ch == " ":
                key(d, "space", True); key(d, "space", False)
            elif ch.isupper():
                key(d, "Shift_L", True); time.sleep(0.03)
                key(d, ch.lower(), True); key(d, ch.lower(), False)
                key(d, "Shift_L", False)
            else:
                key(d, ch, True); key(d, ch, False)
            x11.XFlush(d); time.sleep(0.05)
        x11.XSync(d, 0)
        if from_stdin:
            print("typed %d chars from stdin" % len(text))
        else:
            print("typed", repr(text))
    elif cmd == "key":
        sym = sys.argv[2]
        # Combo support: "ALT-F4", "CTRL-ALT-T" — modifiers held while the
        # main key is pressed/released, released in reverse order.
        MODMAP = {"ALT": "Alt_L", "CTRL": "Control_L", "SHIFT": "Shift_L",
                  "META": "Super_L", "SUPER": "Super_L"}
        if "-" in sym and sym.upper() not in ("PAGE-UP", "PAGE-DOWN"):
            parts = sym.split("-")
            mods = [MODMAP.get(m.upper(), m) for m in parts[:-1]]
            main = parts[-1]
            for m in mods:
                if not key(d, m, True):
                    sys.exit(2)
            time.sleep(0.05)
            ok = key(d, main, True)
            time.sleep(0.05)
            key(d, main, False)
            for m in reversed(mods):
                key(d, m, False)
            if not ok:
                sys.exit(2)
        else:
            if not key(d, sym, True):
                sys.exit(2)
            key(d, sym, False)
        x11.XFlush(d); x11.XSync(d, 0)
        print("pressed", sym)
    else:
        print("unknown command", cmd); sys.exit(2)
    x11.XCloseDisplay(d)

if __name__ == "__main__":
    main()