#!/usr/bin/env python3
"""sugar-activity3 — zygote client (task D26, A-98).

Drop-in replacement for sugar-toolkit-gtk3's two-line sugar-activity3
wrapper::

    from sugar3.activity import activityinstance
    activityinstance.main()

CONTRACT (what the shell expects — sugar-toolkit-gtk3 activityfactory.py)
=========================================================================
activityfactory._create_activity() spawns this program with::

    Popen(command,                # exec line from activity/info + -b <id> -a <aid>
          env=get_environment(),  # session env + SUGAR_BUNDLE_PATH/ID +
                                  # SUGAR_ACTIVITY_ROOT + bundle/bin on PATH
          cwd=<bundle dir>,       # main() resolves the bundle from os.curdir
          close_fds=True,
          stdin=/dev/null, stdout=stderr=<per-launch log file>)

and watches the spawned PID with GLib.child_watch_add: a NON-ZERO exit (or a
signal death) is reported to the shell as NotifyLaunchFailure. So this client
must live exactly as long as the activity process and terminate with exactly
its exit status / terminating signal.

WHAT THIS DOES
==============
1. Tries the WP-13 zygote (tools/wp13-zygote/zygote.py, v0.2 protocol):
   connects to a unix socket ($SUGAR_ZYGOTE_SOCKET, default
   /tmp/sugar-zygote-<euid>.sock), hands it argv/env/cwd plus the target of
   fd 1 (the per-launch log), and BLOCKS until the zygote relays the forked
   child's exit — then terminates faithfully:
     * child exited N      -> sys.exit(N)
     * child killed by S   -> client re-raises S on itself (the shell's
                              child_watch then sees WIFSIGNALED(S), exactly
                              as it would for a normally-launched activity)
   SIGTERM/SIGINT/SIGHUP arriving at the CLIENT (the shell stops activities
   with os.kill(pid, SIGTERM) — jarabe/view/palettes.py) are FORWARDED to the
   child; the client then waits for the relayed exit like above.
2. On ANY miss — socket missing/refused, timeout, malformed or error reply —
   falls back to the original two-line behaviour IN-PROCESS: imports
   sugar3.activity.activityinstance and calls main() with argv/cwd/env/stdio
   untouched (bit-identical semantics to the stock wrapper). The heavy sugar3
   import is paid ONLY on a miss; a zygote hit costs a few ms of stdlib.

The client itself is deliberately stdlib-only (json/os/signal/socket/sys/time):
no sugar3 import on the hit path — that is where the launch-time saving comes
from (D1: the GI+sugar3 preload is ~85% of an activity's import cost).

KNOWN EDGE (documented, not covered by the fallback contract)
=============================================================
If the zygote dies AFTER the fork succeeded but BEFORE the exit relay, the
child is already running and is no longer observable through the zygote. The
client then polls /proc/<pid> and stays alive as long as the child lives,
exiting 0 when the child disappears (the exit STATUS is lost; a child that
survived its zygote's death is treated as a successful launch rather than a
spurious NotifyLaunchFailure). Errors inside a forked child are ordinary
activity launch failures (visible in the per-launch log) — falling back there
would double-launch, so it never happens (D21 report §4.6).

Knobs (environment):
  SUGAR_ZYGOTE_SOCKET   socket path (default /tmp/sugar-zygote-<euid>.sock)
  SUGAR_ZYGOTE_TIMEOUT  connect+reply timeout seconds (default 10)
  SUGAR_ZYGOTE_DISABLE  "1" -> skip the zygote, straight to the normal launch
                        (debugging/rollback knob for N25 image integration)
"""

import json
import os
import signal
import socket
import sys
import time

VERSION = "0.2-d26"

# Signals the client forwards to the child (the shell's stop vocabulary).
FORWARD_SIGNALS = (signal.SIGTERM, signal.SIGINT, signal.SIGHUP)


def _log_line(msg):
    """One diagnostics line into the per-launch log (fd 1), unbuffered.

    The shell points fd 1 at the launch log; a marked line there correlates
    the zygote path with the window checks and helps field debugging. Falls
    back to stderr; never raises.
    """
    data = ("sugar-activity3: " + msg + "\n").encode("utf-8", "replace")
    for fd in (1, 2):
        try:
            os.write(fd, data)
            return
        except OSError:
            continue


def _default_socket():
    env = os.environ.get("SUGAR_ZYGOTE_SOCKET")
    if env:
        return env
    try:
        uid = os.geteuid()
    except AttributeError:
        uid = 0
    return "/tmp/sugar-zygote-%d.sock" % uid


def _fd_target(fd):
    """Path behind an fd, or None when it is not a plain file path.

    fd 1 is the per-launch log the shell opened (activityfactory's
    open_log_file). The zygote's child is NOT our child, so it cannot inherit
    the fd — it re-opens the path instead. Pipes/sockets/devices give None
    (the child then keeps the zygote's stdio; the miss path is unaffected).
    """
    try:
        p = os.readlink("/proc/self/fd/%d" % fd)
    except OSError:
        return None
    if not p.startswith("/") or p == "/dev/null":
        return None
    return p


def _read_json_line(sock, deadline):
    """Read one newline-terminated JSON message; None on EOF/timeout/garbage."""
    buf = b""
    while b"\n" not in buf:
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            return None
        sock.settimeout(remaining)
        try:
            chunk = sock.recv(65536)
        except OSError:
            return None
        if not chunk:
            return None
        buf += chunk
    line = buf.split(b"\n", 1)[0]
    try:
        return json.loads(line.decode("utf-8"))
    except (ValueError, UnicodeDecodeError):
        return None


def try_zygote():
    """Hand the launch to the zygote.

    Returns (child_pid, conn) on a hit — conn STAYS OPEN and carries the exit
    relay — or (None, reason) on any miss. Never raises.
    """
    sock_path = _default_socket()
    try:
        timeout = float(os.environ.get("SUGAR_ZYGOTE_TIMEOUT", "10"))
    except ValueError:
        timeout = 10.0
    req = {
        "v": 2,
        "argv": sys.argv[1:],
        "cwd": os.getcwd(),
        "env": dict(os.environ),
        "log_path": _fd_target(1),
    }
    try:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.settimeout(timeout)
        s.connect(sock_path)
        s.sendall((json.dumps(req) + "\n").encode("utf-8"))
        deadline = time.monotonic() + timeout
        reply = _read_json_line(s, deadline)
        if reply is None:
            s.close()
            return None, "no reply from zygote (timeout/EOF)"
        if reply.get("status") != "ok":
            s.close()
            return None, "zygote error: %s" % reply.get("error")
        pid = reply.get("pid")
        if not isinstance(pid, int):
            s.close()
            return None, "malformed reply (no pid)"
        return pid, s
    except (OSError, ValueError) as e:
        return None, "%s: %s" % (type(e).__name__, e)


def _forwarder(pid):
    def handler(signum, _frame):
        try:
            os.kill(pid, signum)
        except OSError:
            pass  # child already gone; the relay (or its absence) ends us
    return handler


def _wait_proc_gone(pid):
    """Poll /proc until the child disappears (contact-loss degraded path)."""
    while True:
        try:
            os.kill(pid, 0)
        except OSError:
            return
        time.sleep(1)


def wait_for_exit(conn, pid):
    """Block until the zygote relays the child's exit; return the message.

    Forwards stop signals to the child meanwhile. Returns None when the
    connection dies without a relay (zygote lost).
    """
    for sig in FORWARD_SIGNALS:
        try:
            signal.signal(sig, _forwarder(pid))
        except (ValueError, OSError, RuntimeError):
            pass
    msg = _read_json_line_forever(conn)
    return msg


def _read_json_line_forever(conn):
    buf = b""
    while True:
        try:
            chunk = conn.recv(4096)
        except OSError:
            return None
        if not chunk:
            return None
        buf += chunk
        while b"\n" in buf:
            line, buf = buf.split(b"\n", 1)
            try:
                msg = json.loads(line.decode("utf-8"))
            except (ValueError, UnicodeDecodeError):
                continue
            if msg.get("status") == "exited":
                return msg


def _fallback(reason):
    """The stock wrapper, verbatim: argv/cwd/env/stdio untouched."""
    _log_line("zygote miss (%s) — normal launch" % reason)
    from sugar3.activity import activityinstance
    activityinstance.main()
    # main() either raises SystemExit or returns; returning = exit 0, exactly
    # like the original two-line script.


def main():
    if os.environ.get("SUGAR_ZYGOTE_DISABLE") == "1":
        _fallback("disabled by SUGAR_ZYGOTE_DISABLE")
        return 0
    pid, conn_or_detail = try_zygote()
    if pid is None:
        _fallback(conn_or_detail)
        return 0
    _log_line("zygote hit, child pid %d (client %s)" % (pid, VERSION))
    msg = wait_for_exit(conn_or_detail, pid)
    if msg is None:
        # Contact lost (zygote died mid-flight). The child is already forked
        # and may be running fine: keep the client alive exactly as long as
        # the child lives, then exit 0 — the exit STATUS is lost, and a child
        # that outlived its zygote's death is treated as a successful launch
        # rather than a spurious NotifyLaunchFailure.
        _wait_proc_gone(pid)
        return 0
    sig = msg.get("exit_signal")
    if isinstance(sig, int):
        # Faithful signal relay: die of the SAME signal the child died of, so
        # the shell's child_watch sees WIFSIGNALED(sig) exactly as it would
        # for a normally-launched activity (activityfactory._child_watch_cb).
        try:
            signal.signal(sig, signal.SIG_DFL)
        except (ValueError, OSError, RuntimeError):
            pass
        try:
            os.kill(os.getpid(), sig)
        except OSError:
            pass
        return 128 + sig  # reached only if the signal failed to deliver
    code = msg.get("exit_code")
    if isinstance(code, int):
        return code
    return 0


if __name__ == "__main__":
    sys.exit(main())