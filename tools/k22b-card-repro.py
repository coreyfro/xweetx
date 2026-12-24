#!/usr/bin/env python3
"""K22 follow-up (A-148 §2; same lock and read-only rules as K20/K22 run 1).

Part A: reproduce K20 run 2's exact 500-read whole-card random sequence
        (seed 20261220, the same draw pattern as k20-sd-profile.py's
        K20_DETAIL block) under current conditions. Does K20's stall
        profile reproduce today?

Part B: re-read the stall offsets seen in the tail region:
        - the 15 offsets that stalled in K22 run 1 phase b2 (minutes ago)
        - the 20 tail offsets that stalled in K20 run 2 (last night)
        - 30 CONTROL offsets that were FAST in K22 run 1 b2 (every 9th
          fast read, in order)
        Are stalls address-fixed (the same LBAs slow again) or transient?

READ-ONLY: O_DIRECT reads of /dev/mmcblk0 only. Nothing written anywhere.
The offset lists below were generated from the committed evidence files
(workshop/reports/k20-evidence-2026-12-19/k20-run2.jsonl + the K22 run 1 output)
and verified programmatically against them before the push — not typed.

Usage on the XO:  python3 /tmp/k22b-card-repro.py
Output: JSON lines on stdout; capture to /tmp/k22b-out.jsonl on the XO.
"""
import importlib.util
import json
import os
import platform
import random
import statistics
import sys
import time

DEV = "/dev/mmcblk0"
BS = 4096
K20_SEED = 20261220      # K20's seed — part A must match its draw pattern
STALL_MS = 100.0

# --- generated from the committed evidence (see docstring) -----------------
K22_STALLS = [
    6111277056, 11099774976, 14205272064, 14417887232, 19756617728,
    19915546624, 22487465984, 22893314048, 23146061824, 23764021248,
    23937814528, 28583370752, 28679016448, 28887576576, 29977899008,
]
K20_TAIL_STALLS = [
    3264266240, 5823594496, 6791839744, 6987845632, 8909697024,
    10639745024, 12883800064, 14992748544, 18221260800, 18789388288,
    19352547328, 20936163328, 21469827072, 23532494848, 23976443904,
    27216883712, 28425728000, 28803264512, 28908179456, 30663249920,
]
CONTROLS = [
    5951954944, 31503519744, 9064361984, 9014431744, 13061488640,
    31781621760, 9041907712, 30172762112, 21363519488, 27590955008,
    4238880768, 11325083648, 26601799680, 12187762688, 20339687424,
    23254114304, 27642179584, 27154616320, 15939891200, 12193640448,
    16836935680, 7797424128, 5731061760, 16264093696, 16131301376,
    31248150528, 17769549824, 15583969280, 19607289856, 14142586880,
]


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


def one_read(pread, fd, buf, off):
    t0 = time.perf_counter()
    got = pread(fd, buf, BS, off)
    t1 = time.perf_counter()
    if got != BS:
        emit({"error": "short_read", "offset": off, "got": got})
        sys.exit(2)
    return round((t1 - t0) * 1000.0, 3), round(t0, 4), round(t1, 4)


def main():
    k20 = import_k20()
    fd = k20.open_device()
    pread = k20.load_pread64()
    buf_mm, buf = k20.aligned_buffer(BS)
    size_bytes = int(open("/sys/block/mmcblk0/size").read()) * 512
    bootid = open("/proc/sys/kernel/random/boot_id").read().strip()
    ds_before = mmcblk0_stats()
    emit({"env": {"task": "K22b (A-148 §2 follow-up)",
                  "python": platform.python_version(),
                  "machine": platform.machine(), "kernel": platform.release(),
                  "size_bytes": size_bytes, "bootid": bootid,
                  "started_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ",
                                               time.gmtime())}})

    # ---- part A: K20 run 2's exact sequence --------------------------------
    max_off = ((size_bytes - BS) // BS) * BS
    rng = random.Random(K20_SEED)
    part_a = []
    emit({"marker": "A_start", "count": 500,
          "t": round(time.perf_counter(), 4)})
    for i in range(500):
        off = rng.randrange(0, max_off, BS)
        lat, t0, t1 = one_read(pread, fd, buf, off)
        rec = {"part": "A", "i": i, "off": off, "lat_ms": lat,
               "t0": t0, "t1": t1}
        part_a.append(rec)
        emit(rec)
    emit({"marker": "A_end", "t": round(time.perf_counter(), 4)})

    # ---- part B: re-reads of the observed stall addresses + controls ------
    groups = [("k22_stall", K22_STALLS),
              ("k20_tail_stall", K20_TAIL_STALLS),
              ("control", CONTROLS)]
    part_b = []
    for gname, offs in groups:
        emit({"marker": f"B_{gname}_start", "n": len(offs)})
        for j, off in enumerate(offs):
            lat, t0, t1 = one_read(pread, fd, buf, off)
            rec = {"part": "B", "group": gname, "i": j, "off": off,
                   "lat_ms": lat, "stalled": lat >= STALL_MS,
                   "t0": t0, "t1": t1}
            part_b.append(rec)
            emit(rec)
        emit({"marker": f"B_{gname}_end"})

    ds_after = mmcblk0_stats()
    d = [y - x for x, y in zip(ds_before, ds_after)]
    emit({"summary": {
        "finished_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "part_a": {
            "count": len(part_a),
            "stalls_ge_100ms": sum(1 for r in part_a
                                   if r["lat_ms"] >= STALL_MS),
            "lat_ms_median": round(statistics.median(
                r["lat_ms"] for r in part_a), 3),
            "lat_ms_max": round(max(r["lat_ms"] for r in part_a), 3),
        },
        "part_b": {
            g: {"n": len(offs),
                "stalled": sum(1 for r in part_b
                               if r["group"] == g and r["stalled"]),
                "lat_ms": sorted(r["lat_ms"] for r in part_b
                                 if r["group"] == g)}
            for g, offs in groups
        },
        "diskstats_delta": dict(zip(
            ["rc", "sr", "wc", "sw", "inflight", "io_ticks"], d)),
        "bootid_at_end": open(
            "/proc/sys/kernel/random/boot_id").read().strip(),
    }})
    os.close(fd)


if __name__ == "__main__":
    main()