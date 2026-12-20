#!/usr/bin/env python
# SPDX-License-Identifier: GPL-2.0-or-later
#
# sdbench.py: profile an SD card in whatever reader it sits in.
#
#   sudo python3 tools/sdbench.py /dev/mmcblk0 --destroy mmcblk0          (smarty, any modern Linux)
#   su -c 'python sdbench.py /dev/mmcblk0 --destroy mmcblk0'              (a stock OLPC XO, Python 2.5+)
#
# THIS ERASES THE WHOLE CARD. It writes a fixed test pattern over the same span on every card and then
# puts a fresh ext2 filesystem on it, so every card starts from the same state (apples to apples).
# It refuses partitions, mounted devices, the root disk, swap, non-removable disks and odd sizes, and it
# asks you to type the device name before writing anything.
#
# What it measures (each read test starts with the page cache dropped):
#   seq_write     sequential 1 MiB writes over the test span, fsync'd (this is also the "format")
#   seq_read      sequential reads at 1 MiB, 64 KiB and 4 KiB blocks
#   rand_read     random 4 KiB and 64 KiB reads inside the span (readahead off), latency percentiles
#   rand_write    random 4 KiB writes, each fsync'd (what a journal commit costs)
#   hot_read      the same 4 KiB block read from cache: the syscall + interpreter floor per I/O
#   files         ext2 on the card: write N small files (sizes like .pyc files), then cold reads in
#                 random order and a cold stat walk (what Python imports do)
# For every test: wall time, this process's CPU (user+sys), and system-wide busy and iowait from
# /proc/stat, so CPU per MB and CPU per I/O can be compared between a fast PC and a 433 MHz XO-1.
#
# Deliberately portable: Python 2.5 to 3.x, standard library only, no fio, no O_DIRECT (buffered reads
# with the cache dropped and readahead set to 0 for random tests behave the same on old and new kernels).
# Output: a directory with results.txt (key=value), env.txt and summary.md.

import os, sys, time, random, stat, optparse, tempfile

MiB = 1024 * 1024
KiB = 1024
SPAN_START = 16 * MiB          # same place on every card, past the usual partition-table area
NO_DROP = False                # --test-no-drop: only for testing the script where /proc/sys is read-only


def out(msg):
    sys.stdout.write(msg + "\n")
    sys.stdout.flush()


def die(msg):
    sys.stderr.write("sdbench: " + msg + "\n")
    sys.exit(2)


def readfile(path, default=""):
    try:
        f = open(path)
        try:
            return f.read().strip()
        finally:
            f.close()
    except (IOError, OSError):
        return default


def writefile(path, text):
    f = open(path, "w")
    try:
        f.write(text)
    finally:
        f.close()


def run(cmd):
    p = os.popen(cmd + " 2>&1")
    try:
        return p.read()
    finally:
        p.close()


# ---------------------------------------------------------------- CPU accounting

def proc_stat():
    # cpu  user nice system idle iowait irq softirq ... in USER_HZ ticks
    for line in readfile("/proc/stat").split("\n"):
        if line.startswith("cpu "):
            v = [int(x) for x in line.split()[1:]]
            while len(v) < 7:
                v.append(0)
            return v
    return [0] * 7


def hz():
    try:
        return float(os.sysconf("SC_CLK_TCK"))
    except (ValueError, OSError, AttributeError):
        return 100.0


class Meter(object):
    def __init__(self):
        self.t0 = time.time()
        self.p0 = os.times()
        self.s0 = proc_stat()

    def stop(self):
        t1 = time.time()
        p1 = os.times()
        s1 = proc_stat()
        h = hz()
        d = [b - a for a, b in zip(self.s0, s1)]
        return {
            "wall_s": t1 - self.t0,
            "proc_cpu_s": (p1[0] - self.p0[0]) + (p1[1] - self.p0[1]),
            "proc_sys_s": p1[1] - self.p0[1],
            # busy = user + nice + system + irq + softirq, summed over all cores
            "sys_busy_core_s": (d[0] + d[1] + d[2] + d[5] + d[6]) / h,
            "sys_irq_s": (d[5] + d[6]) / h,
            "sys_iowait_core_s": d[4] / h,
        }


# ---------------------------------------------------------------- device safety

def devinfo(dev):
    st = os.stat(dev)
    if not stat.S_ISBLK(st.st_mode):
        die("%s is not a block device" % dev)
    name = os.path.basename(os.path.realpath(dev))
    sysd = "/sys/block/" + name
    if not os.path.isdir(sysd):
        die("%s is not a whole disk (no %s): give the disk, not a partition" % (dev, sysd))
    size = int(readfile(sysd + "/size", "0")) * 512
    parts = []
    for e in os.listdir(sysd):
        if e.startswith(name) and os.path.isfile(sysd + "/" + e + "/dev"):
            parts.append(e)
    return name, sysd, size, parts, st.st_rdev


def safety(dev, opts):
    name, sysd, size, parts, rdev = devinfo(dev)
    removable = readfile(sysd + "/removable", "0") == "1"
    is_mmc = name.startswith("mmcblk")
    is_loop = name.startswith("loop")
    if is_loop and not opts.allow_loop:
        die("%s is a loop device; use --allow-loop only for testing the script" % name)
    if not (removable or is_mmc or is_loop):
        die("%s is not removable and not an mmc card; refusing" % name)
    if not (1024 * MiB <= size <= 512 * 1024 * MiB):
        die("%s is %.1f GiB; expected an SD card between 1 and 512 GiB" % (name, size / float(1024 * MiB)))
    names = [name] + parts
    for line in readfile("/proc/mounts").split("\n") + readfile("/proc/swaps").split("\n"):
        f = line.split()
        if f and os.path.basename(f[0]) in names:
            die("%s is in use (%s); unmount it first" % (f[0], line.strip()))
    rootdev = os.stat("/").st_dev
    for n in names:
        mm = readfile("/sys/class/block/%s/dev" % n)
        if mm and mm == "%d:%d" % (os.major(rootdev), os.minor(rootdev)):
            die("%s holds the root filesystem; refusing" % n)
    if opts.destroy != name:
        die("this erases %s; repeat its name: --destroy %s" % (name, name))
    span = min(opts.span_mib * MiB, size - SPAN_START - 64 * MiB)
    span -= span % MiB
    if span < 128 * MiB:
        die("card too small for the test span")
    return name, sysd, size, span


def confirm(name, sysd, size, opts):
    model = readfile(sysd + "/device/name") or readfile(sysd + "/device/model") or "?"
    out("")
    out("  Device : /dev/%s" % name)
    out("  Card   : %s   %.1f GiB" % (model, size / float(1024 * MiB)))
    out("  EVERYTHING ON THIS CARD WILL BE ERASED.")
    if opts.yes:
        return
    sys.stdout.write("  Type the device name (%s) to continue: " % name)
    sys.stdout.flush()
    if sys.stdin.readline().strip() != name:
        die("not confirmed; nothing written")


# ---------------------------------------------------------------- helpers

def drop_caches(fd=None):
    if fd is not None:
        os.fsync(fd)
    os.system("sync")
    if NO_DROP:
        return
    try:
        writefile("/proc/sys/vm/drop_caches", "3")
    except (IOError, OSError):
        die("cannot drop the page cache: run as root")


def set_readahead(sysd, kb):
    try:
        old = readfile(sysd + "/queue/read_ahead_kb")
        writefile(sysd + "/queue/read_ahead_kb", str(kb))
        return old
    except (IOError, OSError):
        return None


def pct(sorted_vals, p):
    if not sorted_vals:
        return 0.0
    i = int(round((p / 100.0) * (len(sorted_vals) - 1)))
    return sorted_vals[i]


def lat_stats(prefix, lats, res):
    lats.sort()
    n = len(lats)
    res[prefix + "_ops"] = n
    res[prefix + "_lat_mean_ms"] = 1000.0 * sum(lats) / max(n, 1)
    for p in (50, 90, 99):
        res[prefix + "_lat_p%d_ms" % p] = 1000.0 * pct(lats, p)
    res[prefix + "_lat_max_ms"] = 1000.0 * (lats[-1] if lats else 0.0)


def cpu_stats(prefix, m, res, mb=None, ops=None):
    for k, v in m.items():
        res[prefix + "_" + k] = v
    if mb:
        res[prefix + "_MBps"] = mb / max(m["wall_s"], 1e-9)
        res[prefix + "_proc_cpu_ms_per_MB"] = 1000.0 * m["proc_cpu_s"] / mb
        res[prefix + "_busy_cpu_ms_per_MB"] = 1000.0 * m["sys_busy_core_s"] / mb
    if ops:
        res[prefix + "_iops"] = ops / max(m["wall_s"], 1e-9)
        res[prefix + "_proc_cpu_us_per_io"] = 1e6 * m["proc_cpu_s"] / ops
        res[prefix + "_busy_cpu_us_per_io"] = 1e6 * m["sys_busy_core_s"] / ops


# ---------------------------------------------------------------- tests

def t_seq_write(dev, span, res, opts):
    out("seq_write: %d MiB pattern at offset %d MiB (this is the format) ..." % (span // MiB, SPAN_START // MiB))
    block = os.urandom(MiB)
    fd = os.open(dev, os.O_RDWR)
    try:
        # Zero everything before the span first (untimed): wipes the old partition table, so no card keeps
        # stale partitions and every card starts from the same state.
        zero = "\0" * MiB
        if not isinstance(zero, type(block)):
            zero = zero.encode("ascii")
        os.lseek(fd, 0, 0)
        for i in range(SPAN_START // MiB):
            os.write(fd, zero)
        os.fsync(fd)
        os.lseek(fd, SPAN_START, 0)
        m = Meter()
        done = 0
        while done < span:
            os.write(fd, block)
            done += MiB
        os.fsync(fd)
        r = m.stop()
    finally:
        os.close(fd)
    cpu_stats("seq_write", r, res, mb=span / float(MiB))
    out("  %.2f MB/s" % res["seq_write_MBps"])


def t_seq_read(dev, span, bs, limit_s, res, label):
    drop_caches()
    fd = os.open(dev, os.O_RDONLY)
    try:
        os.lseek(fd, SPAN_START, 0)
        m = Meter()
        done = 0
        t_end = time.time() + limit_s
        while done < span:
            got = os.read(fd, bs)
            if not got:
                break
            done += len(got)
            if (done % (4 * MiB)) == 0 and time.time() > t_end:
                break
        r = m.stop()
    finally:
        os.close(fd)
    cpu_stats(label, r, res, mb=done / float(MiB), ops=done // bs)
    res[label + "_bytes"] = done
    out("%s: %.2f MB/s over %d MiB" % (label, res[label + "_MBps"], done // MiB))


def t_rand_read(dev, sysd, span, bs, limit_s, max_ops, res, label, seed):
    drop_caches()
    # Readahead off. Note: with readahead 0 a buffered 64 KiB read goes out as 16 separate 4 KiB page reads, so
    # rand_read_64k measures a 16-page random cluster, not one 64 KiB request (kept as is so runs stay comparable).
    old = set_readahead(sysd, 0)
    rnd = random.Random(seed)
    nblk = span // bs
    lats = []
    fd = os.open(dev, os.O_RDONLY)
    try:
        m = Meter()
        t_end = time.time() + limit_s
        while len(lats) < max_ops:
            off = SPAN_START + rnd.randrange(nblk) * bs
            t0 = time.time()
            os.lseek(fd, off, 0)
            os.read(fd, bs)
            lats.append(time.time() - t0)
            if time.time() > t_end and len(lats) >= 200:
                break
        r = m.stop()
    finally:
        os.close(fd)
        if old is not None:
            set_readahead(sysd, old)
    cpu_stats(label, r, res, mb=len(lats) * bs / float(MiB), ops=len(lats))
    lat_stats(label, lats, res)
    out("%s: %.0f IOPS, p50 %.2f ms, p99 %.2f ms" % (LABELS.get(label, label), res[label + "_iops"],
        res[label + "_lat_p50_ms"], res[label + "_lat_p99_ms"]))


def t_hot_read(dev, res):
    fd = os.open(dev, os.O_RDONLY)
    try:
        os.lseek(fd, SPAN_START, 0)
        os.read(fd, 4 * KiB)
        n = 5000
        m = Meter()
        i = 0
        while i < n:
            os.lseek(fd, SPAN_START, 0)
            os.read(fd, 4 * KiB)
            i += 1
        r = m.stop()
    finally:
        os.close(fd)
    res["hot_read_4k_us_per_io"] = 1e6 * r["wall_s"] / n
    res["hot_read_4k_proc_cpu_us_per_io"] = 1e6 * r["proc_cpu_s"] / n
    out("hot_read_4k: %.1f us per cached read (syscall + interpreter floor)" % res["hot_read_4k_us_per_io"])


def t_rand_write(dev, span, n, limit_s, res, seed):
    rnd = random.Random(seed)
    block = os.urandom(4 * KiB)
    nblk = span // (4 * KiB)
    lats = []
    fd = os.open(dev, os.O_RDWR)
    try:
        m = Meter()
        t_end = time.time() + limit_s
        while len(lats) < n:
            off = SPAN_START + rnd.randrange(nblk) * 4 * KiB
            t0 = time.time()
            os.lseek(fd, off, 0)
            os.write(fd, block)
            os.fsync(fd)
            lats.append(time.time() - t0)
            if time.time() > t_end and len(lats) >= 50:
                break
        r = m.stop()
    finally:
        os.close(fd)
    cpu_stats("rand_write_4k_sync", r, res, mb=len(lats) * 4 * KiB / float(MiB), ops=len(lats))
    lat_stats("rand_write_4k_sync", lats, res)
    out("rand_write_4k_sync: %.0f IOPS, p50 %.2f ms, p99 %.2f ms" % (res["rand_write_4k_sync_iops"],
        res["rand_write_4k_sync_lat_p50_ms"], res["rand_write_4k_sync_lat_p99_ms"]))


def t_files(dev, nfiles, res, seed):
    mk = None
    for c in ("mkfs.ext2", "mke2fs", "/sbin/mkfs.ext2", "/sbin/mke2fs", "/usr/sbin/mkfs.ext2"):
        if run("command -v %s" % c).strip() or os.path.exists(c):
            mk = c
            break
    if not mk:
        out("files: skipped (no mkfs.ext2/mke2fs)")
        res["files_skipped"] = 1
        return
    out("files: ext2 on the whole card, %d files ..." % nfiles)
    o = run("%s -F -q -b 4096 -L sdbench %s" % (mk, dev))
    mnt = tempfile.mkdtemp(prefix="sdbench-")
    if os.system("mount -t ext2 %s %s" % (dev, mnt)) != 0:
        out("files: skipped (mount failed) " + o.strip())
        res["files_skipped"] = 1
        os.rmdir(mnt)
        return
    try:
        rnd = random.Random(seed)
        # .pyc-like sizes: mostly 1-16 KiB, some up to 64 KiB
        sizes = []
        for i in range(nfiles):
            r = rnd.random()
            if r < 0.6:
                sizes.append(rnd.randrange(1, 8) * KiB)
            elif r < 0.9:
                sizes.append(rnd.randrange(8, 24) * KiB)
            else:
                sizes.append(rnd.randrange(24, 64) * KiB)
        payload = os.urandom(64 * KiB)
        paths = []
        m = Meter()
        for i in range(nfiles):
            d = os.path.join(mnt, "d%02d" % (i % 40))
            if not os.path.isdir(d):
                os.mkdir(d)
            p = os.path.join(d, "f%05d.pyc" % i)
            fd = os.open(p, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 420)
            os.write(fd, payload[:sizes[i]])
            os.close(fd)
            paths.append(p)
        os.system("sync")
        r = m.stop()
        total_mb = sum(sizes) / float(MiB)
        cpu_stats("files_write", r, res, mb=total_mb, ops=nfiles)
        res["files_n"] = nfiles
        res["files_total_MiB"] = total_mb
        out("  write: %.0f files/s" % res["files_write_iops"])

        drop_caches()
        m = Meter()
        for d in sorted(os.listdir(mnt)):
            dp = os.path.join(mnt, d)
            if os.path.isdir(dp):
                for f in os.listdir(dp):
                    os.stat(os.path.join(dp, f))
        r = m.stop()
        cpu_stats("files_stat_cold", r, res, ops=nfiles)
        out("  cold stat walk: %.0f files/s" % res["files_stat_cold_iops"])

        drop_caches()
        order = list(paths)
        rnd.shuffle(order)
        lats = []
        m = Meter()
        for p in order:
            t0 = time.time()
            fd = os.open(p, os.O_RDONLY)
            while os.read(fd, 64 * KiB):
                pass
            os.close(fd)
            lats.append(time.time() - t0)
        r = m.stop()
        cpu_stats("files_read_cold", r, res, mb=total_mb, ops=nfiles)
        lat_stats("files_read_cold", lats, res)
        out("  cold read, random order: %.0f files/s, %.2f MB/s" % (res["files_read_cold_iops"],
            res["files_read_cold_MBps"]))
    finally:
        os.system("sync")
        os.system("umount %s" % mnt)
        try:
            os.rmdir(mnt)
        except OSError:
            pass


# ---------------------------------------------------------------- environment

def environment(name, sysd):
    env = []
    env.append("date_utc=" + time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()))
    env.append("uname=" + " ".join(os.uname()))
    env.append("python=" + sys.version.split()[0])
    model, mhz, cores = "?", "?", 0
    for line in readfile("/proc/cpuinfo").split("\n"):
        k = line.split(":")[0].strip()
        if k == "model name" and model == "?":
            model = line.split(":", 1)[1].strip()
        if k == "cpu MHz" and mhz == "?":
            mhz = line.split(":", 1)[1].strip()
        if k == "processor":
            cores += 1
    env.append("cpu_model=" + model)
    env.append("cpu_mhz=" + mhz)
    env.append("cpu_cores=%d" % cores)
    env.append("mem_kb=" + (readfile("/proc/meminfo").split("\n")[0].split()[1:2] or ["?"])[0])
    env.append("device=" + name)
    for f in ("name", "manfid", "oemid", "date", "type", "hwrev", "fwrev", "cid", "csd", "scr", "ssr",
              "preferred_erase_size", "erase_size"):
        v = readfile(sysd + "/device/" + f)
        if v:
            env.append("card_" + f + "=" + v)
    for f in ("vendor", "model", "rev"):
        v = readfile(sysd + "/device/" + f)
        if v:
            env.append("usb_reader_" + f + "=" + v)
    env.append("scheduler=" + readfile(sysd + "/queue/scheduler"))
    env.append("read_ahead_kb=" + readfile(sysd + "/queue/read_ahead_kb"))
    env.append("max_sectors_kb=" + readfile(sysd + "/queue/max_sectors_kb"))
    if name.startswith("mmcblk"):
        host = name[len("mmcblk"):]
        ios = readfile("/sys/kernel/debug/mmc%s/ios" % host)
        if ios:
            env.append("mmc_ios=" + ios.replace("\n", " | "))
    lines = [l for l in run("dmesg").split("\n")
             if ("mmc" in l or "sdhci" in l or "SDHCI" in l or name in l)]
    env.append("dmesg_mmc=" + " | ".join(lines[-25:]))
    return env


# ---------------------------------------------------------------- main

def main():
    op = optparse.OptionParser(usage="%prog DEVICE --destroy NAME [options]")
    op.add_option("--destroy", default="", help="the device's name again (e.g. mmcblk0): required")
    op.add_option("--yes", action="store_true", default=False, help="skip the typed confirmation")
    op.add_option("--span-mib", type="int", default=1024, help="test span in MiB (default 1024)")
    op.add_option("--seconds", type="int", default=20, help="time limit per random/partial test (default 20)")
    op.add_option("--files", type="int", default=2000, help="small files for the ext2 test (default 2000)")
    op.add_option("--label", default="", help="a name for this card in the results (e.g. sandisk-ultra-32-a1)")
    op.add_option("--out", default="", help="results directory (default ./sdbench-<host>-<label>-<time>)")
    op.add_option("--seed", type="int", default=20261220)
    op.add_option("--allow-loop", action="store_true", default=False, help=optparse.SUPPRESS_HELP)
    op.add_option("--test-no-drop", action="store_true", default=False, help=optparse.SUPPRESS_HELP)
    opts, args = op.parse_args()
    global NO_DROP
    NO_DROP = opts.test_no_drop
    if len(args) != 1:
        op.error("give exactly one device, e.g. /dev/mmcblk0")
    if os.geteuid() != 0:
        die("run as root")
    dev = args[0]
    name, sysd, size, span = safety(dev, opts)
    confirm(name, sysd, size, opts)

    host = os.uname()[1].split(".")[0]
    label = opts.label or readfile(sysd + "/device/name") or name
    label = "".join([c for c in label if c.isalnum() or c in "-_."]) or name
    outdir = opts.out or "sdbench-%s-%s-%s" % (host, label, time.strftime("%Y%m%dT%H%M%SZ", time.gmtime()))
    os.makedirs(outdir)

    res = {"label": label, "span_MiB": span // MiB, "span_start_MiB": SPAN_START // MiB}
    env = environment(name, sysd)
    writefile(os.path.join(outdir, "env.txt"), "\n".join(env) + "\n")
    out("results -> %s" % outdir)

    ok = False
    try:
        t_seq_write(dev, span, res, opts)
        t_seq_read(dev, span, MiB, 10 * opts.seconds, res, "seq_read_1M")
        t_seq_read(dev, span, 64 * KiB, opts.seconds, res, "seq_read_64k")
        t_seq_read(dev, span, 4 * KiB, opts.seconds, res, "seq_read_4k")
        t_rand_read(dev, sysd, span, 4 * KiB, opts.seconds, 50000, res, "rand_read_4k", opts.seed)
        t_rand_read(dev, sysd, span, 64 * KiB, opts.seconds, 20000, res, "rand_read_64k", opts.seed + 1)
        t_hot_read(dev, res)
        t_rand_write(dev, span, 2000, opts.seconds, res, opts.seed + 2)
        t_files(dev, opts.files, res, opts.seed + 3)
        ok = True
    finally:
        keys = sorted(res.keys())
        lines = []
        for k in keys:
            v = res[k]
            if isinstance(v, float):
                v = "%.4f" % v
            lines.append("%s=%s" % (k, v))
        lines.append("complete=%s" % (ok and "yes" or "no"))
        writefile(os.path.join(outdir, "results.txt"), "\n".join(lines) + "\n")
        writefile(os.path.join(outdir, "summary.md"), summary(res, env, ok))
        out("wrote %s/results.txt and summary.md" % outdir)


LABELS = {"rand_read_64k": "rand_read_64k (16 x 4K pages, no readahead)"}


def summary(res, env, ok):
    def g(k, fmt="%.2f"):
        if k in res:
            return fmt % res[k]
        return "-"
    e = dict([l.split("=", 1) for l in env if "=" in l])
    s = []
    s.append("# sdbench: %s on %s" % (res.get("label", "?"), e.get("uname", "?").split()[1]))
    s.append("")
    s.append("CPU %s (%s MHz, %s cores), Python %s, kernel %s. Card %s %s. Complete: %s." % (
        e.get("cpu_model", "?"), e.get("cpu_mhz", "?"), e.get("cpu_cores", "?"), e.get("python", "?"),
        e.get("uname", "? ? ?").split()[2], e.get("card_name", e.get("usb_reader_model", "?")),
        e.get("card_date", ""), ok and "yes" or "NO"))
    s.append("")
    s.append("| test | MB/s | IOPS | p50 ms | p99 ms | max ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |")
    s.append("|---|---|---|---|---|---|---|---|---|")
    for t in ("seq_write", "seq_read_1M", "seq_read_64k", "seq_read_4k", "rand_read_4k", "rand_read_64k",
              "rand_write_4k_sync", "files_write", "files_stat_cold", "files_read_cold"):
        if t + "_wall_s" not in res:
            continue
        s.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % (LABELS.get(t, t), g(t + "_MBps"), g(t + "_iops", "%.0f"),
                 g(t + "_lat_p50_ms"), g(t + "_lat_p99_ms"), g(t + "_lat_max_ms", "%.1f"),
                 g(t + "_proc_cpu_ms_per_MB", "%.1f"),
                 g(t + "_proc_cpu_us_per_io", "%.0f"), g(t + "_busy_cpu_us_per_io", "%.0f")))
    s.append("")
    s.append("Cached 4 KiB read (syscall + interpreter floor): %s us." % g("hot_read_4k_us_per_io", "%.1f"))
    s.append("Bus mode: see mmc_ios / dmesg_mmc in env.txt.")
    s.append("Sequential reads go through the page cache with readahead, so seq_read_4k measures syscall cost, not 4 KiB card commands.")
    s.append("Busy CPU counts the whole machine: on a busy multi-core host it is noise; use proc CPU there.")
    return "\n".join(s) + "\n"


if __name__ == "__main__":
    main()
