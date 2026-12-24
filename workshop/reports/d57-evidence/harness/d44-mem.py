#!/usr/bin/env python3
"""D44/D57 idle-memory measurement: per-process PSS table from smaps_rollup.

Walks /proc/<pid>/smaps_rollup (Pss, Rss, Private_Dirty) + VmSwap from
/proc/<pid>/status; prints a TSV sorted by PSS descending with a #TOTALS
footer. Run as root in-guest (localhost-only SSH forward).

Usage: python3 /tmp/d44-mem.py

RECONSTRUCTION NOTE (2026-12-19, D57): the original d44-mem.py (sha256
a8b0b390...) was never committed with the D44 report -- only its outputs
were (workshop/reports/d44-evidence/idle-memory-vm-2026-12-18/pss-table.txt).
This rebuild matches that table's column order, sorting and #TOTALS footer
format exactly; the method description in the D44 report section 6 is the
spec. If a future re-run needs bit-identical provenance, re-derive from the
report rather than trusting this file's sha.
"""
import os


def read_rollup(pid):
    pss = rss = pd = 0
    try:
        with open("/proc/%d/smaps_rollup" % pid) as f:
            for line in f:
                if line.startswith("Pss:"):
                    pss = int(line.split()[1])
                elif line.startswith("Rss:"):
                    rss = int(line.split()[1])
                elif line.startswith("Private_Dirty:"):
                    pd = int(line.split()[1])
    except (OSError, ValueError, IndexError):
        pass
    return pss, rss, pd


def read_vmswap(pid):
    try:
        with open("/proc/%d/status" % pid) as f:
            for line in f:
                if line.startswith("VmSwap:"):
                    return int(line.split()[1])
    except (OSError, ValueError, IndexError):
        pass
    return 0


rows = []
for entry in os.listdir("/proc"):
    if not entry.isdigit():
        continue
    pid = int(entry)
    try:
        comm = open("/proc/%d/comm" % pid).read().strip()[:15]
        try:
            cmd = (open("/proc/%d/cmdline" % pid, "rb").read()
                   .replace(b"\0", b" ").decode(errors="replace").strip())
        except OSError:
            cmd = ""
        if not cmd:
            cmd = "[%s]" % comm
    except OSError:
        continue
    pss, rss, pd = read_rollup(pid)
    rows.append((pss, rss, pd, read_vmswap(pid), pid, comm, cmd))

rows.sort(key=lambda r: (-r[0], r[4]))
print("PSS_kB\tRSS_kB\tPrivDirty_kB\tVmSwap_kB\tPID\tCOMM\tCMDLINE")
tp = tr = tpd = tv = 0
for r in rows:
    print("%d\t%d\t%d\t%d\t%d\t%s\t%s" % r)
    tp += r[0]; tr += r[1]; tpd += r[2]; tv += r[3]
print("#TOTALS\tPSS=%dkB\tRSS=%dkB\tPrivDirty=%dkB\tVmSwap=%dkB\t(n=%d procs)"
      % (tp, tr, tpd, tv, len(rows)))