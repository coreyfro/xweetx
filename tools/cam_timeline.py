#!/usr/bin/env python3
"""cam_timeline.py — per-frame MAD timeline of a film against a labeled reference.

Companion to cam_match.py (Instruction 40 method: crop -> downscale -> grayscale
MAD). Where cam_match.py compares ONE frame against a reference, this walks the
whole film frame by frame and reports the timeline, so state transitions can be
read at the film's native frame rate (the A-9 films are 5 fps -> 0.2 s).

Home-view arrival (the A-9 camera column) = the first frame of the first run of
>= --settle consecutive MATCH frames (sustained match, so a single flicker of
similarity mid-boot cannot trigger it).

Usage:
  cam_timeline.py FILM REFERENCE [--crop X,Y,W,H] [--down WxH]
                      [--threshold N] [--settle K] [--json] [--csv]

  FILM        the .avi film (anything ffmpeg decodes)
  REFERENCE   labeled reference frame for the target state (refs/)
  --crop      region of interest in the FILM's pixel coords (default: full frame)
  --down      downscale for comparison (default 160x90, as cam_match.py)
  --threshold MAD at/above which a frame DIFFERS (default 12.0, as cam_match.py)
  --settle    consecutive MATCH frames required to declare arrival (default 5)
  --json / --csv   machine-readable timeline output

Calibration (record in the report, per cam_match.py): MAD of two frames of the
same state = noise floor; MAD of different states = signal. The threshold sits
between them. For the sugar-home reference pair (A-9 films, 160x90 gray):
home-vs-home ~0.65-1.1, nearest non-home state (teal boot splash) ~6.0,
console/black phases ~77-82 -> default threshold 3.0 sits ~3x above the noise
floor and ~2x below the nearest signal. This tool prints the observed same-state
MAD range over the matched run so the reader can see the separation.

Privacy: films and references live under ~/Build/Apps/artifacts/cam/ — never in
the repo. This tool reads paths given to it; it never captures anything.

Deterministic; depends only on ffmpeg (decode) + stdlib. Exit code always 0.
"""
import argparse
import json
import subprocess
import sys


def gray_frames(path, crop=None, down=(160, 90)):
    """Decode a whole file -> list of downscaled grayscale bytearrays."""
    vf = []
    if crop:
        x, y, w, h = crop
        vf.append("crop=%d:%d:%d:%d" % (w, h, x, y))
    vf.append("scale=%d:%d" % (down[0], down[1]))
    vf.append("format=gray")
    r = subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-i", path,
         "-vf", ",".join(vf), "-f", "rawvideo", "-"],
        capture_output=True, check=True,
    )
    n = down[0] * down[1]
    data = r.stdout
    if len(data) % n != 0:
        sys.exit("cam_timeline: decode size %d not a multiple of %d" % (len(data), n))
    return [data[i:i + n] for i in range(0, len(data), n)]


def mad(a, b):
    """Mean absolute difference of two equal-length grayscale buffers."""
    total = 0
    for x, y in zip(a, b):
        d = x - y
        total += d if d >= 0 else -d
    return total / len(a)


def fps_of(path):
    r = subprocess.run(
        ["ffprobe", "-v", "error", "-select_streams", "v:0",
         "-show_entries", "stream=r_frame_rate", "-of", "default=nw=1:nk=1", path],
        capture_output=True, check=True, text=True,
    )
    num, _, den = r.stdout.strip().partition("/")
    den = float(den or 1)
    return float(num) / den if den else 0.0


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("film")
    ap.add_argument("reference")
    ap.add_argument("--crop", help="X,Y,W,H in film pixel coords")
    ap.add_argument("--down", default="160x90")
    ap.add_argument("--threshold", type=float, default=3.0,
                    help="MAD at/above which a frame DIFFERS (default 3.0; "
                         "per-reference-pair — see calibration notes)")
    ap.add_argument("--settle", type=int, default=5,
                    help="consecutive MATCH frames required (default 5)")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--csv", action="store_true")
    a = ap.parse_args()

    crop = None
    if a.crop:
        crop = tuple(int(v) for v in a.crop.split(","))
        if len(crop) != 4:
            sys.exit("cam_timeline: --crop needs X,Y,W,H")
    dw, dh = (int(v) for v in (a.down or "160x90").lower().split("x"))

    # The crop applies to BOTH sides (same region of interest in film and
    # reference, as cam_match.py does). Cropping only the film compared the
    # screen region against the uncropped reference (bezel included): a
    # constant ~43 MAD floor that masked every state change (found 2026-12-13,
    # cron-1300 run; no-crop invocations are unaffected).
    frames = gray_frames(a.film, crop, (dw, dh))
    ref = gray_frames(a.reference, crop, (dw, dh))
    if len(ref) != 1:
        sys.exit("cam_timeline: reference must be a single frame/image")
    ref = ref[0]
    fps = fps_of(a.film)

    rows = []
    for i, f in enumerate(frames):
        m = mad(f, ref)
        rows.append({"frame": i, "t": round(i / fps, 2) if fps else None,
                     "mad": round(m, 2), "match": m < a.threshold})

    # first sustained match: settle consecutive MATCH frames
    arrival = None
    run = 0
    for r in rows:
        run = run + 1 if r["match"] else 0
        if run == a.settle and arrival is None:
            arrival = rows[r["frame"] - a.settle + 1]
    # last DIFFERS frame before arrival (the transition's far edge)
    prev_differs = None
    if arrival:
        ai = arrival["frame"]
        for r in reversed(rows[:ai]):
            if not r["match"]:
                prev_differs = r
                break
    # same-state MAD stats over the matched run (calibration, recorded in report)
    stats = None
    if arrival:
        ai = arrival["frame"]
        window = [r["mad"] for r in rows[ai:ai + 30]]
        if window:
            stats = {"n": len(window), "min": min(window), "max": max(window),
                     "mean": round(sum(window) / len(window), 2)}

    out = {
        "film": a.film, "reference": a.reference, "fps": fps,
        "frames": len(rows), "threshold": a.threshold, "settle": a.settle,
        "arrival": arrival, "last_differs_before_arrival": prev_differs,
        "same_state_mad_after_arrival": stats,
        "no_sustained_match": arrival is None,
    }
    if a.json:
        print(json.dumps(out, indent=1))
    else:
        if a.csv:
            print("frame,t,mad,match")
            for r in rows:
                print("%d,%s,%s,%s" % (r["frame"], r["t"], r["mad"],
                                       int(r["match"])))
        print("--- summary ---")
        print(json.dumps(out, indent=1))


if __name__ == "__main__":
    main()