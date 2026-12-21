#!/usr/bin/env python3
"""d74-driver-resume.py — D74 repro driver, resume-activation mode.
RUNS INSIDE THE GUEST as olpc with the session env sourced (gwrap.sh).

0.122 has NO row-activated handler (verified in source 2026-12-20): the
activation paths that reach misc.resume() are the DETAIL view's Resume button
and its Return key. AT-SPI stopped reporting the Resume button on this image
lineage (run 11), so the proven trigger is Return (journal_open.py A-95 note).
Each Return in Detail View = one misc.resume() call = one activation.

usage: d74-driver-resume.py LABEL UID [NACTIVATIONS] [INTERVAL_S] [POLL_MAX_S]

Protocol: ShowObject(uid) via gdbus -> wait for the detail view (or a direct
window) -> N Return keypresses INTERVAL_S apart -> poll every 5 s up to
POLL_MAX_S logging TurtleBlocks process count + TurtleArt window count ->
instances LEFT RUNNING for evidence; cleanup is a separate step.
Log: /tmp/d74-repro-LABEL.log (also echoed to stdout).
"""
import subprocess
import sys
import time

LABEL, UID = sys.argv[1], sys.argv[2]
NACT = int(sys.argv[3]) if len(sys.argv) > 3 else 5
INTERVAL = float(sys.argv[4]) if len(sys.argv) > 4 else 0.8
POLL_MAX = int(sys.argv[5]) if len(sys.argv) > 5 else 240

LOG = "/tmp/d74-repro-%s.log" % LABEL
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
    wins = []
    for line in out.splitlines():
        if line.startswith("WIN "):
            wins.append(line)
    return wins


def census(phase):
    pids = ta_pids()
    wins = ta_windows()
    log("CENSUS %s: processes=%d %s windows=%d" % (phase, len(pids), pids, len(wins)))
    for w in wins:
        log("  win: %s" % w)
    return len(pids), len(wins)


log("=== D74 repro (resume mode): label=%s uid=%s n=%d interval=%.1fs pollmax=%ds ==="
    % (LABEL, UID, NACT, INTERVAL, POLL_MAX))
census("baseline")

# 1) ShowObject: reveals the detail view (0.122) or may resume directly.
rc, out = sh("gdbus call --session --dest org.laptop.Journal "
             "--object-path /org/laptop/Journal "
             "--method org.laptop.Journal.ShowObject '%s'" % UID, 30)
log("SHOWOBJECT rc=%d %s" % (rc, out.strip()[:160]))
time.sleep(3)
n0, w0 = census("after-showobject")

# 2) Rapid-fire activations: Return in Detail View -> misc.resume() each time.
# Single-process burst: one X connection, true INTERVAL_S spacing (per-key
# subprocess calls cost ~0.6 s of python startup under TCG -- that silently
# stretched the "fast" matrix).
import ctypes

x11 = ctypes.CDLL("libX11.so.6")
xtst = ctypes.CDLL("libXtst.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XStringToKeysym.restype = ctypes.c_ulong
x11.XStringToKeysym.argtypes = [ctypes.c_char_p]
x11.XKeysymToKeycode.restype = ctypes.c_uint
x11.XKeysymToKeycode.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XFlush.argtypes = [ctypes.c_void_p]
xtst.XTestFakeKeyEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint,
                                   ctypes.c_int, ctypes.c_ulong]

d = x11.XOpenDisplay(None)
ks = x11.XStringToKeysym(b"Return")
kc = x11.XKeysymToKeycode(d, ks)
log("burst: keycode=%d interval=%.2fs n=%d" % (kc, INTERVAL, NACT))
for i in range(NACT):
    t_press = time.time() - T0
    xtst.XTestFakeKeyEvent(d, kc, 1, 0)
    xtst.XTestFakeKeyEvent(d, kc, 0, 0)
    x11.XFlush(d)
    log("activation #%d (Return, in-process): sent at t=%.2f" % (i + 1, t_press))
    if i < NACT - 1:
        time.sleep(INTERVAL)
x11.XCloseDisplay(d) if hasattr(x11, "XCloseDisplay") else None

# 3) Poll the launch fallout.
end = time.time() + POLL_MAX
last_n = 0
while time.time() < end:
    time.sleep(5)
    n, w = census("poll")
    if n == 0 and last_n == 0 and time.time() - T0 > 40:
        log("poll: zero processes 40 s in -- nothing launched; aborting poll")
        break
    last_n = n

pids = ta_pids()
log("post-poll instances: %d %s" % (len(pids), pids))
log("instances LEFT RUNNING for evidence capture; cleanup is a separate step")
census("final")
log("=== done: label=%s ===" % LABEL)
logf.close()