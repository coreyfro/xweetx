#!/usr/bin/env python3
"""test-n67.py — native test driver for sugar-activity3.c (N67).

Runs the C client against fake-zygote.py (a faithful stand-in for the v2
server side) and covers every case A-267 names:

  1-3    hit + child exit status 0 / 42 / 255 relayed unchanged
  4      child killed by a signal -> client dies of the same signal
         (Python-client parity in the same case)
  5-7    SIGTERM/SIGINT/SIGHUP forwarding to the child, relay, re-raise
  8      socket missing -> miss + wrapper exec (argv/cwd intact)
  9      zygote accepts but never answers -> miss after
         SUGAR_ZYGOTE_TIMEOUT
  10     error reply -> miss + wrapper
  11     zygote dies mid-flight (after ok+pid, before the relay) ->
         contact lost, client outlives the child, exits 0 (D21 §4.6),
         Python-client parity
  12     the REAL Python client as the fallback wrapper: C miss -> the
         wrapper's own miss -> its in-process fallback (no sugar3 on this
         host, so it ends in ImportError — what matters is the chain ran)
  13     encoding equivalence: quotes, newlines, backslashes, control
         chars, valid UTF-8, INVALID UTF-8 bytes (\\udcXX surrogateescape),
         duplicate keys (last wins), a 30 KB value, a no-'=' entry, and
         argv arguments — compared against what the child received
  14     SUGAR_ZYGOTE_DISABLE=1 -> miss + wrapper
  15     probe: what CPython's os.environ does with a no-'=' entry
  16     a 100 KB environment value: the request exceeds the zygote's
         single 65536-byte recv window -> truncation -> error -> miss
         (both clients; the C arm proves no crash/hang)
  17     DIFFERENTIAL: relay delayed 13 s (> the 10 s default timeout).
         The Python client's socket timeout leaks into its relay wait:
         it gives up at ~10 s and exits 0, losing the child's real exit
         code. The C client waits (no timeout on the relay) and exits
         with the child's status. Difference #1, demonstrated.
  18     valgrind: the hit/signal/contact-loss/miss paths under
         --leak-check=full --error-exitcode=99. The binary runs from a
         directory with NO sidecar and /usr/bin/sugar-activity3.py is
         absent on this host, so the miss case ends at exit 127 without
         exec'ing anything under valgrind.

The client's stdout/stderr always point at a launch-log file, like the
shell's child_watch does — that also exercises the log_path mechanism.

Exit status: 0 when every case passes, 1 otherwise.
"""

import ctypes
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import time

_libc = ctypes.CDLL(None, use_errno=True)


def _char_star_array(items):
    """char*[] (NULL-terminated) from a list of bytes — for raw execve."""
    arr = (ctypes.c_char_p * (len(items) + 1))()
    for i, s in enumerate(items):
        arr[i] = s
    arr[len(items)] = None
    return arr


def _execve_raw(path, argv, envp):
    """execve(2) with raw byte lists — duplicates and no-'=' entries
    included, which no Python mapping can express."""
    _libc.execve(ctypes.c_char_p(path),
                 _char_star_array(argv),
                 _char_star_array(envp))

HERE = os.path.dirname(os.path.abspath(__file__))
CSRC = os.path.join(HERE, "..", "sugar-activity3.c")
CLIENT = os.path.join(HERE, "sugar-activity3-c")
FAKE_ZYGOTE = os.path.join(HERE, "fake-zygote.py")
FAKE_CHILD = os.path.join(HERE, "fake-child.py")
PY_CLIENT = os.path.abspath(os.path.join(HERE, "..", "sugar-activity3"))
STUB_WRAPPER = os.path.join(HERE, "sugar-activity3.py")

HIT_RE = re.compile(r"zygote hit, child pid (\d+) \(client (\S+)\)")
MISS_RE = re.compile(r"zygote miss \((.*)\) — normal launch")

FAILURES = []
NOTES = []


def check(cond, msg):
    if not cond:
        FAILURES.append(msg)
        print("    FAIL: %s" % msg)
    return cond


def note(msg):
    NOTES.append(msg)
    print("    note: %s" % msg)


def read_text(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return ""


# ---------------------------------------------------------------- setup

def build():
    """Compile the C client with warnings on (the gate for every case)."""
    r = subprocess.run(
        ["gcc", "-std=c99", "-Wall", "-Wextra", "-Wpedantic", "-O2",
         "-o", CLIENT, CSRC],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if r.returncode != 0:
        print(r.stdout)
        check(False, "gcc failed (see output above)")
        sys.exit(1)
    if r.stdout.strip():
        note("gcc warnings:\n%s" % r.stdout.strip())


def write_stub():
    """The Python stub wrapper the C client execs on a miss: records the
    exec (argv/cwd) and exits 0 (or N67_WRAPPER_EXIT)."""
    with open(STUB_WRAPPER, "w") as f:
        f.write('''#!/usr/bin/env python3
"""N67 test stub standing in for the real sugar-activity3.py wrapper.
The C client execs it on any miss; record the exec and exit."""
import json, os, sys
mark = os.environ.get("N67_WRAPPER_MARK", "/tmp/n67-wrapper-mark")
doc = {"argv": sys.argv[1:], "cwd": os.getcwd()}
with open(mark, "a") as f:
    f.write(json.dumps(doc) + "\\n")
sys.exit(int(os.environ.get("N67_WRAPPER_EXIT", "0")))
''')
    os.chmod(STUB_WRAPPER, 0o755)


class Fake:
    """A running fake-zygote.py instance."""

    def __init__(self, mode, relay_delay=0.0):
        self.dir = tempfile.mkdtemp(prefix="n67-fake-")
        self.sock = os.path.join(self.dir, "zygote.sock")
        self.record = os.path.join(self.dir, "record.jsonl")
        self.log = os.path.join(self.dir, "fake.log")
        argv = [sys.executable, FAKE_ZYGOTE,
                "--socket", self.sock, "--mode", mode,
                "--child", FAKE_CHILD,
                "--record", self.record, "--log", self.log]
        if relay_delay:
            argv += ["--relay-delay", str(relay_delay)]
        self.logfh = open(self.log, "a")
        self.proc = subprocess.Popen(argv, stdout=subprocess.DEVNULL,
                                     stderr=self.logfh, cwd=self.dir)
        deadline = time.time() + 5
        while not os.path.exists(self.sock):
            if self.proc.poll() is not None:
                check(False, "fake (%s) died at startup; log:\n%s"
                      % (mode, read_text(self.log)))
                return
            if time.time() > deadline:
                check(False, "fake (%s) never created its socket" % mode)
                return
            time.sleep(0.05)

    def records(self):
        out = []
        for line in read_text(self.record).splitlines():
            try:
                out.append(json.loads(line))
            except ValueError:
                pass
        return out

    def stop(self):
        try:
            self.proc.terminate()
            self.proc.wait(timeout=5)
        except Exception:
            self.proc.kill()
        try:
            self.logfh.close()
        except Exception:
            pass
        try:
            os.unlink(self.sock)
        except OSError:
            pass
        shutil.rmtree(self.dir, ignore_errors=True)


def client_env(sock=None, mark=None, **extra):
    e = dict(os.environ)
    for k in ("SUGAR_ZYGOTE_SOCKET", "SUGAR_ZYGOTE_TIMEOUT",
              "SUGAR_ZYGOTE_DISABLE"):
        e.pop(k, None)
    if sock:
        e["SUGAR_ZYGOTE_SOCKET"] = sock
    if mark:
        e["N67_WRAPPER_MARK"] = mark
    e.update(extra)
    return e


def run_client(args, env=None, cwd=None, timeout=90, binary=None,
               logpath=None):
    """Run the client with stdout+stderr pointed at a launch log (like the
    shell's child_watch does). Returns (returncode, elapsed, logtext)."""
    binary = binary or CLIENT
    t0 = time.monotonic()
    if logpath:
        with open(logpath, "wb") as lf:
            p = subprocess.run([binary] + list(args), env=env, cwd=cwd,
                               stdout=lf, stderr=subprocess.STDOUT,
                               timeout=timeout)
        el = time.monotonic() - t0
        return p.returncode, el, read_text(logpath)
    p = subprocess.run([binary] + list(args), env=env, cwd=cwd,
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                       timeout=timeout)
    el = time.monotonic() - t0
    return p.returncode, el, p.stdout.decode("utf-8", "replace")


def run_raw(binary, args, envp, cwd=None, logpath=None, timeout=90):
    """Exec a binary with a RAW envp list (duplicates, no-'=' entries —
    impossible through subprocess's dict). stdout/stderr -> logpath."""
    logpath = logpath or os.path.join(cwd or ".", "launch.log")
    fd = os.open(logpath, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o644)
    pid = os.fork()
    if pid == 0:
        try:
            os.dup2(fd, 1)
            os.dup2(fd, 2)
            if cwd:
                os.chdir(cwd)
            enc = lambda s: s.encode("utf-8", "surrogateescape")
            _execve_raw(enc(binary),
                        [enc(a) for a in [binary] + list(args)],
                        [enc(e) for e in envp])
        except BaseException:
            os._exit(127)
        os._exit(127)
    os.close(fd)
    t0 = time.monotonic()
    _, status = os.waitpid(pid, 0)
    el = time.monotonic() - t0
    if os.WIFEXITED(status):
        rc = os.WEXITSTATUS(status)
    elif os.WIFSIGNALED(status):
        rc = -os.WTERMSIG(status)
    else:
        rc = status
    return rc, el, read_text(logpath)


# ---------------------------------------------------------------- cases

def case_hit(tmp, code):
    name = "hit-exit%d" % code
    fake = Fake("normal")
    try:
        if not os.path.exists(fake.sock):
            return
        mark = os.path.join(tmp, "wrapper-%d" % code)
        env = client_env(sock=fake.sock, mark=mark)
        log = os.path.join(tmp, "launch-%d.log" % code)
        rc, el, text = run_client(["exit", str(code)], env=env, cwd=tmp,
                                  logpath=log)
        check(rc == code, "%s: client exit %d, want %d (log: %s)"
              % (name, rc, code, text.strip()[:200]))
        m = HIT_RE.search(text)
        check(m is not None, "%s: no 'zygote hit, child pid N (client V)' "
              "line in %r" % (name, text[:200]))
        check("zygote miss" not in text, "%s: unexpected miss line" % name)
        check(not os.path.exists(mark),
              "%s: wrapper must not run on a hit" % name)
        if m:
            pids = [r.get("child_pid") for r in fake.records()
                    if r.get("child_pid")]
            check(int(m.group(1)) in pids,
                  "%s: hit pid %s not among faked child pids %s"
                  % (name, m.group(1), pids))
            note("%s: %r (client %s)" % (name, m.group(0), m.group(2)))
    finally:
        fake.stop()


def case_child_signal(tmp):
    fake = Fake("normal")
    try:
        if not os.path.exists(fake.sock):
            return
        env = client_env(sock=fake.sock)
        rc, el, text = run_client(["killme", "11"], env=env, cwd=tmp,
                                  logpath=os.path.join(tmp, "sig-c.log"))
        check(rc == -signal.SIGSEGV,
              "child-signal (C): exit %s, want -SIGSEGV (log: %s)"
              % (rc, text.strip()[:200]))
        check(HIT_RE.search(text) is not None, "child-signal (C): no hit")
        # Python-client parity: same observable result.
        rc2, el2, text2 = run_client(
            ["killme", "11"], env=env, cwd=tmp, binary=PY_CLIENT,
            logpath=os.path.join(tmp, "sig-py.log"))
        check(rc2 == -signal.SIGSEGV,
              "child-signal (python): exit %s, want -SIGSEGV (log: %s)"
              % (rc2, text2.strip()[:200]))
        note("child-signal: both arms die of SIGSEGV via the relay")
    finally:
        fake.stop()


def case_forward(tmp, sig):
    name = "forward-%s" % signal.Signals(sig).name
    fake = Fake("normal")
    try:
        if not os.path.exists(fake.sock):
            return
        mark = os.path.join(tmp, "stopsig-%d" % sig)
        env = client_env(sock=fake.sock)
        log = os.path.join(tmp, "launch-fwd-%d.log" % sig)
        with open(log, "wb") as lf:
            p = subprocess.Popen([CLIENT, "stopsig", mark], env=env, cwd=tmp,
                                 stdout=lf, stderr=subprocess.STDOUT)
            time.sleep(0.8)          # let the child install its handler
            p.send_signal(sig)
            try:
                rc = p.wait(timeout=10)
            except subprocess.TimeoutExpired:
                p.kill()
                rc = "TIMEOUT"
        text = read_text(log)
        check(rc == -sig, "%s: client exit %s, want -%d (log: %s)"
              % (name, rc, sig, text.strip()[:200]))
        marker = read_text(mark).strip()
        check(marker == "got-%d" % sig,
              "%s: child marker %r, want 'got-%d' (signal never reached "
              "the child?)" % (name, marker, sig))
    finally:
        fake.stop()


def case_socket_missing(tmp):
    env = client_env(sock="/tmp/n67-no-such-socket",
                     mark=os.path.join(tmp, "w-sm"))
    log = os.path.join(tmp, "launch-sm.log")
    rc, el, text = run_client(["exit", "7"], env=env, cwd=tmp, logpath=log)
    check(rc == 0, "socket-missing: exit %s, want 0 (log: %s)"
          % (rc, text.strip()[:200]))
    m = MISS_RE.search(text)
    check(m is not None, "socket-missing: no miss line in %r" % text[:300])
    if m:
        check("No such file or directory" in m.group(1)
              or "connect" in m.group(1),
              "socket-missing: miss reason %r lacks a connect error"
              % m.group(1))
        note("socket-missing: reason %r" % m.group(1))
    check(HIT_RE.search(text) is None, "socket-missing: unexpected hit")
    mark = os.path.join(tmp, "w-sm")
    check(os.path.exists(mark), "socket-missing: wrapper never ran")
    if os.path.exists(mark):
        doc = json.loads(read_text(mark).splitlines()[-1])
        check(doc["argv"] == ["exit", "7"],
              "socket-missing: wrapper argv %r" % doc["argv"])
        check(os.path.realpath(doc["cwd"]) == os.path.realpath(tmp),
              "socket-missing: wrapper cwd %r" % doc["cwd"])


def case_timeout(tmp):
    fake = Fake("silent")
    try:
        if not os.path.exists(fake.sock):
            return
        env = client_env(sock=fake.sock,
                         mark=os.path.join(tmp, "w-to"),
                         SUGAR_ZYGOTE_TIMEOUT="1")
        log = os.path.join(tmp, "launch-to.log")
        rc, el, text = run_client(["exit", "7"], env=env, cwd=tmp,
                                  logpath=log)
        check(rc == 0, "timeout: exit %s, want 0 (log: %s)"
              % (rc, text.strip()[:200]))
        check(0.9 <= el < 5, "timeout: elapsed %.1f s, want ~1 s" % el)
        m = MISS_RE.search(text)
        check(m is not None and "no reply" in m.group(1),
              "timeout: missing 'no reply' miss line in %r" % text[:300])
        check(any(r.get("parse_ok") for r in fake.records()),
              "timeout: fake never saw a parsable request")
        note("timeout: elapsed %.1f s, reason %r"
             % (el, m.group(1) if m else None))
    finally:
        fake.stop()


def case_error_reply(tmp):
    fake = Fake("error")
    try:
        if not os.path.exists(fake.sock):
            return
        env = client_env(sock=fake.sock, mark=os.path.join(tmp, "w-er"))
        log = os.path.join(tmp, "launch-er.log")
        rc, el, text = run_client(["exit", "7"], env=env, cwd=tmp,
                                  logpath=log)
        check(rc == 0, "error-reply: exit %s, want 0 (log: %s)"
              % (rc, text.strip()[:200]))
        m = MISS_RE.search(text)
        check(m is not None and "fake zygote error" in m.group(1),
              "error-reply: missing/incorrect miss line in %r" % text[:300])
        check(os.path.exists(os.path.join(tmp, "w-er")),
              "error-reply: wrapper never ran")
        if m:
            note("error-reply: reason %r" % m.group(1))
    finally:
        fake.stop()


def case_contact_loss(tmp):
    fake = Fake("die")
    try:
        if not os.path.exists(fake.sock):
            return
        env = client_env(sock=fake.sock)
        # C arm: child sleeps 2 s; the client must outlive it and exit 0.
        rc, el, text = run_client(["sleep", "2"], env=env, cwd=tmp,
                                  logpath=os.path.join(tmp, "cl-c.log"))
        check(rc == 0, "contact-loss (C): exit %s, want 0 (log: %s)"
              % (rc, text.strip()[:200]))
        check(el >= 1.8, "contact-loss (C): elapsed %.1f s < child's 2 s — "
              "client did not wait for the child" % el)
        check(HIT_RE.search(text) is not None, "contact-loss (C): no hit")
        check("zygote miss" not in text, "contact-loss (C): miss line")
    finally:
        fake.stop()
    # Python arm: it needs its OWN fresh "die" fake — the first one exited
    # right after replying, which IS the contact-loss scenario.
    fake = Fake("die")
    try:
        if not os.path.exists(fake.sock):
            return
        env = client_env(sock=fake.sock)
        rc2, el2, text2 = run_client(
            ["sleep", "2"], env=env, cwd=tmp, binary=PY_CLIENT,
            logpath=os.path.join(tmp, "cl-py.log"))
        check(rc2 == 0, "contact-loss (python): exit %s, want 0 (log: %s)"
              % (rc2, text2.strip()[:200]))
        check(el2 >= 1.8, "contact-loss (python): elapsed %.1f s" % el2)
        note("contact-loss: both arms exit 0 after outliving the child "
             "(C %.1f s, python %.1f s)" % (el, el2))
    finally:
        fake.stop()


def case_wrapper_chain_real(tmp):
    """The real Python client as the fallback wrapper: C miss -> wrapper
    miss -> in-process fallback -> ImportError (no sugar3 on this host)."""
    d = os.path.join(tmp, "chain")
    os.makedirs(d, exist_ok=True)
    binary = os.path.join(d, "sugar-activity3-c")
    shutil.copy2(CLIENT, binary)
    sidecar = os.path.join(d, "sugar-activity3.py")
    shutil.copy2(PY_CLIENT, sidecar)
    os.chmod(sidecar, 0o755)
    fake = Fake("error")
    try:
        if not os.path.exists(fake.sock):
            return
        env = client_env(sock=fake.sock)
        log = os.path.join(d, "launch.log")
        rc, el, text = run_client(["exit", "7"], env=env, cwd=d,
                                  binary=binary, logpath=log)
        misses = MISS_RE.findall(text)
        check(len(misses) == 2,
              "wrapper-chain: expected 2 miss lines (C + wrapper), got %d: "
              "%r" % (len(misses), text[:400]))
        check(rc != 0, "wrapper-chain: the wrapper should end non-zero "
              "here (no sugar3 -> ImportError), got %d" % rc)
        check("sugar3" in text or "ImportError" in text
              or "ModuleNotFoundError" in text,
              "wrapper-chain: no ImportError trace in %r" % text[:400])
        note("wrapper-chain: 2 misses, wrapper exit %d (ImportError path, "
             "as expected without sugar3)" % rc)
    finally:
        fake.stop()


def case_equivalence(tmp):
    fake = Fake("normal")
    try:
        if not os.path.exists(fake.sock):
            return
        dumpfile = os.path.join(tmp, "dump.json")
        weird_args = ['arg"quote', "arg\nnewline", "arg\\back",
                      "ünicode-é", "\udcff-badbyte", "tab\there"]
        bigval = "x" * 30000
        additions = [
            'QUOTE***"',
            "NEWLINE=***",
            "TAB=a\tb",
            "CTRL=\x01\x1f\x7f",
            "UTF8=éü中🎧",
            "BADBYTES=\udcff\udcfe\udc80",
            "DUP=first",
            "DUP=last",
            "BIG=" + bigval,
            "NOEQ",
        ]
        base = client_env(sock=fake.sock)
        envp = [k + "=" + v for k, v in base.items()]
        expected = dict(base)
        for entry in additions:
            envp.append(entry)
            if "=" in entry:
                k, v = entry.split("=", 1)
                expected[k] = v          # later duplicates overwrite
        # NOEQ carries no '=': neither client nor CPython dict holds it.

        log = os.path.join(tmp, "launch-eq.log")
        args = ["dump", dumpfile] + weird_args
        rc, el, text = run_raw(CLIENT, args, envp, cwd=tmp, logpath=log)
        check(rc == 0, "equivalence: client exit %s (log: %s)"
              % (rc, text.strip()[:200]))
        check(HIT_RE.search(text) is not None,
              "equivalence: no hit line (log: %r)" % text[:300])
        if not os.path.exists(dumpfile):
            check(False, "equivalence: child never wrote the dump")
            return
        doc = json.load(open(dumpfile))
        got_env = doc["env"]
        missing = sorted(set(expected) - set(got_env))
        extra = sorted(set(got_env) - set(expected))
        differing = {k: (expected[k][:40], got_env[k][:40])
                     for k in set(expected) & set(got_env)
                     if expected[k] != got_env[k]}
        check(not missing and not extra and not differing,
              "equivalence: env mismatch — missing %r, extra %r, "
              "differing %r" % (missing[:8], extra[:8],
                                dict(list(differing.items())[:8])))
        check(doc["argv"] == weird_args,
              "equivalence: argv mismatch — want %r got %r"
              % (weird_args, doc["argv"]))
        check(os.path.realpath(doc["cwd"]) == os.path.realpath(tmp),
              "equivalence: cwd %r" % doc["cwd"])
        check("NOEQ" not in got_env,
              "equivalence: no-'=' entry leaked into the child's env")
        note("equivalence: %d env entries round-tripped (quotes, newlines, "
             "ctrl, UTF-8, invalid bytes, dup last-wins, 30 KB value), "
             "argv %d args intact" % (len(expected), len(weird_args)))
    finally:
        fake.stop()


def case_disable(tmp):
    fake = Fake("normal")
    try:
        if not os.path.exists(fake.sock):
            return
        env = client_env(sock=fake.sock,
                         mark=os.path.join(tmp, "w-dis"),
                         SUGAR_ZYGOTE_DISABLE="1")
        log = os.path.join(tmp, "launch-dis.log")
        rc, el, text = run_client(["exit", "7"], env=env, cwd=tmp,
                                  logpath=log)
        check(rc == 0, "disable: exit %s" % rc)
        m = MISS_RE.search(text)
        check(m is not None and "disabled" in m.group(1),
              "disable: missing 'disabled' miss line in %r" % text[:300])
        check(os.path.exists(os.path.join(tmp, "w-dis")),
              "disable: wrapper never ran")
    finally:
        fake.stop()


def case_noeq_probe(tmp):
    """What does CPython's os.environ do with a no-'=' entry? The C client
    skips such entries before sending; this records whether CPython's own
    dict(os.environ) view would ever contain one (i.e. whether the Python
    client could send one)."""
    script = os.path.join(tmp, "probe-noeq.py")
    with open(script, "w") as f:
        f.write("import os\n"
                "print('HAS_NOEQ' if 'NOEQ' in os.environ else 'NO_NOEQ')\n")
    envp = ["PATH=/usr/bin:/bin", "NOEQ"]
    rc, el, text = run_raw(sys.executable, [script], envp, cwd=tmp,
                           logpath=os.path.join(tmp, "probe.log"))
    out = text.strip()
    check("NO_NOEQ" in out or "HAS_NOEQ" in out,
          "noeq-probe: unexpected probe output %r" % out)
    note("CPython os.environ with a no-'=' entry: %s (the C client skips "
         "such entries)" % out)


def case_big_env(tmp):
    big = "z" * 100000          # 100 KB value -> request over 64 KB
    fake = Fake("normal")
    try:
        if not os.path.exists(fake.sock):
            return
        env = client_env(sock=fake.sock, mark=os.path.join(tmp, "w-big"),
                         BIGENV=big)
        rc, el, text = run_client(["exit", "7"], env=env, cwd=tmp,
                                  logpath=os.path.join(tmp, "big-c.log"),
                                  timeout=60)
        m = MISS_RE.search(text)
        check(m is not None,
              "big-env (C): expected a miss (the zygote's single 65536-byte "
              "recv truncates the request), log: %r" % text[:300])
        check(rc == 0, "big-env (C): exit %s, want 0 (wrapper stub)" % rc)
        check(os.path.exists(os.path.join(tmp, "w-big")),
              "big-env (C): wrapper never ran")
        check(any(r.get("parse_ok") is False for r in fake.records()),
              "big-env: fake never reported a parse failure — record: %r"
              % fake.records()[:2])
        # Python arm: same truncation -> miss -> in-process fallback ->
        # ImportError without sugar3 (non-zero exit). No hang either way.
        rc2, el2, text2 = run_client(
            ["exit", "7"], env=env, cwd=tmp, binary=PY_CLIENT,
            logpath=os.path.join(tmp, "big-py.log"), timeout=60)
        check(MISS_RE.search(text2) is not None,
              "big-env (python): expected a miss line, log: %r"
              % text2[:300])
        note("big-env: 100 KB value -> request truncated at the zygote's "
             "65536-byte recv -> error -> miss; C exit %d, python exit %d "
             "(both miss, neither hangs)" % (rc, rc2))
    finally:
        fake.stop()


def case_differential(tmp):
    """Relay delayed 13 s (> the 10 s default reply timeout).

    Python client: the socket timeout leaks into the relay wait -> gives
    up at ~10 s -> /proc poll -> exits 0, LOSING the child's exit code.
    C client: no timeout on the relay -> waits -> exits with the child's
    real status (42). The behaviour difference the C header documents as
    deliberate."""
    fake = Fake("slow-relay", relay_delay=13)
    try:
        if not os.path.exists(fake.sock):
            return
        env = client_env(sock=fake.sock)
        rc, el, text = run_client(["exit", "42"], env=env, cwd=tmp,
                                  logpath=os.path.join(tmp, "diff-c.log"),
                                  timeout=60)
        check(rc == 42, "differential (C): exit %s, want 42 (log: %s)"
              % (rc, text.strip()[:200]))
        check(el >= 12.5, "differential (C): elapsed %.1f s < 13 s relay"
              % el)
        check(HIT_RE.search(text) is not None, "differential (C): no hit")

        rc2, el2, text2 = run_client(
            ["exit", "42"], env=env, cwd=tmp, binary=PY_CLIENT,
            logpath=os.path.join(tmp, "diff-py.log"), timeout=60)
        check(rc2 == 0,
              "differential (python): exit %s, want 0 (the documented "
              "degradation — log: %s)" % (rc2, text2.strip()[:200]))
        check(9 <= el2 <= 15,
              "differential (python): elapsed %.1f s, want ~10 s (its "
              "socket timeout) plus the /proc poll until the fake reaps"
              % el2)
        note("differential: relay delayed 13 s, child exits 42 — C arm "
             "exit 42 @ %.1f s (waits out the relay); python arm exit %d "
             "@ %.1f s (gives up on the relay at its 10 s socket timeout, "
             "polls /proc, exits 0 — the child's exit code is lost)"
             % (el, rc2, el2))
    finally:
        fake.stop()


def case_valgrind(tmp):
    if not shutil.which("valgrind"):
        note("valgrind: not installed — skipping case 18")
        return
    vg = ["valgrind", "-q", "--leak-check=full",
          "--show-leak-kinds=definite", "--error-exitcode=99"]
    # No sidecar next to the copied binary and no /usr/bin/sugar-activity3.py
    # on this host, so the miss case ends at the client's exit 127 without
    # exec'ing anything under valgrind.
    d = os.path.join(tmp, "vg")
    os.makedirs(d, exist_ok=True)
    binary = os.path.join(d, "sugar-activity3-c")
    shutil.copy2(CLIENT, binary)

    def vg_run(label, args, env, expect_rc):
        log = os.path.join(d, "vg-%s.log" % label)
        t0 = time.monotonic()
        with open(log, "wb") as lf:
            p = subprocess.run(vg + [binary] + args, env=env, cwd=d,
                               stdout=lf, stderr=subprocess.STDOUT,
                               timeout=300)
        el = time.monotonic() - t0
        text = read_text(log)
        lost = re.search(r"definitely lost: ([\d,]+) bytes", text)
        check(p.returncode != 99,
              "valgrind/%s: valgrind reported errors (exit 99):\n%s"
              % (label, text[-1500:]))
        if expect_rc is not None:
            check(p.returncode == expect_rc,
                  "valgrind/%s: exit %s, want %s"
                  % (label, p.returncode, expect_rc))
        if lost:
            check(lost.group(1).replace(",", "") == "0",
                  "valgrind/%s: definitely lost %s bytes"
                  % (label, lost.group(1)))
        note("valgrind/%s: exit %s after %.1f s%s"
             % (label, p.returncode, el,
                "" if not lost else ", definitely lost %s bytes"
                % lost.group(1)))

    fake = Fake("normal")
    try:
        if not os.path.exists(fake.sock):
            return
        env = client_env(sock=fake.sock)
        vg_run("hit-exit0", ["exit", "0"], env, 0)
        vg_run("hit-exit42", ["exit", "42"], env, 42)
        vg_run("child-signal", ["killme", "11"], env, None)
    finally:
        fake.stop()
    env = client_env(sock="/tmp/n67-no-such-socket-%d" % os.getpid())
    vg_run("socket-missing", ["exit", "7"], env, 127)
    fake = Fake("die")
    try:
        if not os.path.exists(fake.sock):
            return
        vg_run("contact-loss", ["sleep", "1"],
               client_env(sock=fake.sock), 0)
    finally:
        fake.stop()


# ---------------------------------------------------------------- main

def main():
    build()
    write_stub()
    tmp = tempfile.mkdtemp(prefix="n67-tests-")
    print("== N67 native tests (host: %s) ==" % os.uname().machine)
    try:
        case_hit(tmp, 0)
        case_hit(tmp, 42)
        case_hit(tmp, 255)
        case_child_signal(tmp)
        case_forward(tmp, signal.SIGTERM)
        case_forward(tmp, signal.SIGINT)
        case_forward(tmp, signal.SIGHUP)
        case_socket_missing(tmp)
        case_timeout(tmp)
        case_error_reply(tmp)
        case_contact_loss(tmp)
        case_wrapper_chain_real(tmp)
        case_equivalence(tmp)
        case_disable(tmp)
        case_noeq_probe(tmp)
        case_big_env(tmp)
        case_differential(tmp)
        case_valgrind(tmp)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print()
    if FAILURES:
        print("FAILED: %d check(s):" % len(FAILURES))
        for f in FAILURES:
            print("  - %s" % f)
        return 1
    print("ALL PASS (%d notes)" % len(NOTES))
    return 0


if __name__ == "__main__":
    sys.exit(main())