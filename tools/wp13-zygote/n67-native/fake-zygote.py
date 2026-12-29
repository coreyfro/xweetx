#!/usr/bin/env python3
"""fake-zygote.py — the N67 native tests' zygote stand-in.

Models zygote.py's v2 server side exactly where the CLIENT can observe it
(N67 tests the client; the zygote's own behaviour is proven by D21/D26):

  * listener on a unix socket, sequential accept loop;
  * ONE recv(65536) per request, then json.loads(line.split("\\n", 1)[0])
    — the real zygote's single-read window: a request over 64 KB is
    truncated and fails to parse, exactly as it would against the real
    zygote (test case 16 relies on this);
  * fork per request; the child gets its own session (setsid), closes the
    listener AND the connection (so a dead zygote really yields EOF to the
    client), replaces its environment (os.environ.clear/update — the same
    surrogateescape round-trip the real child does), redirects stdio to
    log_path (stdin /dev/null), chdir's to cwd (exit 1 on failure, like
    _child), and execs fake-child.py with the request's argv verbatim —
    the real child would call sugar3's activityinstance.main() in-process,
    which is not installed on the test host;
  * reply {"status": "ok", "pid": N} on the SAME connection, which stays
    open and carries the relay {"status": "exited", "pid": N,
    "exit_code": N} / {"exit_signal": S} after waitpid;
  * parse failures and unknown requests answer
    {"status": "error", "error": str(e)} like serve()'s except clause.

What it deliberately does NOT model (zygote-side, proven elsewhere):
  _env_matches/_restart (the fake accepts whatever env it is given — the
  steady state after a restart), the SIGCHLD/WNOHANG concurrency (the fake
  waitpid's blocking; the tests drive one client at a time per fake),
  the GTK preload, and the fd audit.

Modes (via --mode):
  normal       fork the child, relay its real exit status
  error        answer {"status": "error", ...} and close (client must miss)
  silent       accept and read, never answer (client must time out)
  die          reply ok+pid (child = the request's payload), then exit 0
               without relaying — contact loss after a successful fork
  slow-relay   reply ok+pid, sleep --relay-delay SECONDS, then relay
               (the differential test: the Python client's 10 s reply
               timeout leaks into its relay wait; the C client's does not)

Every request is appended to --record as one JSON line (raw byte count,
parse outcome, and — when it parsed — argv/cwd/log_path/env) so the tests
can assert what the zygote saw.
"""

import argparse
import json
import os
import signal
import socket
import sys
import time


def make_logger(logfile):
    def log(msg):
        line = "[fake-zygote %d] %s\n" % (os.getpid(), msg)
        try:
            sys.stderr.write(line)
            sys.stderr.flush()
        except Exception:
            pass
        if logfile:
            try:
                with open(logfile, "a") as f:
                    f.write(line)
            except OSError:
                pass
    return log


def record_line(record, doc):
    if not record:
        return
    try:
        with open(record, "a") as f:
            f.write(json.dumps(doc) + "\n")
    except OSError:
        pass


def child_setup(req, child_path, log, conn, listen_fd):
    """The forked child: same process state the real _child produces.
    Never returns (execs fake-child.py)."""
    # The real _child closes the listener AND the connection first: a child
    # holding conn open would keep the client's relay read from ever seeing
    # EOF when the zygote dies (contact loss would go unnoticed).
    try:
        os.close(listen_fd)
    except OSError:
        pass
    try:
        conn.close()
    except OSError:
        pass

    try:
        os.setsid()
    except OSError:
        pass

    env = req.get("env")
    if env is not None:
        # The real child does exactly this; os.environ encodes with
        # surrogateescape, so \udcXX from the client becomes byte XX.
        os.environ.clear()
        os.environ.update(env)

    log_path = req.get("log_path")
    if log_path:
        try:
            fd = os.open(log_path, os.O_WRONLY | os.O_CREAT | os.O_APPEND,
                         0o644)
            os.dup2(fd, 1)
            os.dup2(fd, 2)
            devnull = os.open(os.devnull, os.O_RDONLY)
            os.dup2(devnull, 0)
            if fd > 2:
                os.close(fd)
        except OSError as e:
            sys.stderr.write("[fake-child] cannot open log %s: %s\n"
                             % (log_path, e))

    cwd = req.get("cwd")
    if cwd:
        try:
            os.chdir(cwd)
        except OSError as e:
            sys.stderr.write("[fake-child] chdir %s failed: %s\n"
                             % (cwd, e))
            os._exit(1)

    argv = ["sugar-activity3"] + list(req.get("argv", []))
    # The real child sets sys.argv to exactly this and calls
    # activityinstance.main() in-process. Here: exec the payload runner
    # with the identical process state — envp is the exact byte sequence
    # os.environ now holds (os.environb: surrogateescape already applied,
    # so \udcXX from the client is byte XX in the child's environment).
    # os.execve wants a MAPPING; bytes keys/values pass through fsencode
    # unchanged, so the byte sequence is exact.
    envp = {k: v for k, v in os.environb.items()}
    try:
        os.execve(sys.executable,
                  [sys.executable, child_path] + argv[1:],
                  envp)
    except OSError as e:
        sys.stderr.write("[fake-child] execve failed: %s\n" % e)
    os._exit(127)


def fork_child(req, child_path, log, conn, listen_fd):
    """Fork one child; returns its pid. The child never returns."""
    pid = os.fork()
    if pid == 0:
        try:
            child_setup(req, child_path, log, conn, listen_fd)
        except BaseException:
            import traceback
            traceback.print_exc()
            os._exit(127)
        os._exit(127)
    return pid


def send_relay(conn, pid, status):
    if os.WIFEXITED(status):
        msg = {"status": "exited", "pid": pid,
               "exit_code": os.WEXITSTATUS(status)}
    elif os.WIFSIGNALED(status):
        msg = {"status": "exited", "pid": pid,
               "exit_signal": os.WTERMSIG(status)}
    else:
        msg = {"status": "exited", "pid": pid, "exit_code": 1}
    try:
        conn.sendall((json.dumps(msg) + "\n").encode("utf-8"))
    except OSError:
        pass    # client gone before the relay — nothing left to do
    finally:
        try:
            conn.close()
        except OSError:
            pass


def serve(sock_path, mode, child_path, record, logfile, relay_delay):
    log = make_logger(logfile)
    signal.signal(signal.SIGPIPE, signal.SIG_IGN)

    try:
        os.unlink(sock_path)
    except OSError:
        pass
    listener = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    listener.bind(sock_path)
    listener.listen(8)
    log("LISTENING socket=%s mode=%s" % (sock_path, mode))

    def _stop(signum, frame):
        try:
            os.unlink(sock_path)
        except OSError:
            pass
        os._exit(0)

    signal.signal(signal.SIGTERM, _stop)
    signal.signal(signal.SIGINT, _stop)

    while True:
        try:
            conn, _ = listener.accept()
        except InterruptedError:
            continue
        except OSError as e:
            log("accept failed: %s" % e)
            break

        try:
            conn.settimeout(30)
            data = conn.recv(65536)      # the real zygote's single read
            if not data:
                conn.close()
                continue
            rec = {"t": time.time(), "mode": mode, "recv_bytes": len(data)}
            try:
                req = json.loads(data.decode("utf-8").split("\n", 1)[0])
            except (ValueError, UnicodeDecodeError) as e:
                rec["parse_ok"] = False
                rec["parse_error"] = str(e)
                record_line(record, rec)
                log("request did not parse (%s) — answering error" % e)
                try:
                    conn.sendall((json.dumps(
                        {"status": "error", "error": str(e)}) + "\n"
                    ).encode("utf-8"))
                except OSError:
                    pass
                conn.close()
                continue
            rec["parse_ok"] = True
            if len(data) <= 70000:
                rec["argv"] = req.get("argv")
                rec["cwd"] = req.get("cwd")
                rec["log_path"] = req.get("log_path")
                rec["env"] = req.get("env")
            record_line(record, rec)

            if mode == "silent":
                log("silent mode: not answering (client must time out)")
                continue    # leave the connection open; the client times out

            if mode == "error":
                conn.sendall((json.dumps(
                    {"status": "error",
                     "error": "fake zygote error (mode=error)"}
                ) + "\n").encode("utf-8"))
                conn.close()
                continue

            pid = fork_child(req, child_path, log, conn,
                             listener.fileno())
            record_line(record, {"t": time.time(), "mode": mode,
                                 "child_pid": pid})
            try:
                conn.sendall((json.dumps({"status": "ok", "pid": pid})
                              + "\n").encode("utf-8"))
            except OSError:
                pass

            if mode == "die":
                log("die mode: replying ok+pid=%d then exiting without "
                    "relaying" % pid)
                os._exit(0)    # contact loss; the child lives on

            if mode == "slow-relay":
                time.sleep(relay_delay)

            wpid, status = os.waitpid(pid, 0)
            send_relay(conn, wpid, status)
        except (ValueError, KeyError, OSError) as e:
            log("serve error: %s" % e)
            try:
                conn.sendall((json.dumps(
                    {"status": "error", "error": str(e)}) + "\n"
                ).encode("utf-8"))
                conn.close()
            except OSError:
                pass


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--socket", required=True)
    ap.add_argument("--mode", default="normal",
                    choices=["normal", "error", "silent", "die",
                             "slow-relay"])
    ap.add_argument("--child", required=True,
                    help="path to fake-child.py")
    ap.add_argument("--record", default=None, help="request log (JSON lines)")
    ap.add_argument("--log", default=None, help="fake's own log file")
    ap.add_argument("--relay-delay", type=float, default=0.0)
    args = ap.parse_args()
    serve(args.socket, args.mode, args.child, args.record, args.log,
          args.relay_delay)


if __name__ == "__main__":
    main()