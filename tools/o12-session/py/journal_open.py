#!/usr/bin/env python3
"""journal_open.py UID NEEDLE — A-95 path (b): open a Journal entry via
org.laptop.Journal ShowObject(uid), then make sure the activity window is up:

  1. ShowObject may resume the activity directly -> a window matching NEEDLE
     appears on its own (poll up to 15 s).
  2. Otherwise the Journal reveals the entry's detail view with a Resume
     button -> find it (AT-SPI, real coords only) and click it (poll 45 s).

Then re-hide the Journal window if ShowObject mapped it (later steps expect
a clean frame; xshow --hide is proven on this image).

CALLER GUARANTEE: no activity window matching NEEDLE exists beforehand —
win_count > 0 afterwards means opened (steps close/verify the activity first).

Prints:  OPENED via=direct|resume <winline>   (rc 0)
         FAILED reason=...                    (rc 1)
Runs as olpc with the session bus (session.env sourced by the caller).
"""
import subprocess
import sys
import time

T = "/root/o12-tools"

if len(sys.argv) < 2:
    print("usage: journal_open.py UID [NEEDLE]")
    sys.exit(2)
UID = sys.argv[1]
NEEDLE = sys.argv[2] if len(sys.argv) > 2 else ""


def sh(cmd, timeout=60):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True,
                       timeout=timeout)
    return r.returncode, (r.stdout or "") + (r.stderr or "")


rc, out = sh("gdbus call --session --dest org.laptop.Journal "
             "--object-path /org/laptop/Journal "
             "--method org.laptop.Journal.ShowObject '%s'" % UID, 30)
print("SHOWOBJECT rc=%d %s" % (rc, out.strip()[:160]))
if rc != 0:
    print("FAILED reason=showobject-error")
    sys.exit(1)


def wins():
    _, o = sh("python3 %s/win_count.py %s" % (T, NEEDLE), 30)
    w = [l for l in o.splitlines() if l.startswith("WIN")]
    return len(w), (w[0] if w else "")


opened = ""
# 1) direct resume?
t0 = time.time()
while time.time() - t0 < 15 and not opened:
    n, w = wins()
    if n > 0:
        opened = "via=direct %s" % w
    else:
        time.sleep(1.5)

# 1b) keyboard activation — A-95 keys-over-AT-SPI: if ShowObject revealed
# the detail view, Return should trigger its default action (Resume). This
# path needs NO AT-SPI (run 11: the registry stopped reporting the Resume
# button even though the call succeeded). Untested on hardware yet — run
# 12/evidence will say which layer fires.
if not opened:
    sh("python3 %s/xo-xtest.py key Return" % T, 30)
    print("RETURN-SENT")
    t0 = time.time()
    while time.time() - t0 < 20 and not opened:
        n, w = wins()
        if n > 0:
            opened = "via=return-key %s" % w
        else:
            time.sleep(1.5)

# 2) detail view -> Resume button (last resort; AT-SPI may be blind)
if not opened:
    _, o = sh("python3 %s/find_node.py Resume --showing" % T, 120)
    hit = ""
    for l in o.splitlines():
        if l.startswith("HIT"):
            f = l.split()
            if len(f) >= 6 and int(f[1]) >= 0 and int(f[2]) >= 0:
                hit = l
                break
    print("RESUME-SEARCH %s" % (hit or "none"))
    if not hit:
        print("FAILED reason=no-window-no-resume-button")
        sys.exit(1)
    f = hit.split()
    cx = int(f[1]) + int(f[3]) // 2
    cy = int(f[2]) + int(f[4]) // 2
    rc, _ = sh("python3 %s/click_xy.py %d %d 1 120" % (T, cx, cy), 30)
    print("RESUME-CLICK %d %d rc=%d" % (cx, cy, rc))
    t0 = time.time()
    while time.time() - t0 < 45 and not opened:
        n, w = wins()
        if n > 0:
            opened = "via=resume %s" % w
        else:
            time.sleep(1.5)
    if not opened:
        print("FAILED reason=resume-clicked-no-window")
        sys.exit(1)

print("OPENED %s" % opened)

# re-hide the Journal window if ShowObject mapped it
_, o = sh("python3 %s/win_count.py JournalActivity" % T, 30)
jw = ""
for l in o.splitlines():
    if l.startswith("WIN"):
        jw = l.split()[1]
        break
if jw:
    sh("python3 %s/xshow.py 0x%s --hide" % (T, jw), 30)
    print("JOURNAL-HID 0x%s" % jw)
sys.exit(0)