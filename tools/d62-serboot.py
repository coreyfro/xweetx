#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
# d62-serboot.py SOCK OUTPREFIX T0_EPOCH [BOOT_TIMEOUT]
#
# D62 Part B (A-133): drive a guest's serial console over a QEMU served chardev
# socket (vxo.sh VXO_SER_SOCK) and record EVERY byte with a host epoch timestamp,
# so boot phases can be read off the serial timeline:
#   kernel start -> init -> end of rcS (login prompt), plus `free`/MemAvailable
#   taken at the login prompt.
#
# Flow: connect (retry 60 s) -> capture until "login:" appears (default 420 s)
#       -> log in as root with the documented bench password (the image's public
#       root password; RULES THAT BITE exception) -> run the measurement commands
#       with echo markers (ser.py pattern) -> exit. The guest is NEVER modified
#       by this tool; the caller owns any rootfs-copy preparation.
#
# Outputs: OUTPREFIX.cap   one line per received serial line: "<epoch> <text>"
#          OUTPREFIX.cmds  command transcript (markers included), same timestamps
# Exit: 0 all commands answered, 2 login prompt never appeared, 3 a command timed out.
import socket
import sys
import time

CMDS = [
    "uname -r",
    "cat /proc/uptime",
    "free",
    "grep -E '^(MemTotal|MemFree|MemAvailable|SwapTotal|SwapFree):' /proc/meminfo",
    "dmesg | grep -E 'Run /sbin/init|Kernel command line'",
]


def main():
    if len(sys.argv) < 4:
        sys.exit("usage: d62-serboot.py SOCK OUTPREFIX T0_EPOCH [BOOT_TIMEOUT]")
    sock_path, outprefix = sys.argv[1], sys.argv[2]
    t0 = float(sys.argv[3])
    boot_timeout = float(sys.argv[4]) if len(sys.argv) > 4 else 420.0

    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    for _ in range(60):
        try:
            s.connect(sock_path)
            break
        except OSError:
            time.sleep(1)
    else:
        sys.exit("serboot: cannot connect to %s" % sock_path)
    s.settimeout(0.2)

    cap = open(outprefix + ".cap", "w")
    cmds_out = open(outprefix + ".cmds", "w")
    t_conn = time.time()

    def stamp(now):
        return "%.6f (+%.3f)" % (now, now - t0)

    def recv_into(f, deadline, until=None):
        """Read until `until` seen in the stream or deadline; timestamp every line."""
        buf = ""
        while time.time() < deadline:
            try:
                d = s.recv(65536)
            except socket.timeout:
                continue
            except OSError:
                break
            if not d:
                break
            now = time.time()
            txt = d.decode(errors="replace")
            for line in txt.splitlines():
                f.write("%s %s\n" % (stamp(now), line))
            f.flush()
            buf += txt
            if until is not None and until in buf:
                return True
        return until is not None and until in buf

    # --- boot phase: wait for the login prompt -----------------------------
    got_prompt = recv_into(cap, time.time() + boot_timeout, until="login:")
    if not got_prompt:
        cap.write("%s [serboot] BOOT TIMEOUT: no login prompt within %.0f s\n"
                  % (stamp(time.time()), boot_timeout))
        cap.close()
        cmds_out.close()
        sys.exit(2)

    # --- login: root + the image's documented public password ---------------
    s.sendall(b"root\n")
    if not recv_into(cap, time.time() + 20, until="Password:"):
        # root may have no password set on this build: send a blank line once.
        s.sendall(b"\n")
        recv_into(cap, time.time() + 10)
        s.sendall(b"olpc\n")
    else:
        s.sendall(b"olpc\n")
    # wait for a shell: prove it with the first command's marker
    n = 1
    marker = "__D62MK%d__" % n
    s.sendall((CMDS[0] + "; echo __D62MK\"\"" + str(n) + "__\n").encode())
    got_shell = recv_into(cmds_out, time.time() + 60, until=marker)
    if not got_shell:
        cap.write("%s [serboot] LOGIN FAILED: no shell within 60 s\n" % stamp(time.time()))
        cap.close()
        cmds_out.close()
        sys.exit(2)

    # --- remaining commands, ser.py marker pattern --------------------------
    rc = 0
    for i, cmd in enumerate(CMDS[1:], start=2):
        marker = "__D62MK%d__" % i
        s.sendall((cmd + "; echo __D62MK\"\"" + str(i) + "__\n").encode())
        if not recv_into(cmds_out, time.time() + 90, until=marker):
            cmds_out.write("[serboot] MARKER TIMEOUT for: %s\n" % cmd)
            rc = 3
            break
    cap.close()
    cmds_out.close()
    sys.exit(rc)


if __name__ == "__main__":
    main()