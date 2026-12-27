#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""owner-check.py [--tell TEXT] -- is a person using this machine over SSH right now?

Runs ON the machine that is about to be restarted or changed, so it sees every login, wherever it comes from:
    ssh root@192.168.3.152 python3 - < tools/owner-check.py
A person's session has a terminal; the agent's own `ssh host command` has none and is not counted. A session is
  in use   if something was typed or shown in it in the last 15 minutes, or a program is running in it
  idle     otherwise: an open window nobody uses. It must not hold up the work.
Prints one line per session. Exit 0: go ahead (none, or only idle ones). 1: in use, leave the machine alone.
--tell TEXT writes TEXT into the idle sessions, so the person who left one open knows what happened. Stdlib only.
"""
import os
import sys
import time

IDLE = int(os.environ.get("OWNER_IDLE_S", 15 * 60))
SHELLS = {"sh", "ash", "bash", "dash", "zsh", "login"}
SERVERS = {"dropbear", "sshd", "sshd-session"}
PROC, PTS = "/proc", "/dev/pts"


def processes():
    out = {}
    for pid in filter(str.isdigit, os.listdir(PROC)):
        try:
            with open(f"{PROC}/{pid}/stat") as f:
                s = f.read()
        except OSError:
            continue  # it ended while we looked
        name = s[s.index("(") + 1:s.rindex(")")]
        f = s[s.rindex(")") + 2:].split()
        out[int(pid)] = (name, int(f[1]), int(f[4]))  # name, parent, terminal
    return out


def main(argv):
    procs = processes()

    def from_ssh(pid):
        while pid in procs:
            if procs[pid][0] in SERVERS:
                return True
            pid = procs[pid][1]
        return False

    sessions = {}
    for pid, (name, _, tty) in procs.items():
        major, minor = (tty >> 8) & 0xfff, (tty & 0xff) | ((tty >> 12) & 0xfff00)
        if 136 <= major <= 143 and from_ssh(pid):
            sessions.setdefault((major - 136) * 256 + minor, set()).add(name.lstrip("-"))
    busy = False
    for n, names in sorted(sessions.items()):
        try:
            st = os.stat(f"{PTS}/{n}")
        except OSError:
            continue
        idle = max(0, time.time() - max(st.st_atime, st.st_mtime))
        programs = sorted(names - SHELLS - SERVERS)
        used = idle < IDLE or bool(programs)
        busy |= used
        print(f"owner-check: session pts/{n} {'IN USE' if used else 'idle'}: last activity {idle / 60:.0f} min ago"
              + (f", running {', '.join(programs)}" if programs else ""))
        if not used and len(argv) == 2 and argv[0] == "--tell":
            try:
                with open(f"{PTS}/{n}", "w") as f:
                    f.write(f"\r\n*** {argv[1]} ***\r\n")
            except OSError:
                pass
    if not sessions:
        print("owner-check: nobody is logged in over SSH")
    return 1 if busy else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
