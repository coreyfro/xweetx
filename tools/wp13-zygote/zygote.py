#!/usr/bin/env python3
"""WP-13 zygote prototype (task D21) — resident preloaded interpreter for
Sugar activity launches.

WHY
===
D1 measured where activity-startup import time goes on the card:
GI registration (typelib parsing) ~51%, stdlib ~32-34%, sugar3 BODY ~15%,
pure bytecode ~6%. A zygote pays the first three ONCE and forks per launch,
so each activity only pays its own module import + GTK init + window setup.

THE A-49 X-SOCKET HAZARD RULE
=============================
Forking AFTER an X connection (or a D-Bus session connection) is established
shares that socket between parent and child — two writers on one X connection
corrupt the protocol. The rule from A-49: fork BEFORE `Gtk.init_check()`, or
preload up to it and no further.

This zygote obeys it strictly:
  * the preload imports the GI/GTK + sugar3 stack (which does NOT connect to
    anything: typelib parsing and module import open no display, and
    `DBusGMainLoop(set_as_default=True)` only registers main-loop integration),
  * it never calls Gtk.init/init_check, never creates a widget, never calls
    dbus.SessionBus(),
  * after preloading it AUDITS its own fds against /proc/net/unix: any
    connection to *X11-unix* is a hard failure (exit 2); any connection to a
    dbus socket is a loud warning (a held bus connection would be inherited
    by every child — same hazard class as the X socket).
All display/bus connections therefore happen fresh inside each forked child
(Gtk's init happens at the first widget — `Window.__init__` in
`Activity.__init__` — and SessionBus() is lazy per process).

THE CHILD
=========
Each request forks a child that:
  1. closes the listener, resets signal handlers,
  2. redirects stdin/stdout/stderr to the per-launch log,
  3. chdirs to the bundle directory (what the shell's Popen cwd= does),
  4. repoints sys.argv and calls sugar3.activity.activityinstance.main() —
     the EXACT entry point a normal launch execs (`sugar-activity3` is a
     two-line wrapper around it). Every heavy import is already in
     sys.modules, so main() runs the same code path a normal launch does,
     minus the imports. Per-launch state (the activity's own module, the
     X connection, the bus connection) is created fresh in the child; the
     zygote's sys.modules is untouched by child imports, so every fork is
     as clean as the last.

FALLBACK CONTRACT
=================
The zygote never falls back itself. The launcher (zygote-launch.py) falls
back to a normal launch when the zygote is unreachable, times out, or
reports a fork failure. Errors INSIDE a forked child are ordinary activity
launch failures (visible in the child log, exactly like a normal launch's
log) — falling back there would double-launch, so it does not happen.

PROTOCOL
========
Unix socket (path via --socket). JSON lines; two request dialects:

v2 (D26 — the sugar-activity3 client's dialect):
  request : {"v": 2, "argv": [str], "cwd": str, "env": {str: str},
             "log_path": str|null}
            argv is the activity's command line AFTER the program name
            (exactly what activityfactory.get_command() produced); the child
            runs main() on it verbatim. log_path is the target of the
            client's fd 1 (the shell's per-launch log) or null.
  reply   : {"status": "ok", "pid": int} on the SAME connection, which then
            STAYS OPEN and carries the exit relay; when the child terminates:
            {"status": "exited", "pid": int, "exit_code": int}
              or {"status": "exited", "pid": int, "exit_signal": int}
          | {"status": "error", "error": str} (connection closed; the client
                                              falls back to a normal launch)

v1 (D21 prototype's dialect; kept so the old proof harness still runs):
  request : {"bundle_dir": str, "bundle_id": str|null, "module": str,
             "class": str, "activity_id": str|null,
             "single_process": bool, "log_path": str|null}
  reply   : {"status": "ok", "pid": int} (fire-and-forget; connection
            closed) | {"status": "error", "error": str}

THE CHILD (v2)
==============
setsid (own session — A-98), signal mask + handlers reset to the post-execve
state, environ REPLACED with the client's (the shell's get_environment()
output lives in the client, not the zygote), chdir to the request's cwd,
stdio to the request's log_path, then sugar3.activity.activityinstance.main()
on the passthrough argv. The exit status is normalized (SystemExit with a
string code -> 1) and the reaper relays it (or the terminating signal) to the
waiting client.
"""

import errno
import json
import os
import signal
import socket
import sys

ZYGOTE_VERSION = "0.3-a268"

# Read once while sugar3 loads (style.py: the scaling; util.py: translated
# words; the font settings), so a child is only right for a launch that has
# the same values. serve() refuses any other launch and restarts with its
# values, see _env_matches().
LOAD_TIME_ENV = ("SUGAR_SCALING", "LANG", "LANGUAGE", "LC_ALL", "LC_MESSAGES",
                 "GSETTINGS_BACKEND", "XDG_DATA_DIRS", "XDG_CONFIG_HOME")
NO_GTK_ENV = "SUGAR_ZYGOTE_NO_GTK"  # set by our own re-exec, or by hand


def log(msg):
    sys.stderr.write("[zygote] %s\n" % msg)
    sys.stderr.flush()


def preload():
    """Import the shared cost. STOPS before any display/bus connection."""
    # stdlib slice of the launch path (activityinstance.main + activity.py)
    import argparse  # noqa: F401
    import errno  # noqa: F401
    import gettext  # noqa: F401
    import hashlib  # noqa: F401
    import io  # noqa: F401
    import json  # noqa: F401
    import logging  # noqa: F401
    import os  # noqa: F401
    import random  # noqa: F401
    import signal  # noqa: F401
    import sys  # noqa: F401
    import time  # noqa: F401
    from functools import partial  # noqa: F401

    # dbus, Gio, sugar3.bundle and activityinstance's module level
    # (DBusGMainLoop integration, no connect). NOT activity.py or GTK: up to
    # 0.2 this comment said so, but the activity imports those itself, so
    # every launch still paid for them (A-268). preload_gtk() loads them.
    import sugar3.activity.activityinstance  # noqa: F401

    if os.environ.get(NO_GTK_ENV) != "1":
        try:
            preload_gtk()
        except Exception as e:
            log("GTK-PRELOAD failed (%s: %s)" % (type(e).__name__, e))
            _restart({NO_GTK_ENV: "1"})
        sockets, threads = process_state()
        if sockets or threads != 1:
            log("GTK-PRELOAD left sockets=%d threads=%d" % (sockets, threads))
            _restart({NO_GTK_ENV: "1"})

    log("PRELOAD-COMPLETE modules=%d" % len(sys.modules))


def process_state():
    """(open sockets, threads) of this process. A child inherits the sockets
    but not the threads, so both must be nil (0, 1) before the first fork."""
    sockets = 0
    for name in os.listdir("/proc/self/fd"):
        try:
            if os.readlink("/proc/self/fd/" + name).startswith("socket:"):
                sockets += 1
        except OSError:
            pass
    return sockets, len(os.listdir("/proc/self/task"))


def _restart(extra_env):
    """Become a fresh zygote with these variables (None removes one)."""
    env = dict(os.environ)
    for key, value in extra_env.items():
        if value is None:
            env.pop(key, None)
        else:
            env[key] = value
    log("restarting with %s" % ", ".join(
        "%s=%s" % kv for kv in sorted(extra_env.items())))
    # A pending or blocked signal must not follow us through the exec.
    signal.pthread_sigmask(signal.SIG_SETMASK, set())
    os.execve(sys.executable, [sys.executable] + sys.argv, env)


def _font_settings():
    """The settings style.py reads, read in a throwaway process: GSettings
    starts threads and may connect to the bus, which must not happen here."""
    r, w = os.pipe()
    pid = os.fork()
    if pid == 0:
        values = {}
        try:
            from gi.repository import Gio
            if "org.sugarlabs.font" in Gio.Settings.list_schemas():
                settings = Gio.Settings("org.sugarlabs.font")
                for key in settings.list_keys():
                    values[key] = settings.get_value(key).unpack()
            os.write(w, json.dumps(values).encode("utf-8"))
        finally:
            os._exit(0)
    os.close(w)
    data = b""
    while True:
        chunk = os.read(r, 4096)
        if not chunk:
            break
        data += chunk
    os.close(r)
    os.waitpid(pid, 0)
    return json.loads(data.decode("utf-8"))  # empty = failed: ValueError


def preload_gtk():
    """Import GTK and sugar3's activity modules without opening anything.

    Three things would connect or start threads as they load: PyGObject's
    Gdk and Gtk overrides (each calls init_check) and sugar3.graphics.style
    (the font settings). Hold those back; the child does the real GTK start.
    """
    fonts = _font_settings()
    import gi
    gi.require_version("Gdk", "3.0")
    gi.require_version("Gtk", "3.0")
    from gi.module import get_introspection_module
    gdk = get_introspection_module("Gdk")
    gtk = get_introspection_module("Gtk")
    real_gdk, real_gtk = gdk.init_check, gtk.init_check
    gdk.init_check = gtk.init_check = lambda argv=None: (True, argv or [])
    try:
        from gi.repository import Gio, Gdk, Gtk  # noqa: F401
    finally:
        gdk.init_check, gtk.init_check = real_gdk, real_gtk

    class FontSettings:
        """Stands in for Gio.Settings while style.py loads, no longer."""
        def __init__(self, schema):
            if schema != "org.sugarlabs.font":
                raise RuntimeError("unexpected settings read: %s" % schema)

        def __getattr__(self, name):
            if name.startswith("get_"):
                return fonts.__getitem__
            raise AttributeError(name)

        @staticmethod
        def list_schemas():
            return ["org.sugarlabs.font"] if fonts else []

    real_settings = Gio.Settings
    Gio.Settings = FontSettings
    try:
        import sugar3.graphics.style  # noqa: F401
    finally:
        Gio.Settings = real_settings

    import sugar3.activity.activity  # noqa: F401
    import sugar3.activity.widgets  # noqa: F401
    import sugar3.graphics.toolbarbox  # noqa: F401

    global _child_gtk_init

    def _child_gtk_init():
        # What the override does at import time in a normal launch.
        ok, argv = Gtk.init_check(sys.argv)
        sys.argv = list(argv)
        for name in ("gi.overrides.Gdk", "gi.overrides.Gtk"):
            sys.modules[name].initialized = ok


def _child_gtk_init():
    """Replaced by preload_gtk(); without it the activity's import does it."""


def _env_matches(req):
    """{} if this launch can use our preload, else the values it needs."""
    env = req.get("env")
    if env is None or os.environ.get(NO_GTK_ENV) == "1":
        return {}
    return {key: env.get(key) for key in LOAD_TIME_ENV
            if env.get(key) != os.environ.get(key)}


def _unix_table():
    """inode -> peer/local path map from /proc/net/unix (may be absent on
    non-Linux; the audit then degrades to a socket-fd count)."""
    table = {}
    try:
        with open("/proc/net/unix") as f:
            next(f)  # header
            for line in f:
                parts = line.split()
                if len(parts) < 8:
                    continue
                inode = parts[6]
                path = parts[7] if len(parts) > 7 else ""
                table[inode] = path
    except OSError:
        pass
    return table


def audit_fds():
    """Fail closed if the preload leaked an X connection; warn on a bus
    connection (both would be shared with every forked child)."""
    sockets = []
    fd_dir = "/proc/self/fd"
    try:
        names = sorted(os.listdir(fd_dir))
    except OSError as e:
        log("AUDIT-WARN cannot list %s: %s" % (fd_dir, e))
        return True
    for name in names:
        try:
            link = os.readlink(os.path.join(fd_dir, name))
        except OSError:
            continue
        if link.startswith("socket:["):
            sockets.append(link[8:-1])
    table = _unix_table()
    x_hits = []
    bus_hits = []
    for inode in sockets:
        path = table.get(inode, "")
        if "X11-unix" in path:
            x_hits.append(path)
        elif "dbus" in path:
            bus_hits.append(path)
    log("AUDIT: socket_fds=%d named_sockets=%d threads=%d" %
        (len(sockets), sum(1 for i in sockets if table.get(i)),
         process_state()[1]))
    # A client's end of a unix socket has no path in /proc/net/unix, so the
    # name checks below cannot see a connection to X (A-268). Any socket or
    # second thread at this point is a fault.
    if sockets or process_state()[1] != 1:
        log("AUDIT-FAIL: the preload must leave no socket and one thread")
        return False
    if x_hits:
        log("AUDIT-FAIL: preload opened X connection(s): %s" % ", ".join(x_hits))
        return False
    if bus_hits:
        log("AUDIT-WARN: preload holds bus connection(s) — children would "
            "inherit them: %s" % ", ".join(bus_hits))
    else:
        log("AUDIT: no X11 connections, no dbus connections")
    return True


def _reset_signal_handlers():
    """Restore every non-default handler to SIG_DFL.

    Signals already SIG_IGN keep that disposition — matching execve
    semantics (ignored dispositions survive exec, caught ones do not).
    """
    for sig in range(1, signal.NSIG):
        try:
            h = signal.getsignal(sig)
        except (ValueError, OSError, RuntimeError):
            continue
        if h is None or h is signal.SIG_DFL or h is signal.SIG_IGN:
            continue
        try:
            signal.signal(sig, signal.SIG_DFL)
        except (ValueError, OSError, RuntimeError):
            pass  # uncatchable signals (SIGKILL/SIGSTOP) — nothing to do


def _child(conn, listen_fd, req):
    """Run one activity launch in a forked child. Never returns."""
    try:
        os.close(listen_fd)
    except OSError:
        pass
    try:
        conn.close()
    except OSError:
        pass

    # Post-execve signal state: nothing blocked, nothing caught. The fork
    # happens with SIGCHLD briefly blocked in the parent; the child must not
    # inherit that mask.
    try:
        signal.pthread_sigmask(signal.SIG_SETMASK, set())
    except (ValueError, OSError, RuntimeError):
        pass
    _reset_signal_handlers()

    # A-98: the child gets its own session. The shell stops activities with
    # pid-targeted signals (jarabe/view/palettes.py: os.kill(pid, SIGTERM));
    # the sugar-activity3 client forwards those here, and setsid keeps
    # session/group-wide signals from sweeping the activity with the shell.
    try:
        os.setsid()
    except OSError:
        pass  # cannot happen for a just-forked child; paranoia is cheap

    # When memory runs out, Linux should stop an activity, not Sugar itself. A
    # normal launch gets the same number from activityfactory.py.
    try:
        with open("/proc/self/oom_score_adj", "w") as score:
            score.write("300")
    except OSError:
        pass

    # Per-launch environment: the shell's get_environment() output lives in
    # the CLIENT's environ (SUGAR_BUNDLE_PATH/ID, SUGAR_ACTIVITY_ROOT, the
    # bundle bin on PATH, ...); the zygote's own predates it.
    env = req.get("env")
    if env is not None:
        os.environ.clear()
        os.environ.update(env)

    log_path = req.get("log_path")
    if log_path:
        try:
            fd = os.open(log_path, os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o644)
            os.dup2(fd, 1)
            os.dup2(fd, 2)
            devnull = os.open(os.devnull, os.O_RDONLY)
            os.dup2(devnull, 0)
            if fd > 2:
                os.close(fd)
        except OSError as e:
            sys.stderr.write("[zygote-child] cannot open log %s: %s\n"
                             % (log_path, e))
    # log_path None (the client's fd 1 was not a plain file): keep the
    # zygote's stdio — the launch still happens, only the per-launch log is
    # lost. The miss/fallback path is unaffected.

    cwd = req.get("cwd") or req.get("bundle_dir")
    if cwd:
        try:
            os.chdir(cwd)
        except OSError as e:
            sys.stderr.write("[zygote-child] chdir %s failed: %s\n"
                             % (cwd, e))
            os._exit(1)

    if req.get("v") == 2:
        # Verbatim passthrough: main() parses exactly what a normal launch
        # would have been given (activityfactory.get_command()'s output).
        sys.argv = ["sugar-activity3"] + list(req.get("argv", []))
    else:
        argv = ["sugar-activity3",
                "%s.%s" % (req["module"], req["class"])]
        if req.get("bundle_id"):
            # main() only fills options.bundle_id from the bundle when NO
            # -a was given; with -s (single process) it then crashes on
            # None.replace. The shell's get_command always passes -b —
            # mirror that here.
            argv += ["-b", req["bundle_id"]]
        if req.get("activity_id"):
            argv += ["-a", req["activity_id"]]
        if req.get("single_process"):
            argv += ["-s"]
        sys.argv = argv

    from sugar3.activity import activityinstance
    code = 0
    try:
        _child_gtk_init()
        activityinstance.main()
    except SystemExit as e:
        c = e.code
        if c is None:
            code = 0
        elif isinstance(c, int):
            code = c
        else:
            try:
                sys.stderr.write("%s\n" % c)
            except Exception:
                pass
            code = 1  # CPython: a string code prints to stderr, exits 1
    except BaseException:
        import traceback
        traceback.print_exc()
        sys.stderr.write("[zygote-child] launch failed\n")
        code = 1
    try:
        sys.stdout.flush()
        sys.stderr.flush()
    except Exception:
        pass
    os._exit(code)


# child pid -> the client connection awaiting that child's exit relay.
# Mutated from the main loop and from the SIGCHLD handler; the fork path
# blocks SIGCHLD across fork->register->sweep so no exit can slip through.
WAITERS = {}


def _handle_exit(pid, status):
    """Relay one child's termination to its waiting client, if any."""
    conn = WAITERS.pop(pid, None)
    if conn is None:
        return
    if os.WIFEXITED(status):
        msg = {"status": "exited", "pid": pid,
               "exit_code": os.WEXITSTATUS(status)}
    elif os.WIFSIGNALED(status):
        msg = {"status": "exited", "pid": pid,
               "exit_signal": os.WTERMSIG(status)}
    else:
        # Stopped/continued: not a final state we should report; treat as a
        # generic failure so a waiting client never hangs on it.
        msg = {"status": "exited", "pid": pid, "exit_code": 1}
    try:
        conn.sendall((json.dumps(msg) + "\n").encode("utf-8"))
    except OSError:
        pass  # client gone before the relay — nothing left to do
    finally:
        try:
            conn.close()
        except OSError:
            pass


def _reap(signum, frame):
    while True:
        try:
            pid, status = os.waitpid(-1, os.WNOHANG)
        except ChildProcessError:
            return
        except InterruptedError:
            continue
        if pid == 0:
            return
        _handle_exit(pid, status)


def serve(socket_path):
    try:
        os.unlink(socket_path)
    except OSError as e:
        if e.errno != errno.ENOENT:
            raise
    listener = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    listener.bind(socket_path)
    os.chmod(socket_path, 0o600)
    listener.listen(8)
    signal.signal(signal.SIGCHLD, _reap)

    def _stop(signum, frame):
        try:
            os.unlink(socket_path)
        except OSError:
            pass
        os._exit(0)

    signal.signal(signal.SIGTERM, _stop)
    signal.signal(signal.SIGINT, _stop)
    log("LISTENING socket=%s version=%s" % (socket_path, ZYGOTE_VERSION))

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
            data = conn.recv(65536)
            if not data:
                conn.close()
                continue
            req = json.loads(data.decode("utf-8").split("\n", 1)[0])
            differs = _env_matches(req)
            if differs:
                # A miss for this launch; ready again for the next one.
                conn.sendall((json.dumps(
                    {"status": "error", "error": "loaded with other values "
                     "of " + ", ".join(sorted(differs))}) + "\n").encode())
                conn.close()
                if not WAITERS:  # else activities still need our exit relay
                    _restart(differs)
                continue
            # Block SIGCHLD across fork->register->sweep: a child that dies
            # instantly must not slip its exit past the waiter registration.
            old_mask = signal.pthread_sigmask(
                signal.SIG_BLOCK, {signal.SIGCHLD})
            try:
                pid = os.fork()
                if pid == 0:
                    _child(conn, listener.fileno(), req)
                    os._exit(0)  # pragma: no cover
                reply = {"status": "ok", "pid": pid}
                try:
                    conn.sendall((json.dumps(reply) + "\n").encode("utf-8"))
                except OSError:
                    pass
                if req.get("v") == 2:
                    # v2: the connection STAYS OPEN and carries the exit relay.
                    conn.settimeout(None)
                    WAITERS[pid] = conn
                    try:
                        wpid, status = os.waitpid(pid, os.WNOHANG)
                    except ChildProcessError:
                        wpid, status = 0, 0
                    if wpid == pid:
                        _handle_exit(pid, status)
                else:
                    # v1 (D21 prototype): fire-and-forget.
                    conn.close()
            finally:
                signal.pthread_sigmask(signal.SIG_SETMASK, old_mask)
        except (ValueError, KeyError, OSError) as e:
            try:
                conn.sendall((json.dumps(
                    {"status": "error", "error": str(e)}) + "\n").encode("utf-8"))
                conn.close()
            except OSError:
                pass


def main():
    import argparse
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--socket", required=True,
                        help="unix socket path to serve")
    parser.add_argument("--log", default=None,
                        help="also write the log to this file (stderr dup)")
    parser.add_argument("--skip-audit", action="store_true",
                        help=argparse.SUPPRESS)  # desk-harness escape hatch
    args = parser.parse_args()

    if args.log:
        fd = os.open(args.log, os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o644)
        os.dup2(fd, 2)
        if fd > 2:
            os.close(fd)

    preload()
    if not args.skip_audit and not audit_fds():
        log("preload leaked an X connection — refusing to serve (A-49 hazard)")
        sys.exit(2)
    serve(args.socket)


if __name__ == "__main__":
    main()
