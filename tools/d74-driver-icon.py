#!/usr/bin/env python3
"""d74-driver-icon.py — D74 proof driver, LIST-VIEW ACTIVITY-ICON mode (A-168).
RUNS INSIDE THE GUEST as olpc with the session env sourced (gwrap.sh).

A-168 (2026-12-21): the owner's exact gesture is a double-click on the ENTRY'S
ACTIVITY ICON in the Journal LIST view -- jarabe/journal/listview.py connects
cell_icon 'clicked' -> __icon_clicked_cb -> misc.resume() (~line 749), and
Return in the list view routes to the same cb (~line 772). A double-click on
the icon fires 'clicked' twice (press/release per click), so two double-clicks
= four resume calls -- the owner's "4 or 5 TurtleArt instances".

This driver sends NDC double-clicks at (X, Y) through ONE in-process XTEST
connection (true spacing; per-call subprocess startup would stretch it), then
polls the TurtleArt process + window census. With 0011 applied the expected
result is exactly ONE instance and a live Xorg.

usage: d74-driver-icon.py LABEL X Y [NDCCLICKS] [SPACING_S] [POLL_MAX_S]
  NDCCLICKS  default 2 (the owner's gesture: two double-clicks)
  SPACING_S  gap between double-clicks, default 0.4 s ("quick succession")
  POLL_MAX_S default 180

Log: /tmp/d74-a168-LABEL.log (also echoed to stdout).
Instances LEFT RUNNING for evidence; cleanup is a separate step.
"""
import ctypes
import subprocess
import sys
import time

LABEL, X, Y = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
NDC = int(sys.argv[4]) if len(sys.argv) > 4 else 2
SPACING = float(sys.argv[5]) if len(sys.argv) > 5 else 0.4
POLL_MAX = int(sys.argv[6]) if len(sys.argv) > 6 else 180

LOG = "/tmp/d74-a168-%s.log" % LABEL
logf = open(LOG, "w")
T0 = time.time()


def log(msg):
    line = "t=%6.1f %s" % (time.time() - T0, msg)
    print(line)
    logf.write(line + "\n")
    logf.flush()


def sh(cmd, timeout=60):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True,
                       timeout=timeout)
    return r.returncode, (r.stdout or "") + (r.stderr or "")


def ta_pids():
    rc, out = sh("ps w")
    pids = []
    for line in out.splitlines():
        if "TurtleArt" in line and "d74-driver" not in line:
            pids.append(line.split()[0])
    return pids


def ta_windows():
    rc, out = sh("python3 /root/o12-tools/win_count.py TurtleArt")
    return [l for l in out.splitlines() if l.startswith("WIN ")]


def census(phase):
    pids = ta_pids()
    wins = ta_windows()
    log("CENSUS %s: processes=%d %s windows=%d" % (phase, len(pids), pids, len(wins)))
    for w in wins:
        log("  win: %s" % w)
    return len(pids), len(wins)


# --- XTEST setup (same as xo-xtest.py / click_xy.py, proven on this image) ---
x11 = ctypes.CDLL("libX11.so.6")
xtst = ctypes.CDLL("libXtst.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XFlush.argtypes = [ctypes.c_void_p]
x11.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]
x11.XQueryPointer.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
    ctypes.POINTER(ctypes.c_void_p), ctypes.POINTER(ctypes.c_void_p),
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_uint)]
x11.XCloseDisplay.restype = None
x11.XCloseDisplay.argtypes = [ctypes.c_void_p]
xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int,
                                      ctypes.c_int, ctypes.c_int, ctypes.c_ulong]
xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
                                      ctypes.c_int, ctypes.c_ulong]

d = x11.XOpenDisplay(None)
if not d:
    log("FATAL: XOpenDisplay failed")
    sys.exit(2)

log("=== D74 A-168 icon proof: label=%s target=(%d,%d) ndclicks=%d spacing=%.2fs ==="
    % (LABEL, X, Y, NDC, SPACING))
census("baseline")

# Sanity: move first, confirm the pointer actually lands on target.
root = x11.XDefaultRootWindow(d) if hasattr(x11, "XDefaultRootWindow") else None
x11.XDefaultRootWindow.restype = ctypes.c_void_p
x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
root = x11.XDefaultRootWindow(d)
xtst.XTestFakeMotionEvent(d, -1, X, Y, 0)
x11.XSync(d, 0)
rx = ctypes.c_int(); ry = ctypes.c_int()
xr = ctypes.c_void_p(); wr = ctypes.c_void_p(); ch = ctypes.c_uint()
x11.XQueryPointer(d, root, ctypes.byref(xr), ctypes.byref(wr),
                  ctypes.byref(rx), ctypes.byref(ry),
                  ctypes.byref(ctypes.c_int()), ctypes.byref(ctypes.c_int()),
                  ctypes.byref(ch))
log("pointer after motion: (%d,%d) target=(%d,%d)" % (rx.value, ry.value, X, Y))
if abs(rx.value - X) > 2 or abs(ry.value - Y) > 2:
    log("FATAL: pointer did not reach target; aborting (no clicks sent)")
    x11.XCloseDisplay(d)
    sys.exit(3)


def dclick(seq):
    """One double-click: press/release, ~120 ms, press/release."""
    t = time.time() - T0
    xtst.XTestFakeButtonEvent(d, 1, 1, 0); x11.XFlush(d)
    time.sleep(0.04)
    xtst.XTestFakeButtonEvent(d, 1, 0, 0); x11.XFlush(d)
    time.sleep(0.12)
    xtst.XTestFakeButtonEvent(d, 1, 1, 0); x11.XFlush(d)
    time.sleep(0.04)
    xtst.XTestFakeButtonEvent(d, 1, 0, 0); x11.XFlush(d)
    log("dclick #%d sent (4 button events) at t=%.2f" % (seq, t))


for i in range(NDC):
    dclick(i + 1)
    if i < NDC - 1:
        time.sleep(SPACING)

# --- Poll the launch fallout ---
end = time.time() + POLL_MAX
last_n = 0
while time.time() < end:
    time.sleep(5)
    n, w = census("poll")
    if n == 0 and time.time() - T0 > 45:
        log("poll: zero processes 45 s in -- NOTHING LAUNCHED (unexpected for a "
            "positive proof leg); stopping poll")
        break
    last_n = n

pids = ta_pids()
log("post-poll instances: %d %s" % (len(pids), pids))
rc, out = sh("ps w | grep Xorg | grep -v grep")
log("Xorg check (pid 162 expected): rc=%d %s" % (rc, out.strip()[:200]))
log("instances LEFT RUNNING for evidence capture; cleanup is a separate step")
census("final")
log("=== done: label=%s ===" % LABEL)
x11.XCloseDisplay(d)
logf.close()