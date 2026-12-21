#!/usr/bin/env python3
"""home-fair-test.py — D80: the non-destructive /home half of the A2-vs-Ultra fair test.

Companion plan: docs/SDBENCH.md "Fair test plan (D80)". This script ONLY creates
and removes ordinary files inside its own working directory — no raw device
access, no mkfs, no remount, nothing outside the directory (contrast with
sdbench.py, which destroys a whole card and is the owner's to run).

Three measurements, each timed with time.monotonic_ns:
  1. small_synced_writes — N x 4 KiB appends each followed by fsync: the cost
     of a Journal/datastore commit on this filesystem (one number per write:
     p50/p95/max).
  2. small_file_create   — N x ~2 KiB files (pyc-sized) created closed-without-
     fsync, then one cold stat walk over all of them: import-like traffic.
  3. journal_save_timing — M simulated Journal saves: payload to a temp file,
     fsync, rename over the target, fsync of the directory (the atomic-save
     pattern Sugar's Journal uses), one number per save.

Environment recorded for the record: kernel, python, the card's sysfs identity
(name/cid/scr/ssr when the device is an mmcblk), the filesystem and mount
options of the working directory, and the block device's scheduler/readahead
when discoverable.

Usage (python3, stdlib only; no root needed — run as the user who owns /home):
  python3 home-fair-test.py                          # /home/fairtest-<epoch>, defaults
  python3 home-fair-test.py --dir /home/fairtest-x --small-writes 100 --files 250 \
          --journal-saves 10 --keep                  # smaller run, keep the dir

Results also go to <dir>/fairtest-results.txt (key=value, sdbench-compare style).
The working directory is removed at the end unless --keep (removal touches only
paths this script created under --dir).
"""

import argparse
import os
import shutil
import sys
import time

BLOCK = 4096
FILE_KB = 2          # ~pyc-sized payloads for the create test
JOURNAL_KB = 64      # payload for one simulated Journal save


def readfile(p):
    try:
        with open(p) as f:
            return f.read().strip()
    except OSError:
        return ""


def pct(sorted_ns, q):
    if not sorted_ns:
        return 0
    i = min(len(sorted_ns) - 1, int(q * len(sorted_ns)))
    return sorted_ns[i] / 1e6


def summarize(samples_ms):
    s = sorted(samples_ms)
    return {"n": len(s), "mean": sum(s) / len(s), "p50": pct([x * 1e6 for x in s], 0.50),
            "p95": pct([x * 1e6 for x in s], 0.95), "max": s[-1]}


def fmt_sum(name, d):
    return ("%s: n=%d mean=%.2f ms p50=%.2f p95=%.2f max=%.2f"
            % (name, d["n"], d["mean"], d["p50"], d["p95"], d["max"]))


def env_record(workdir):
    out = []
    out.append("date_utc=" + time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()))
    out.append("uname=" + " ".join(os.uname()))
    out.append("python=" + sys.version.split()[0])
    out.append("workdir=" + workdir)
    # filesystem + mount options of the workdir
    st = os.stat(workdir)
    mnt = readfile("/proc/mounts")
    fs_line = ""
    best = ""
    for line in mnt.splitlines():
        parts = line.split()
        if len(parts) >= 2 and workdir.startswith(parts[1]) and len(parts[1]) > len(best):
            best, fs_line = parts[1], line
    if fs_line:
        f = fs_line.split()
        out.append("fs_device=" + f[0])
        out.append("fs_type=" + f[2])
        out.append("fs_options=" + f[3])
        dev = os.path.basename(f[0])
        # block-device queue facts when the device is visible under /sys/block
        for cand in (dev, dev.strip("0123456789")):
            q = "/sys/block/%s/queue" % cand
            if os.path.isdir(q):
                out.append("scheduler=" + readfile(q + "/scheduler"))
                out.append("read_ahead_kb=" + readfile(q + "/read_ahead_kb"))
                break
    # card identity when we're on an mmcblk
    dev = ""
    for line in mnt.splitlines():
        parts = line.split()
        if len(parts) >= 2 and parts[0].startswith("/dev/mmcblk") and workdir.startswith(parts[1]):
            dev = os.path.basename(parts[0])
            break
    if dev:
        d = "/sys/block/%s/device" % dev
        for k in ("name", "manfid", "oemid", "cid", "scr", "ssr"):
            v = readfile(os.path.join(d, k))
            if v:
                out.append("card_%s=%s" % (k, v))
    return out


def t_small_synced_writes(path, n):
    samples = []
    with open(path, "wb") as f:
        payload = b"\xa5" * BLOCK
        for i in range(n):
            t0 = time.monotonic_ns()
            f.write(payload)
            f.flush()
            os.fsync(f.fileno())
            samples.append((time.monotonic_ns() - t0) / 1e6)
    return summarize(samples)


def t_small_file_create(workdir, n):
    sub = os.path.join(workdir, "files")
    os.mkdir(sub)
    payload = b"\x5a" * (FILE_KB * 1024)
    samples = []
    for i in range(n):
        p = os.path.join(sub, "f%05d.bin" % i)
        t0 = time.monotonic_ns()
        with open(p, "wb") as f:
            f.write(payload)
        samples.append((time.monotonic_ns() - t0) / 1e6)
    create = summarize(samples)
    # cold stat walk over everything just written (page cache holds the dirs'
    # entries only insofar as the kernel keeps them; this is the same shape
    # sdbench's files_stat_cold measures, at file level)
    names = sorted(os.listdir(sub))
    t0 = time.monotonic_ns()
    for nm in names:
        os.stat(os.path.join(sub, nm))
    walk_ms = (time.monotonic_ns() - t0) / 1e6
    return create, walk_ms, len(names)


def t_journal_save(workdir, m):
    target = os.path.join(workdir, "journal-target.bin")
    payload = b"\x3c" * (JOURNAL_KB * 1024)
    samples = []
    for i in range(m):
        tmp = os.path.join(workdir, "journal-tmp-%d.bin" % i)
        t0 = time.monotonic_ns()
        with open(tmp, "wb") as f:
            f.write(payload)
            f.flush()
            os.fsync(f.fileno())
        os.rename(tmp, target)
        dfd = os.open(workdir, os.O_RDONLY)
        try:
            os.fsync(dfd)
        finally:
            os.close(dfd)
        samples.append((time.monotonic_ns() - t0) / 1e6)
    return summarize(samples)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--dir", default="", help="working directory (default /home/fairtest-<epoch>)")
    ap.add_argument("--small-writes", type=int, default=200)
    ap.add_argument("--files", type=int, default=500)
    ap.add_argument("--journal-saves", type=int, default=20)
    ap.add_argument("--keep", action="store_true", help="keep the working directory")
    a = ap.parse_args()

    workdir = a.dir or os.path.join("/home", "fairtest-%d" % int(time.time()))
    workdir = os.path.abspath(workdir)
    if os.path.exists(workdir):
        if os.listdir(workdir):
            print("refusing: %s exists and is not empty (pick another --dir)" % workdir,
                  file=sys.stderr)
            return 2
    else:
        os.makedirs(workdir)
    print("working directory:", workdir)

    env = env_record(workdir)
    res = []

    print("\n[1/3] small synced writes (%d x 4 KiB append+fsync) ..." % a.small_writes)
    sw = t_small_synced_writes(os.path.join(workdir, "synced-writes.bin"), a.small_writes)
    print("     " + fmt_sum("small_synced_writes", sw))
    res += ["small_synced_writes_n=%d" % sw["n"],
            "small_synced_writes_mean_ms=%.3f" % sw["mean"],
            "small_synced_writes_p50_ms=%.3f" % sw["p50"],
            "small_synced_writes_p95_ms=%.3f" % sw["p95"],
            "small_synced_writes_max_ms=%.3f" % sw["max"]]

    print("[2/3] small file create (%d x %d KiB) + cold stat walk ..." % (a.files, FILE_KB))
    fc, walk_ms, nfiles = t_small_file_create(workdir, a.files)
    print("     " + fmt_sum("small_file_create", fc))
    print("     stat walk: %d files in %.1f ms (%.0f files/s)"
          % (nfiles, walk_ms, nfiles / (walk_ms / 1000) if walk_ms else 0))
    res += ["small_file_create_n=%d" % fc["n"],
            "small_file_create_mean_ms=%.3f" % fc["mean"],
            "small_file_create_p50_ms=%.3f" % fc["p50"],
            "small_file_create_p95_ms=%.3f" % fc["p95"],
            "small_file_create_max_ms=%.3f" % fc["max"],
            "files_stat_walk_ms=%.1f" % walk_ms,
            "files_stat_walk_iops=%.0f" % (nfiles / (walk_ms / 1000) if walk_ms else 0)]

    print("[3/3] journal saves (%d x %d KiB write+fsync+rename+dirfsync) ..."
          % (a.journal_saves, JOURNAL_KB))
    js = t_journal_save(workdir, a.journal_saves)
    print("     " + fmt_sum("journal_save", js))
    res += ["journal_save_n=%d" % js["n"],
            "journal_save_mean_ms=%.3f" % js["mean"],
            "journal_save_p50_ms=%.3f" % js["p50"],
            "journal_save_p95_ms=%.3f" % js["p95"],
            "journal_save_max_ms=%.3f" % js["max"]]

    with open(os.path.join(workdir, "fairtest-results.txt"), "w") as f:
        f.write("\n".join(env + res) + "\n")

    if a.keep:
        print("\nkept:", workdir)
    else:
        shutil.rmtree(workdir)
        print("\nremoved working directory (only paths this run created):", workdir)
    print("results recorded in fairtest-results.txt (inside the dir; re-run with "
          "--keep to retain it)")
    return 0


if __name__ == "__main__":
    sys.exit(main())