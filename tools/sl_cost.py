#!/usr/bin/env python
# sl_cost.py - A-10 launcher-cost driver, runs ON THE CARD (host python2.7).
# Measures sugar-launch's OWN cost (architect note A-10, 2026-12-12 ~07:50 UTC):
# from the launcher process's exec to the handoff moment ("create()" in A-10's
# sense -- this tree's launcher has no D-Bus Create method; it resolves the
# bundle path via org.laptop.Shell.GetBundlePath, then execve's the activity).
#
# usage: sl_cost.py RUNS BUNDLE TREE [DBUS_ADDR] [SV] [SBV]
#   DBUS/SV/SBV auto-detected when omitted (same sources as sl_measure.py).
#
# Launch mechanism: IDENTICAL to sl_measure.py's proven m2-sl.sh v4 pattern
# (chroot into the tree, setuid olpc, inject DISPLAY/DBUS/SUGAR_*, execve) --
# except execve targets /tmp/sugar-launch-timed, the timestamped copy under the
# tree's /tmp (NOT the installed /usr/bin/sugar-launch). The wrapper prints
# A10T WRAP right before its execve, so:
#   WRAP-t0     harness overhead (fork + chroot + wrapper python + setuid)
#   START-WRAP  kernel execve + fresh-interpreter start ("a fresh Python starting")
#   IMPORTS..   sugar3/dbus imports, SessionBus+get_object, GetBundlePath,
#               ActivityBundle+get_command (breakdown of "importing sugar3/dbus,
#               and the D-Bus round trip")
#   EXECV-WRAP  launcher's own cost, interpreter-start anchor  <-- PRIMARY
#   EXECV-t0    end-to-end incl. harness artifact (labeled, not the headline)
# Between runs: the launched activity is stopped (sl_stop.py WM_DELETE ->
# SIGTERM fallback), verified gone via a /proc scan, 5 s settle.
# Exit 0 when every run reached EXECV and stopped clean; 2 on any miss.
import os
import re
import subprocess
import sys
import time

TREE_TMP = "/tmp/sugar-launch-timed"   # inside the chroot = <tree>/tmp


def find_dbus():
    # same source as sl_measure.py: the session carries the bus address
    for p in os.listdir("/proc"):
        if not p.isdigit():
            continue
        try:
            with open("/proc/%s/cmdline" % p, "rb") as f:
                cmd = f.read().replace(b"\0", b" ").decode("utf-8", "replace")
            if "sugar-session" not in cmd and "jarabe.main" not in cmd:
                continue
            with open("/proc/%s/environ" % p, "rb") as f:
                env = f.read().split(b"\0")
            for e in env:
                if e.startswith(b"DBUS_SESSION_BUS_ADDRESS="):
                    return e.split(b"=", 1)[1].decode()
        except Exception:
            continue
    return ""


def sugar_version(tree):
    import glob
    for init in glob.glob(os.path.join(tree, "usr", "lib", "python3*",
                                       "site-packages", "sugar3", "__init__.py")):
        try:
            for line in open(init):
                m = re.match(r"^__version__\s*=\s*['\"]?([^'\"]+)['\"]?", line.strip())
                if m:
                    return m.group(1)
        except Exception:
            continue
    return "0.122"   # documented fallback (i38_boot.sh line: the tree is Sugar 0.122)


def bundle_version(tree, bundle):
    import glob
    infos = []
    infos += glob.glob(os.path.join(tree, "home", "olpc", "Activities", "*",
                                    "activity", "activity.info"))
    infos += glob.glob(os.path.join(tree, "usr", "share", "sugar", "activities", "*",
                                    "activity", "activity.info"))
    for info in infos:
        try:
            txt = open(info).read()
            if ("bundle_id = %s" % bundle) in txt or ("bundle_id=\"%s\"" % bundle) in txt \
               or ("bundle_id='%s'" % bundle) in txt:
                for line in txt.splitlines():
                    if line.strip().startswith("activity_version"):
                        return line.split("=", 1)[1].strip().strip('"').strip("'")
        except Exception:
            continue
    return "0"


def read_passwd_uid(tree, name="olpc"):
    try:
        with open(os.path.join(tree, "etc", "passwd")) as f:
            for line in f:
                if line.startswith(name + ":"):
                    p = line.split(":")
                    return int(p[2]), int(p[3])
    except Exception:
        pass
    return 1000, 1000


def tree_python(tree):
    for cand in ("/usr/bin/python3", "/usr/bin/python"):
        if os.path.exists(tree + cand):
            return cand
    return None


def activity_pids(bundle):
    out = []
    for p in os.listdir("/proc"):
        if not p.isdigit():
            continue
        try:
            with open("/proc/%s/cmdline" % p, "rb") as f:
                cmd = f.read().replace(b"\0", b" ").decode("utf-8", "replace")
            if "sugar-activity" in cmd and bundle in cmd:
                out.append(int(p))
        except Exception:
            continue
    return out


def parse_a10t(path):
    ts = {}
    try:
        for line in open(path):
            m = re.match(r"^A10T (\w+) ([0-9.]+)", line)
            if m:
                ts[m.group(1)] = float(m.group(2))
    except Exception:
        pass
    return ts


def main():
    if len(sys.argv) < 4:
        print("usage: sl_cost.py RUNS BUNDLE TREE [DBUS_ADDR] [SV] [SBV]")
        sys.exit(1)
    runs = int(sys.argv[1])
    bundle = sys.argv[2]
    tree = sys.argv[3]
    dbus_addr = sys.argv[4] if len(sys.argv) > 4 and sys.argv[4] else ""
    sv = sys.argv[5] if len(sys.argv) > 5 and sys.argv[5] else ""
    sbv = sys.argv[6] if len(sys.argv) > 6 and sys.argv[6] else ""

    if not os.path.isdir(tree):
        print("FAIL: tree %s not present" % tree); sys.exit(1)
    if not os.path.exists(tree + TREE_TMP):
        print("FAIL: %s%s not deployed (tree's /tmp)" % (tree, TREE_TMP)); sys.exit(1)
    if not dbus_addr:
        dbus_addr = find_dbus()
    if not dbus_addr:
        print("FAIL: no DBUS_SESSION_BUS_ADDRESS (sugar-session not running?)"); sys.exit(1)
    if not sv:
        sv = sugar_version(tree)
    if not sbv:
        sbv = bundle_version(tree, bundle)
    py = tree_python(tree)
    if not py:
        print("FAIL: no python interpreter in tree"); sys.exit(1)
    uid, gid = read_passwd_uid(tree)

    print("== A-10 launcher cost: %d runs of %s" % (runs, bundle))
    print("== context: date=%s tree=%s py=%s uid=%d dbus=%.30s sv=%s sbv=%s"
          % (time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), tree, py, uid,
             dbus_addr, sv, sbv))
    rc_md5 = subprocess.call(["md5sum", tree + TREE_TMP])
    print("(timed-copy md5 above; installed launcher untouched)")

    # wrapper: identical injection to sl_measure.py + A10T WRAP before execve
    launch_py = (
        "import os,sys,time\n"
        "os.setgid(%d); os.setuid(%d)\n"
        "os.chdir('/')\n"
        "env = dict(os.environ)\n"
        "env['DISPLAY']=':0'\n"
        "env['DBUS_SESSION_BUS_ADDRESS']=sys.argv[1]\n"
        "env['HOME']='/home/olpc'; env['USER']='olpc'\n"
        "env['SUGAR_VERSION']=sys.argv[3]; env['SUGAR_BUNDLE_ID']=sys.argv[2]\n"
        "env['SUGAR_BUNDLE_VERSION']=sys.argv[4]\n"
        "sys.stderr.write('A10T WRAP %%.6f\\n' %% time.time()); sys.stderr.flush()\n"
        "os.execve('%s', ['sugar-launch', sys.argv[2]], env)\n" % (gid, uid, TREE_TMP))

    results = []
    ok = True
    for i in range(1, runs + 1):
        pre = activity_pids(bundle)
        if pre:
            print("FAIL run %d: activity already running pids=%s -- stop it first" % (i, pre))
            sys.exit(1)
        out_path = "/root/sl-cost-run%d.out" % i
        t0 = time.time()
        with open(out_path, "w") as fo:
            proc = subprocess.Popen(["chroot", tree, py, "-c", launch_py,
                                     dbus_addr, bundle, sv, sbv],
                                    stdout=fo, stderr=subprocess.STDOUT,
                                    stdin=open("/dev/null", "r"))
        print("-- run %d: t0=%.3f pid=%d" % (i, t0, proc.pid))
        # wait for the EXECV marker (the handoff) up to 120 s
        ts = {}
        deadline = time.time() + 120
        while time.time() < deadline:
            ts = parse_a10t(out_path)
            if "EXECV" in ts:
                break
            time.sleep(0.3)
        if "EXECV" not in ts:
            print("FAIL run %d: no EXECV within 120 s; captured:" % i)
            sys.stdout.write(open(out_path).read())
            ok = False
            break
        # let the activity window come up (5b worst case ~23 s from launch),
        # then stop it cleanly; verify the process is gone
        time.sleep(22)
        st = subprocess.Popen(["python", "/root/sl_stop.py", bundle, "30"],
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        st_out = st.communicate()[0].decode("utf-8", "replace").strip()
        print("-- run %d: sl_stop: %s (rc=%d)" % (i, st_out.replace("\n", " | "), st.returncode))
        if st.returncode != 0:
            pids = activity_pids(bundle)
            for p in pids:
                try:
                    os.kill(p, 15)
                except OSError:
                    pass
            time.sleep(5)
            for p in activity_pids(bundle):
                try:
                    os.kill(p, 9)
                except OSError:
                    pass
            time.sleep(2)
        left = activity_pids(bundle)
        if left:
            print("FAIL run %d: activity survived stop, pids=%s" % (i, left))
            ok = False
            break
        print("-- run %d: stopped clean" % i)
        results.append((i, t0, ts))
        time.sleep(5)

    print("== RESULTS")
    hdr = ("run  t0        harness(WRAP-t0)  interp(START-WRAP)  imports  bus  "
           "GetBundlePath  cmd  script(START-EXECV)  LAUNCHER(EXECV-WRAP)  e2e(t0-EXECV)")
    print(hdr)
    totals = []
    for i, t0, ts in results:
        w = ts.get("WRAP"); s = ts.get("START"); im = ts.get("IMPORTS")
        b = ts.get("BUS"); bu = ts.get("BUNDLE"); c = ts.get("CMD"); e = ts["EXECV"]
        totals.append(e - w)
        print("%d  %.3f  %+.3f  %+.3f  %+.3f  %+.3f  %+.3f  %+.3f  %+.3f  %+.3f  %+.3f"
              % (i, t0, w - t0, s - w, im - s, b - im, bu - b, c - bu,
                 e - s, e - w, e - t0))
    if totals:
        ts_sorted = sorted(totals)
        med = ts_sorted[len(ts_sorted) // 2] if len(ts_sorted) % 2 else \
            (ts_sorted[len(ts_sorted) // 2 - 1] + ts_sorted[len(ts_sorted) // 2]) / 2.0
        print("== launcher own cost EXECV-WRAP: min=%.3f median=%.3f max=%.3f (n=%d)"
              % (min(totals), med, max(totals), len(totals)))
    print("== DONE rc=%s" % ("0" if ok else "2"))
    sys.exit(0 if ok else 2)


main()