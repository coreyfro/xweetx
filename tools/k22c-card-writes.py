#!/usr/bin/env python3
"""K22c — tight write-correlation pass (A-148 §2: "correlation with writes").

K22 run 1 captured sampler AGGREGATES but not the raw timeline, so per-stall
write correlation could only be answered at aggregate level. This minimal
pass fixes that: 200 tail-confined random reads (same region/size as K22 run
1 phase b2, fresh seed) with the diskstats sampler's RAW samples emitted
alongside the read records, all stamped on perf_counter(), so every stall
can be checked against the system's write activity to the sample.

READ-ONLY under the same rules as K20/K22 (O_DIRECT reads of /dev/mmcblk0
only; nothing written anywhere).

Usage on the XO:  python3 /tmp/k22c-card-writes.py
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
SEED = 20261224
STALL_MS = 100.0
SAMPLER_S = 0.05


def emit(obj):
    print(json.dumps(obj), flush=True)


def import_k20():
    here = os.path.dirname(os.path.abspath(__file__))
    path = os.path.join(here, "k20-sd-profile.py")
    spec = importlib.util.spec_from_file_location("k20_sd_profile", path)
    if spec is None or spec.loader is None:
        raise SystemExit(f"cannot load k20 harness from {path}")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def mmcblk0_stats():
    with open("/proc/diskstats") as fh:
        for line in fh:
            f = line.split()
            if len(f) > 13 and f[2] == "mmcblk0":
                return (int(f[3]), int(f[5]), int(f[7]),
                        int(f[9]), int(f[11]), int(f[12]))
    raise SystemExit("mmcblk0 not in /proc/diskstats")


class RawSampler(threading.Thread):
    """Emits raw diskstats samples: {"s": [t_mono, t_wall, rc, sr, wc, sw,
    in_flight, io_ticks]} every ~50 ms."""

    def __init__(self):
        super().__init__(daemon=True)
        self._stop = threading.Event()

    def halt(self):
        self._stop.set()

    def run(self):
        nxt = time.perf_counter()
        while not self._stop.is_set():
            tm = time.perf_counter()
            tw = time.time()
            try:
                s = mmcblk0_stats()
                emit({"s": [round(tm, 4), round(tw, 4)] + list(s)})
            except OSError:
                pass
            nxt += SAMPLER_S
            left = nxt - time.perf_counter()
            if left > 0:
                time.sleep(left)
            else:
                nxt = time.perf_counter()


def main():
    k20 = import_k20()
    fd = k20.open_device()
    pread = k20.load_pread64()
    buf_mm, buf = k20.aligned_buffer(BS)
    size_bytes = int(open("/sys/block/mmcblk0/size").read()) * 512
    bootid = open("/proc/sys/kernel/random/boot_id").read().strip()

    # tail region: past p3's end (p3 = mmcblk0p3, start+size from sysfs)
    base = "/sys/block/mmcblk0/mmcblk0p3"
    p3_end = (int(open(base + "/start").read())
              + int(open(base + "/size").read())) * 512
    lo = ((p3_end + BS - 1) // BS) * BS
    hi = (size_bytes // BS) * BS
    steps = hi // BS - lo // BS

    emit({"env": {"task": "K22c (A-148 §2 write correlation)",
                  "python": platform.python_version(),
                  "machine": platform.machine(), "kernel": platform.release(),
                  "region_tail_bytes": [lo, hi], "seed": SEED,
                  "bootid": bootid,
                  "started_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ",
                                               time.gmtime())}})
    ds_before = mmcblk0_stats()
    sampler = RawSampler()
    sampler.start()

    rng = random.Random(SEED)
    reads = []
    for i in range(200):
        off = lo + rng.randrange(steps) * BS
        t0 = time.perf_counter()
        got = pread(fd, buf, BS, off)
        t1 = time.perf_counter()
        if got != BS:
            emit({"error": "short_read", "offset": off, "got": got})
            sys.exit(2)
        rec = {"r": i, "off": off, "lat_ms": round((t1 - t0) * 1000.0, 3),
               "t0": round(t0, 4), "t1": round(t1, 4)}
        reads.append(rec)
        emit(rec)
    sampler.halt()
    sampler.join(timeout=2.0)

    ds_after = mmcblk0_stats()
    d = [y - x for x, y in zip(ds_before, ds_after)]
    lats = sorted(r["lat_ms"] for r in reads)
    stalls = [r for r in reads if r["lat_ms"] >= STALL_MS]
    emit({"summary": {
        "count": len(reads),
        "stalls_ge_100ms": len(stalls),
        "lat_ms_median": round(statistics.median(lats), 3),
        "lat_ms_max": round(lats[-1], 3),
        "window_s": round(reads[-1]["t1"] - reads[0]["t0"], 3),
        "diskstats_delta": dict(zip(
            ["rc", "sr", "wc", "sw", "inflight", "io_ticks"], d)),
        "sectors_read_expected_ours": len(reads) * (BS // 512),
        "finished_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "bootid_at_end": open(
            "/proc/sys/kernel/random/boot_id").read().strip(),
    }})
    os.close(fd)


if __name__ == "__main__":
    main()