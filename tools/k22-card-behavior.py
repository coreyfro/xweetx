#!/usr/bin/env python3
"""K22 — what is the card doing during K20's stalls? (A-148 §2, row K22)

READ-ONLY under the same rules as K20: every probe is an O_DIRECT/O_RDONLY
read of /dev/mmcblk0 or a read of sysfs/procfs. Nothing is written anywhere.

Extends tools/k20-sd-profile.py: imports its proven primitives (open_device,
load_pread64, aligned_buffer, cpu_seconds) — that file must sit next to this
one on the XO (both live in /tmp, tmpfs). k20 stays byte-identical so the
sha256 cited in the K20 report remains valid.

Phases (row K22, in this order — sub-step order is mine per rule 3):
  a  300 random 4 KiB O_DIRECT reads confined to p2 (the rootfs Sugar reads)
  b  300 random 4 KiB O_DIRECT reads confined to p3 (the real 256 MiB /home)
  b2 300 random 4 KiB O_DIRECT reads confined to the UNPARTITIONED tail
     (the 27.9 GiB past p3's end — K20's "p3" bucket was 94 % this region;
     added as its own labelled region, disclosed in the report; rule 3)
  c  a thread sampling /proc/diskstats for mmcblk0 every 50 ms across a+b+b2,
     so every stall can be laid against the system's own writes
  e  re-read the offsets that stalled in (a): does the same address stall
     again? (if (a) yields <50 stalls, top up to 50 with (a)'s highest-
     latency NON-stalled offsets as controls; composition is emitted)
  d  30 single 4 KiB reads at random p2 offsets with 5 s idle between:
     are stalls tied to time or to address?

Output: JSON lines on stdout (one per read record + phase markers + one
final summary). Capture to a file on the XO; the copy in
workshop/reports/k20-evidence-2026-12-19/ is the evidence.

Usage on the XO:  python3 /tmp/k22-card-behavior.py
"""
import importlib.util
import json
import os
import platform
import random
import statistics
import sys
import threading
import time

DEV = "/dev/mmcblk0"
BS = 4096
SEED = 20261221          # K22 offsets (K20 used 20261220)
STALL_MS = 100.0         # K20's slow-read threshold
SAMPLER_S = 0.05         # 50 ms, per the row
GAP_S = 5.0              # phase (d) idle between reads


def emit(obj):
    print(json.dumps(obj), flush=True)


def import_k20():
    """Load the K20 harness sitting next to this script."""
    here = os.path.dirname(os.path.abspath(__file__))
    path = os.path.join(here, "k20-sd-profile.py")
    spec = importlib.util.spec_from_file_location("k20_sd_profile", path)
    if spec is None or spec.loader is None:
        raise SystemExit(f"cannot load k20 harness from {path}")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def mmcblk0_stats():
    """One snapshot of /proc/diskstats for mmcblk0.

    Returns (reads_completed, sectors_read, writes_completed,
             sectors_written, in_flight, io_ticks_ms).
    """
    with open("/proc/diskstats") as fh:
        for line in fh:
            f = line.split()
            if len(f) > 13 and f[2] == "mmcblk0":
                return (int(f[3]), int(f[5]), int(f[7]),
                        int(f[9]), int(f[11]), int(f[12]))
    raise SystemExit("mmcblk0 not in /proc/diskstats")


class Sampler(threading.Thread):
    """Phase (c): diskstats every ~50 ms, stamped on both clocks.

    perf_counter() correlates with the read records' t0/t1; time.time()
    gives wall-clock for the timeline. Samples:
      [t_mono, t_wall, reads_completed, sectors_read, writes_completed,
       sectors_written, in_flight, io_ticks_ms]
    """

    def __init__(self):
        super().__init__(daemon=True)
        self._stop = threading.Event()
        self.samples = []

    def halt(self):
        self._stop.set()

    def run(self):
        nxt = time.perf_counter()
        while not self._stop.is_set():
            tm = time.perf_counter()
            tw = time.time()
            try:
                s = mmcblk0_stats()
                self.samples.append(
                    [round(tm, 4), round(tw, 4)] + list(s))
            except OSError:
                pass
            nxt += SAMPLER_S
            left = nxt - time.perf_counter()
            if left > 0:
                time.sleep(left)
            else:
                nxt = time.perf_counter()


def part_bounds(partname):
    """Byte range of a mmcblk0pN partition from sysfs (sectors are 512 B)."""
    base = "/sys/block/mmcblk0/" + partname
    start = int(open(base + "/start").read())
    size = int(open(base + "/size").read())
    return start * 512, (start + size) * 512


def find_partition_for(mountpoint):
    """Device name (e.g. mmcblk0p2) of the block device mounted at
    mountpoint. Resolves via the mounted fs's major:minor, so mount aliases
    like /dev/root still map to their mmcblk0pN (found on the first K22
    launch: /proc/mounts carries /dev/root for /)."""
    dev = None
    with open("/proc/mounts") as fh:
        for line in fh:
            f = line.split()
            if len(f) >= 2 and f[1] == mountpoint:
                dev = f[0]
                break
    if dev is None:
        return None
    if dev.startswith("/dev/mmcblk0"):
        return os.path.basename(dev)
    import glob
    st = os.stat(mountpoint)
    want = "%d:%d" % (os.major(st.st_dev), os.minor(st.st_dev))
    for p in sorted(glob.glob("/sys/block/mmcblk0/mmcblk0p*")):
        try:
            if open(p + "/dev").read().strip() == want:
                return os.path.basename(p)
        except OSError:
            continue
    return None


def stats(records):
    """Latency stats + stall counts for a list of read records."""
    lats = sorted(r["lat_ms"] for r in records)
    n = len(lats)

    def pct(p):
        return lats[min(n - 1, int(p / 100 * n))]

    stalls = [r for r in records if r["lat_ms"] >= STALL_MS]
    band = [r for r in stalls if 3000.0 <= r["lat_ms"] <= 3500.0]
    t0 = min(r["t0"] for r in records)
    t1 = max(r["t1"] for r in records)
    window_s = t1 - t0
    stalled_s = sum(r["lat_ms"] for r in stalls) / 1000.0
    return {
        "count": n,
        "window_s": round(window_s, 3),
        "lat_ms_mean": round(statistics.mean(lats), 3),
        "lat_ms_median": round(statistics.median(lats), 3),
        "lat_ms_p95": round(pct(95), 3),
        "lat_ms_min": round(lats[0], 3),
        "lat_ms_max": round(lats[-1], 3),
        "stalls_ge_100ms": len(stalls),
        "stall_band_3.0_3.5s": len(band),
        "stalled_s": round(stalled_s, 3),
        "stalled_pct_of_window": round(100.0 * stalled_s / window_s, 1)
        if window_s > 0 else None,
    }


def main():
    k20 = import_k20()
    fd = k20.open_device()                 # O_RDONLY | O_DIRECT
    pread = k20.load_pread64()
    buf_mm, buf = k20.aligned_buffer(BS)

    size_bytes = int(open("/sys/block/mmcblk0/size").read()) * 512
    bootid = open("/proc/sys/kernel/random/boot_id").read().strip()
    p_root = find_partition_for("/")
    p_home = find_partition_for("/home")
    if not p_root or not p_home or p_root == p_home:
        emit({"fatal": "expected separate mmcblk0 partitions for / and /home",
              "root": p_root, "home": p_home})
        sys.exit(2)
    p2_lo, p2_hi = part_bounds(p_root)     # rootfs region
    p3_lo, p3_hi = part_bounds(p_home)     # /home region
    if p2_hi > p3_lo or p3_hi > size_bytes:
        emit({"fatal": "partition bounds outside the card",
              "p2": [p2_lo, p2_hi], "p3": [p3_lo, p3_hi],
              "size": size_bytes})
        sys.exit(2)

    emit({"env": {
        "task": "K22 (A-148)", "python": platform.python_version(),
        "machine": platform.machine(), "kernel": platform.release(),
        "device": DEV, "size_bytes": size_bytes, "bootid": bootid,
        "part_root": p_root, "part_root_bytes": [p2_lo, p2_hi],
        "part_home": p_home, "part_home_bytes": [p3_lo, p3_hi],
        "seed": SEED, "started_utc": time.strftime(
            "%Y-%m-%dT%H:%M:%SZ", time.gmtime())}})

    ds_before = mmcblk0_stats()
    sampler = Sampler()
    sampler.start()

    # ---- phase (a): 300 random 4 KiB reads confined to p2 ----------------
    mm_a, addr_a = k20.aligned_buffer(BS)
    rng = random.Random(SEED)
    reads_a = []
    lo_a = ((p2_lo + BS - 1) // BS) * BS
    hi_a = (p2_hi // BS) * BS
    steps_a = hi_a // BS - lo_a // BS
    emit({"marker": "a_p2_start", "t": round(time.perf_counter(), 4)})
    for i in range(300):
        off = lo_a + rng.randrange(steps_a) * BS
        t0 = time.perf_counter()
        got = pread(fd, buf, BS, off)
        t1 = time.perf_counter()
        if got != BS:
            emit({"phase": "a_p2", "error": "short_read",
                  "offset": off, "got": got})
            sys.exit(2)
        rec = {"phase": "a_p2", "i": i, "off": off,
               "lat_ms": round((t1 - t0) * 1000.0, 3),
               "t0": round(t0, 4), "t1": round(t1, 4)}
        reads_a.append(rec)
        emit(rec)
    emit({"marker": "a_p2_end", "t": round(time.perf_counter(), 4)})

    # ---- phase (b): same over p3 ------------------------------------------
    reads_b = []
    rng_b = random.Random(SEED + 1)
    lo_b = ((p3_lo + BS - 1) // BS) * BS
    hi_b = (p3_hi // BS) * BS
    steps_b = hi_b // BS - lo_b // BS
    emit({"marker": "b_p3_start", "t": round(time.perf_counter(), 4)})
    for i in range(300):
        off = lo_b + rng_b.randrange(steps_b) * BS
        t0 = time.perf_counter()
        got = pread(fd, buf, BS, off)
        t1 = time.perf_counter()
        if got != BS:
            emit({"phase": "b_p3", "error": "short_read",
                  "offset": off, "got": got})
            sys.exit(2)
        rec = {"phase": "b_p3", "i": i, "off": off,
               "lat_ms": round((t1 - t0) * 1000.0, 3),
               "t0": round(t0, 4), "t1": round(t1, 4)}
        reads_b.append(rec)
        emit(rec)
    emit({"marker": "b_p3_end", "t": round(time.perf_counter(), 4)})

    # ---- phase (b2): same over the unpartitioned tail ---------------------
    # Found in K22 prep (sysfs + raw MBR + df agree): p3 is 256 MiB, ending
    # at sector 3940352; the 27.9 GiB beyond it are unpartitioned. K20's
    # random offsets landed there 471/500 times, so its "p3" statistics
    # describe this region. Kept separate so rootfs vs home vs raw-tail stall
    # rates can be compared (rule 3: my sub-step choice, disclosed).
    reads_t = []
    rng_t = random.Random(SEED + 3)
    lo_t = ((p3_hi + BS - 1) // BS) * BS
    hi_t = (size_bytes // BS) * BS
    steps_t = hi_t // BS - lo_t // BS
    emit({"marker": "b2_tail_start", "lo": lo_t, "hi": hi_t,
          "t": round(time.perf_counter(), 4)})
    for i in range(300):
        off = lo_t + rng_t.randrange(steps_t) * BS
        t0 = time.perf_counter()
        got = pread(fd, buf, BS, off)
        t1 = time.perf_counter()
        if got != BS:
            emit({"phase": "b2_tail", "error": "short_read",
                  "offset": off, "got": got})
            sys.exit(2)
        rec = {"phase": "b2_tail", "i": i, "off": off,
               "lat_ms": round((t1 - t0) * 1000.0, 3),
               "t0": round(t0, 4), "t1": round(t1, 4)}
        reads_t.append(rec)
        emit(rec)
    emit({"marker": "b2_tail_end", "t": round(time.perf_counter(), 4)})

    sampler.halt()
    sampler.join(timeout=2.0)
    samples = sampler.samples
    ivals = sorted(samples[i + 1][0] - samples[i][0]
                   for i in range(len(samples) - 1))

    # ---- phase (e): re-read the offsets that stalled in (a) ---------------
    stalled_a = sorted((r for r in reads_a if r["lat_ms"] >= STALL_MS),
                       key=lambda r: -r["lat_ms"])
    picks = stalled_a[:50]
    topup = 0
    if len(picks) < 50:
        used = {r["off"] for r in picks}
        ctrl = sorted((r for r in reads_a if r["off"] not in used),
                      key=lambda r: -r["lat_ms"])
        add = ctrl[:50 - len(picks)]
        picks = picks + add
        topup = len(add)
    emit({"marker": "e_recheck_start", "n_stalled_in_a": len(stalled_a),
          "topup_controls": topup, "n": len(picks)})
    reads_e = []
    orig_by_off = {r["off"]: r for r in reads_a}
    for j, r in enumerate(picks):
        off = r["off"]
        t0 = time.perf_counter()
        got = pread(fd, buf, BS, off)
        t1 = time.perf_counter()
        if got != BS:
            emit({"phase": "e_recheck", "error": "short_read",
                  "offset": off, "got": got})
            sys.exit(2)
        lat = (t1 - t0) * 1000.0
        rec = {"phase": "e_recheck", "i": j, "off": off,
               "lat_ms": round(lat, 3),
               "stalled_again": lat >= STALL_MS,
               "orig_lat_ms": orig_by_off[off]["lat_ms"],
               "elapsed_since_orig_s": round(t0 - orig_by_off[off]["t1"], 3),
               "is_control": j >= len(stalled_a)}
        reads_e.append(rec)
        emit(rec)
    emit({"marker": "e_recheck_end", "t": round(time.perf_counter(), 4)})

    # ---- phase (d): 30 single reads, 5 s idle between ---------------------
    reads_d = []
    rng_d = random.Random(SEED + 2)
    emit({"marker": "d_idle_start", "gap_s": GAP_S})
    for i in range(30):
        if i:
            time.sleep(GAP_S)
        off = lo_a + rng_d.randrange(steps_a) * BS
        t0 = time.perf_counter()
        got = pread(fd, buf, BS, off)
        t1 = time.perf_counter()
        if got != BS:
            emit({"phase": "d_idle", "error": "short_read",
                  "offset": off, "got": got})
            sys.exit(2)
        rec = {"phase": "d_idle", "i": i, "off": off,
               "lat_ms": round((t1 - t0) * 1000.0, 3),
               "t0": round(t0, 4), "t1": round(t1, 4)}
        reads_d.append(rec)
        emit(rec)
    emit({"marker": "d_idle_end", "t": round(time.perf_counter(), 4)})

    ds_after = mmcblk0_stats()

    def delta(a, b):
        return [y - x for x, y in zip(a, b)]

    our_read_sectors = (len(reads_a) + len(reads_b) + len(reads_t)
                        + len(reads_e) + len(reads_d)) * (BS // 512)
    d_ds = delta(ds_before, ds_after)
    emit({"summary": {
        "finished_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "a_p2": stats(reads_a),
        "b_p3": stats(reads_b),
        "b2_tail": stats(reads_t),
        "e_recheck": {
            "n": len(reads_e),
            "n_stalled_in_a": len(stalled_a),
            "topup_controls": topup,
            "stalled_again": sum(1 for r in reads_e if r["stalled_again"]),
            "controls_stalled": sum(1 for r in reads_e
                                    if r["is_control"] and r["stalled_again"]),
            "stalled_lat_ms": sorted(r["lat_ms"] for r in reads_e
                                     if not r["is_control"]),
            "control_lat_ms": sorted(r["lat_ms"] for r in reads_e
                                     if r["is_control"]),
        },
        "d_idle": stats(reads_d),
        "sampler": {
            "samples": len(samples),
            "interval_ms_median": round(1000 * statistics.median(ivals), 2)
            if ivals else None,
            "interval_ms_max": round(1000 * ivals[-1], 2) if ivals else None,
            "writes_completed_window": d_ds[2],
            "sectors_written_window": d_ds[3],
            "sectors_written_window_ours": 0,
            "sectors_read_window": d_ds[1],
            "sectors_read_window_expected_ours": our_read_sectors,
            "io_ticks_ms_delta": d_ds[5],
            "max_in_flight": max(s[6] for s in samples) if samples else None,
        },
        "diskstats_before": dict(zip(
            ["rc", "sr", "wc", "sw", "inflight", "io_ticks"], ds_before)),
        "diskstats_after": dict(zip(
            ["rc", "sr", "wc", "sw", "inflight", "io_ticks"], ds_after)),
        "diskstats_delta": dict(zip(
            ["rc", "sr", "wc", "sw", "inflight", "io_ticks"], d_ds)),
        "bootid_at_end": open(
            "/proc/sys/kernel/random/boot_id").read().strip(),
    }})
    os.close(fd)


if __name__ == "__main__":
    main()