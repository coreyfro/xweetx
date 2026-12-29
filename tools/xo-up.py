#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""xo-up.py [HOST] [--port /dev/ttyUSB0] [--listen 20] -- is the bench XO up? Asks the network AND the serial cable.

Run it on agent (the Pi) whenever ping or ssh fails, before calling an XO down (A-178, A-342). It only looks: it
types nothing on the cable, not even Enter, and changes nothing.

  UP            the network answers (exit 0); the SSH greeting says whose system: dropbear = ours, OpenSSH = the original
  NETWORK LOST  no network, but the cable shows life (exit 3): the XO is on, look at it over the cable
  NO NETWORK    no network, and the cable is on another XO (exit 4): look at the camera
  NO SIGN       nothing on either (exit 4): off, hanging, quiet, or the cable is out. Say it like that, not "down"

If the serial broker runs, it owns the port: then this reads the broker's newest log instead.
What it prints from the cable stays on the Pi (quote single lines; never serial numbers, keys or Wi-Fi lines).
"""
# Which XO the owner's null-modem cable is on. Moved on 2026-12-29 from .152 to the XO-4 (A-362). Change it here when it moves.
CABLE_ON = "the XO-4"
CABLE_HOST = "192.168.3.53"  # network address of that XO; None = do not listen at all (A-379: the owner's XO-4, resolved from the newest known_hosts line)

import argparse, calendar, glob, os, re, socket, subprocess, sys, time

ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
ap.add_argument("host", nargs="?", default="192.168.3.152")
ap.add_argument("--port", default="/dev/ttyUSB0")
ap.add_argument("--listen", type=float, default=20)
ap.add_argument("--logs", default="serial-logs", help="the broker's log folder")
ap.add_argument("--fresh", type=float, default=15, help="a broker log line newer than this many minutes counts as life")
a = ap.parse_args()
print(time.strftime("%Y-%m-%d %H:%M:%S %Z"), a.host)

net = subprocess.run(["ping", "-c", "3", "-W", "2", a.host], stdout=subprocess.DEVNULL,
                     stderr=subprocess.DEVNULL).returncode == 0
greeting = ""
try:
    with socket.create_connection((a.host, 22), timeout=6) as s:
        s.settimeout(6)
        greeting = s.recv(120).decode("ascii", "replace").strip()
except OSError as e:
    greeting = ""
    print("ssh port:", e)
whose = "ours" if "dropbear" in greeting else "the original, or not ours" if greeting else "unknown"
print("network: ping", "yes" if net else "no", "| ssh greeting:", greeting or "none", "| system:", whose)
if net or greeting:
    print("UP")
    sys.exit(0)

life = False


def show(lines):
    for ln in lines[-3:]:
        print("  |", ln[:110])


def holder(port):
    """pid and name of a process that has the port open (only our own user's processes can be seen)."""
    for fd in glob.glob("/proc/[0-9]*/fd/*"):
        try:
            if os.path.realpath(fd) == os.path.realpath(port):
                pid = fd.split("/")[2]
                return pid, open(f"/proc/{pid}/cmdline").read().replace("\0", " ").strip()
        except OSError:
            pass
    return None


if a.host != CABLE_HOST:
    print("cable: not on this XO; it is on", CABLE_ON + ". Not listening, and nothing seen there says anything about this XO.")
    print("NO NETWORK: look at the camera (not proven down)")
    sys.exit(4)
if not os.path.exists(a.port):
    print("cable:", a.port, "is not there: the Pi's end is unplugged")
else:
    h = holder(a.port)
    if h:
        print("cable: in use by pid", h[0], h[1][:80])
        logs = sorted(glob.glob(os.path.join(a.logs, "serial-*.log")), key=os.path.getmtime)
        if logs:
            rx = [ln.rstrip("\n") for ln in open(logs[-1], errors="replace") if re.match(r"\S+ <", ln)]
            if rx:
                t = calendar.timegm(time.strptime(rx[-1][:19], "%Y-%m-%dT%H:%M:%S"))
                age = (time.time() - t) / 60
                print(f"cable: newest line from the XO is {age:.0f} minutes old ({logs[-1]})")
                show(rx)
                life = age <= a.fresh
            else:
                print("cable: the broker's log has nothing from the XO:", logs[-1])
        else:
            print("cable: no log in", a.logs, "(give --logs)")
    else:
        import serial
        s = serial.Serial()
        s.port, s.baudrate, s.timeout = a.port, 115200, 0.5
        s.open()
        try:
            wires = {n: getattr(s, n) for n in ("cts", "dsr", "cd")}
        except OSError:
            wires = {}
        buf, end = b"", time.time() + a.listen
        while time.time() < end:
            buf += s.read(4096)
        s.close()
        text = [re.sub(r"[^\x20-\x7e]", "", x).strip() for x in buf.decode("ascii", "replace").splitlines()]
        text = [x for x in text if len(x) > 2]
        print(f"cable: {len(buf)} bytes in {a.listen:.0f} s; control wires",
              " ".join(f"{k}={'on' if v else 'off'}" for k, v in wires.items()) or "not readable")
        show(text)
        life = bool(text) or any(wires.values())
if life:
    print("(our image has a root shell on this cable, silent until Enter; only if it is surely our system: HERMES-START.md)")
print("NETWORK LOST: the XO is on, use the cable" if life else
      "NO SIGN: off, hanging, quiet, or the cable is out (not proven down)")
sys.exit(3 if life else 4)
