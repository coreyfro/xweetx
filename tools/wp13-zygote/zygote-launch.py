#!/usr/bin/env python3
"""WP-13 zygote prototype (task D21) — launcher side.

Asks the zygote (zygote.py) to fork-launch an activity; on ANY error —
socket missing/refused, timeout, malformed reply, or a reported fork failure —
falls back to a normal launch: the desk equivalent of
activityfactory._create_activity()'s Popen (same cwd, same close_fds, same
/dev/null stdin, stdout/stderr to the launch log).

Exit codes: 0 = launched (via zygote OR fallback; the marker line says which),
2 = both paths failed to start.

The zygote request carries the activity id and the per-launch log path, so
the child's log correlates with the harness's window checks. The fallback
command arrives shell-quoted via --fallback-cmd (shlex.split; the harness
builds it with the right interpreter/wrapper for the environment — on the
desk that is qemu-i386 ... sugar-activity3; on an XO it would be
get_command()'s output).
"""

import argparse
import hashlib
import json
import os
import random
import socket
import subprocess
import sys
import time


def make_activity_id():
    data = '%s%s' % (time.time(), random.randint(10000, 100000))
    return hashlib.sha1(data.encode()).hexdigest()


def try_zygote(socket_path, req, timeout):
    """Return (ok, detail). Never raises."""
    try:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.settimeout(timeout)
        s.connect(socket_path)
        s.sendall((json.dumps(req) + "\n").encode("utf-8"))
        s.settimeout(timeout)
        buf = b""
        while b"\n" not in buf:
            chunk = s.recv(4096)
            if not chunk:
                break
            buf += chunk
        s.close()
        if not buf:
            return False, "empty reply"
        reply = json.loads(buf.decode("utf-8").split("\n", 1)[0])
        if reply.get("status") == "ok":
            return True, "pid %s" % reply.get("pid")
        return False, "zygote error: %s" % reply.get("error")
    except (OSError, ValueError) as e:
        return False, "%s: %s" % (type(e).__name__, e)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--socket", required=True)
    parser.add_argument("--bundle-dir", required=True)
    parser.add_argument("--module", required=True)
    parser.add_argument("--class", dest="cls", required=True)
    parser.add_argument("--bundle-id", default=None,
                        help="bundle id (pass -b to the child; main() needs "
                             "it with -s even when -a is given)")
    parser.add_argument("--activity-id", default=None,
                        help="generated when omitted")
    parser.add_argument("--single-process", action="store_true",
                        help="pass -s (Calculate's exec line carries it)")
    parser.add_argument("--log-path", required=True,
                        help="per-launch log (zygote child AND fallback use it)")
    parser.add_argument("--timeout", type=float, default=15.0)
    parser.add_argument("--fallback-cmd", default=None,
                        help="shell-quoted normal launch command (shlex.split;"
                             " version-stable alternative to argparse REMAINDER"
                             " + '--', whose handling changed in 3.14)")
    args = parser.parse_args()

    aid = args.activity_id or make_activity_id()
    req = {
        "bundle_dir": os.path.abspath(args.bundle_dir),
        "bundle_id": args.bundle_id,
        "module": args.module,
        "class": args.cls,
        "activity_id": aid,
        "single_process": bool(args.single_process),
        "log_path": os.path.abspath(args.log_path),
    }

    ok, detail = try_zygote(args.socket, req, args.timeout)
    if ok:
        print("ZYGOTE: launched %s.%s activity_id=%s (%s)"
              % (args.module, args.cls, aid, detail))
        return 0

    print("ZYGOTE-MISS: %s — falling back to a normal launch" % detail)
    import shlex
    fallback = shlex.split(args.fallback_cmd) if args.fallback_cmd else []
    if not fallback:
        print("FALLBACK-FAIL: no --fallback-cmd given")
        return 2
    try:
        devnull = open(os.devnull, "r")
        logf = open(args.log_path, "a")
        child = subprocess.Popen(
            [str(s) for s in fallback],
            env=os.environ.copy(),
            cwd=req["bundle_dir"],
            close_fds=True,
            stdin=devnull.fileno(),
            stdout=logf.fileno(),
            stderr=logf.fileno())
    except OSError as e:
        print("FALLBACK-FAIL: %s" % e)
        return 2
    print("FALLBACK: normal launch started pid=%d activity_id=%s log=%s"
          % (child.pid, aid, args.log_path))
    return 0


if __name__ == "__main__":
    sys.exit(main())
