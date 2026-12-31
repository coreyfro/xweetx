#!/usr/bin/env python3
# N49: analyse the timestamped dbus-monitor capture from the TurtleBlocks
# launch. Finds method calls that never got a reply (method return/error with
# matching reply_serial), plus any error replies.
# dbus-monitor line formats (after the epoch prefix added by tb-mon-pty.py):
#   method call  time=T sender=S -> destination=D serial=N path=P; interface=I; member=M
#   method return time=T sender=S -> destination=D serial=N reply_serial=R
#   method error  time=T sender=S -> destination=D serial=N reply_serial=R error-name=...
#   signal time=T sender=S -> destination=D serial=N path=P; interface=I; member=M
import re, sys

cap = sys.argv[1]
t0 = float(sys.argv[2])

call_re = re.compile(
    r"^([\d.]+) method call time=\S+ sender=(\S+) -> destination=(\S+) serial=(\d+)")
# Replies come as "method return ... reply_serial=N" OR, for D-Bus errors,
# "error time=... error_name=NAME reply_serial=N" (no "method" prefix, no serial).
ret_re = re.compile(
    r"^([\d.]+) (method return|method error|error) time=\S+ sender=(\S+) -> "
    r"destination=(\S+)(?: serial=\d+)?(?: error-name=(\S+)| error_name=(\S+))? "
    r"reply_serial=(\d+)")
member_re = re.compile(r"member=(\S+)")
iface_re = re.compile(r"interface=(\S+?);")

calls = {}          # serial -> (ts, sender, dest, member, iface)
order = []          # serials in call order
answered = {}       # reply_serial -> (ts, kind)
errors = []

with open(cap, errors="replace") as fh:
    for line in fh:
        line = line.rstrip("\n")
        m = call_re.match(line)
        if m:
            ts, sender, dest, serial = float(m.group(1)), m.group(2), m.group(3), int(m.group(4))
            mm = member_re.search(line)
            ii = iface_re.search(line)
            member = mm.group(1) if mm else "?"
            iface = ii.group(1) if ii else ""
            calls[serial] = (ts, sender, dest, member, iface)
            order.append(serial)
            continue
        m = ret_re.match(line)
        if m:
            ts = float(m.group(1))
            kind = "error" if m.group(2) in ("method error", "error") else "return"
            en = m.group(5) or m.group(6) or ""
            rs = int(m.group(7))
            answered[rs] = (ts, kind)
            if kind == "error":
                errors.append((ts, rs, en, line[:150]))
            continue

unanswered = [s for s in order if s not in answered]
print("capture: %s" % cap)
print("click t0: %.3f" % t0)
print("total method calls: %d" % len(order))
print("answered (return+error): %d" % len(answered))
print("UNANSWERED (no reply seen in capture): %d" % len(unanswered))
print("error replies: %d" % len(errors))
print()
if unanswered:
    print("=== UNANSWERED CALLS ===")
    for s in unanswered:
        ts, sender, dest, member, iface = calls[s]
        print("  serial=%-5d t=%.3f +%8.2fs  %s -> %s  %s  %s" %
              (s, ts, ts - t0, sender, dest, member, iface))
    print()
if errors:
    print("=== ERROR REPLIES ===")
    for ts, rs, en, txt in errors:
        print("  t=%.3f +%8.2fs reply_serial=%d error-name=%s" % (ts, ts - t0, rs, en))
    print()
senders = {}
for s in order:
    ts, sender, dest, member, iface = calls[s]
    senders[sender] = senders.get(sender, 0) + 1
print("=== CALL SENDERS (count) ===")
for k in sorted(senders, key=lambda x: -senders[x]):
    print("  %s: %d" % (k, senders[k]))
# Last activity timestamp in the capture
last_ts = 0.0
with open(cap, errors="replace") as fh:
    for line in fh:
        m = re.match(r"^([\d.]+) ", line)
        if m:
            last_ts = max(last_ts, float(m.group(1)))
print()
print("last capture line: t=%.3f (+%.2fs after click)" % (last_ts, last_ts - t0))