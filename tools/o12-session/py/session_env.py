#!/usr/bin/env python3
"""session_env.py — find the live Sugar session's DISPLAY + D-Bus address.

Runs as ROOT on the card. Scans /proc for the session process (sugar-session /
jarabe), reads its environment, and writes one KEY-then-VALUE pair per line
to the given env
file so every later step can run as the session user (olpc) with exactly the
session's environment. Lesson basis: AT-SPI and the datastore only work as the
SESSION USER with the session bus (chat-probe / K15 findings); as root, Atspi
sees an empty registry.

usage: session_env.py OUTFILE
exit 0 when a session env was found and written; 2 when no session is up.
"""
import os
import sys

OUT = sys.argv[1] if len(sys.argv) > 1 else "/root/o12-ev/session.env"

cands = []  # (priority, pid, environ dict)
for pid in sorted(os.listdir("/proc")):
    if not pid.isdigit():
        continue
    try:
        with open("/proc/%s/cmdline" % pid, "rb") as fh:
            cmd = fh.read().decode("utf-8", "replace")
    except OSError:
        continue
    if "sugar-session" in cmd or "jarabe" in cmd:
        try:
            with open("/proc/%s/environ" % pid, "rb") as fh:
                env = fh.read().decode("utf-8", "replace")
        except OSError:
            continue
        envd = {}
        for kv in env.split("\0"):
            if "=" in kv:
                k, v = kv.split("=", 1)
                envd[k] = v
        bus = envd.get("DBUS_SESSION_BUS_ADDRESS", "")
        disp = envd.get("DISPLAY", ":0")
        if not bus:
            continue
        # the session itself outranks activity processes; lower pid = older
        prio = 0 if "sugar-session" in cmd else 1
        cands.append((prio, int(pid), disp, bus, cmd.replace("\0", " ").strip()))

if not cands:
    print("NOSESSION no sugar-session/jarabe process with DBUS_SESSION_BUS_ADDRESS",
          file=sys.stderr)
    sys.exit(2)

cands.sort(key=lambda c: (c[0], c[1]))
prio, pid, disp, bus, cmd = cands[0]

os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, "w") as fh:
    fh.write("DISPLAY=%s\n" % disp)
    fh.write("DBUS_SESSION_BUS_ADDRESS=%s\n" % bus)
os.chmod(OUT, 0o644)
print("SESSION pid=%d prio=%d cmd=%s" % (pid, prio, cmd))
print("WROTE %s (DISPLAY=%s, bus set)" % (OUT, disp))
