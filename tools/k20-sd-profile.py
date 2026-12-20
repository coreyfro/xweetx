#!/usr/bin/env python3
"""K20 SD profile harness (A-146) — READ-ONLY: O_DIRECT reads of /dev/mmcblk0 only.

Why not dd: the card's dd is BusyBox v1.37.0, which has no iflag=direct. This
harness issues the same block-size patterns via pread64(2) with O_DIRECT and a
page-aligned buffer, so every byte comes from the card, never the page cache.
64-bit offsets are required (the card is ~30 GiB > 2^31 bytes).

Nothing is written anywhere: /dev/mmcblk0 is opened O_RDONLY|O_DIRECT. The
script itself lives on the XO's tmpfs (/tmp = RAM); it is committed here for
repeatability. Per-run user/sys CPU seconds come from getrusage(RUSAGE_SELF),
the K20 "CPU load visible" requirement.

Usage on the XO:  python3 /tmp/k20-sd-profile.py
Output: one JSON line per run, then a final summary JSON.
"""
import ctypes
import json
import mmap
import os
import platform
import random
import resource
import statistics
import sys
import time

DEV = "/dev/mmcblk0"
SEED = 20261220  # reproducible random offsets


def open_device():
    """Open the card read-only with O_DIRECT; fail loudly if unsupported."""
    flags = os.O_RDONLY | os.O_DIRECT
    fd = os.open(DEV, flags)
    return fd


def load_pread64():
    """Load pread64 from whatever libc this buildroot carries."""
    candidates = ["libc.so.6", "libc.so", "libpthread.so.0"]
    last = None
    for name in candidates:
        try:
            lib = ctypes.CDLL(name, use_errno=True)
            fn = getattr(lib, "pread64", None)
            if fn is None:
                fn = lib.pread
            fn.restype = ctypes.c_ssize_t
            fn.argtypes = [ctypes.c_int, ctypes.c_void_p,
                           ctypes.c_size_t, ctypes.c_longlong]
            return fn
        except OSError as exc:
            last = exc
    raise SystemExit(f"no libc with pread64 found: {last}")


def cpu_seconds():
    r = resource.getrusage(resource.RUSAGE_SELF)
    return r.ru_utime + r.ru_stime


def aligned_buffer(size):
    """Page-aligned buffer >= size (O_DIRECT requires aligned memory)."""
    mm = mmap.mmap(-1, size)
    arr = (ctypes.c_char * size).from_buffer(mm)
    return mm, ctypes.addressof(arr)


def seq_run(fd, pread, bs, total_bytes, label, offset=0):
    mm, addr = aligned_buffer(bs)
    done = 0
    nreads = 0
    t0 = time.perf_counter()
    c0 = cpu_seconds()
    while done < total_bytes:
        want = min(bs, total_bytes - done)
        got = pread(fd, addr, want, offset + done)
        if got != want:
            print(json.dumps({"label": label, "error": "short_read",
                              "got": got, "want": want,
                              "errno": ctypes.get_errno(),
                              "offset": offset + done}), flush=True)
            sys.exit(2)
        done += got
        nreads += 1
    real = time.perf_counter() - t0
    cpu = cpu_seconds() - c0
    return {"label": label, "bs": bs, "total_bytes": done, "reads": nreads,
            "real_s": round(real, 3), "cpu_s": round(cpu, 3),
            "MB/s": round(done / real / 1e6, 2),
            "MiB/s": round(done / real / 2**20, 2),
            "cpu_pct_of_real": round(100.0 * cpu / real, 1)}


def random_run(fd, pread, count, bs=4096):
    mm, addr = aligned_buffer(bs)
    rng = random.Random(SEED)
    max_off = ((os.lseek(fd, 0, os.SEEK_END) - bs) // bs) * bs
    lats = []
    offs = []
    t0 = time.perf_counter()
    c0 = cpu_seconds()
    for _ in range(count):
        off = rng.randrange(0, max_off, bs)
        offs.append(off)
        ta = time.perf_counter()
        got = pread(fd, addr, bs, off)
        lats.append((time.perf_counter() - ta) * 1000.0)  # ms
        if got != bs:
            print(json.dumps({"label": "random", "error": "short_read",
                              "got": got, "want": bs,
                              "errno": ctypes.get_errno(), "offset": off}),
                  flush=True)
            sys.exit(2)
    real = time.perf_counter() - t0
    cpu = cpu_seconds() - c0
    lats_sorted = sorted(lats)

    def pct(p):
        return lats_sorted[min(len(lats_sorted) - 1, int(p / 100 * len(lats_sorted)))]

    return {"label": f"random_{bs}B_x{count}", "bs": bs, "count": count,
            "real_s": round(real, 3), "cpu_s": round(cpu, 3),
            "IOPS": round(count / real, 1),
            "lat_ms_mean": round(statistics.mean(lats), 3),
            "lat_ms_median": round(statistics.median(lats), 3),
            "lat_ms_p95": round(pct(95), 3),
            "lat_ms_min": round(lats_sorted[0], 3),
            "lat_ms_max": round(lats_sorted[-1], 3),
            "cpu_pct_of_real": round(100.0 * cpu / real, 1),
            "offset_range": [min(offs), max(offs)], "seed": SEED}


def main():
    size_sectors = int(open("/sys/block/mmcblk0/size").read())
    size_bytes = size_sectors * 512
    fd = open_device()
    pread = load_pread64()
    print(json.dumps({"env": {"python": platform.python_version(),
                              "machine": platform.machine(),
                              "kernel": platform.release(),
                              "device": DEV, "size_bytes": size_bytes,
                              "size_gib": round(size_bytes / 2**30, 2),
                              "started_utc": time.strftime(
                                  "%Y-%m-%dT%H:%M:%SZ", time.gmtime())}}),
          flush=True)

    out = {"sequential": [], "random": []}
    # K20 step 2, exactly as specified: bs=1M x 256 MiB, three runs
    for i in range(3):
        r = seq_run(fd, pread, 1 << 20, 256 << 20, f"seq_1M_256MiB_run{i + 1}")
        out["sequential"].append(r)
        print(json.dumps(r), flush=True)
    # smaller sequential blocks (K20: "also bs=64k and bs=4k sequential";
    # totals chosen to bound runtime on a slow card — disclosed in the report)
    r = seq_run(fd, pread, 64 << 10, 64 << 20, "seq_64K_64MiB")
    out["sequential"].append(r)
    print(json.dumps(r), flush=True)
    r = seq_run(fd, pread, 4096, 16 << 20, "seq_4K_16MiB")
    out["sequential"].append(r)
    print(json.dumps(r), flush=True)
    # K20: random 4 KiB reads at 500 random offsets (IOPS + mean latency)
    r = random_run(fd, pread, 500)
    out["random"].append(r)
    print(json.dumps(r), flush=True)
    # optional per-read detail (K20_DETAIL=1): [offset_bytes, latency_ms]
    # pairs, same seed/order — for tail-vs-offset correlation analysis.
    if os.environ.get("K20_DETAIL") == "1":
        mm, addr = aligned_buffer(4096)
        rng = random.Random(SEED)
        max_off = ((os.lseek(fd, 0, os.SEEK_END) - 4096) // 4096) * 4096
        pairs = []
        for _ in range(500):
            off = rng.randrange(0, max_off, 4096)
            ta = time.perf_counter()
            got = pread(fd, addr, 4096, off)
            pairs.append([off, round((time.perf_counter() - ta) * 1000.0, 3)])
            if got != 4096:
                print(json.dumps({"error": "detail_short_read",
                                  "got": got, "offset": off}), flush=True)
                sys.exit(2)
        print(json.dumps({"detail": True, "reads": pairs}), flush=True)

    print(json.dumps({"finished_utc": time.strftime(
        "%Y-%m-%dT%H:%M:%SZ", time.gmtime())}), flush=True)
    os.close(fd)


if __name__ == "__main__":
    main()