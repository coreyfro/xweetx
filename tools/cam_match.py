#!/usr/bin/env python3
"""cam_match.py — compare a bench-camera frame against a labeled reference frame.

Instruction 40 (bench camera): programmatic frame matcher per the architect's
method note — crop, downscale, mean-absolute-difference (MAD) on grayscale.
Deterministic; no ML; depends only on ffmpeg (decode) + stdlib.

Privacy: reference frames and captured frames live under
~/Build/Apps/artifacts/cam/ (refs/ for labeled references) — NEVER in the repo.
This tool reads paths given to it; it never captures anything itself.

Usage:
  cam_match.py FRAME REFERENCE [--crop X,Y,W,H] [--down WxH] [--threshold N] [--json]

  FRAME       captured frame (png/jpg — anything ffmpeg decodes)
  REFERENCE   labeled reference frame for the state being compared against
  --crop      region of interest in the FRAME's pixel coords (default: full frame)
  --down      downscale for comparison (default 160x90; MAD is scale-invariant
              enough for state detection at this size)
  --threshold MAD at/above which frames count as "differs" (default 12.0)
  --json      machine-readable output

Exit code is always 0 (metrics are the result); verdicts:
  MATCH   MAD < threshold  -> frame looks like the reference state
  DIFFERS MAD >= threshold -> frame differs (state change, boot progress, hang, ...)
Calibration note: thresholds are per-reference-pair; record the MAD you observe
for "same state twice" and "different states" in the report when labeling refs.
"""
import argparse
import json
import subprocess
import sys


def raw_gray(path, crop=None, down=(160, 90)):
    """Decode -> optional crop -> downscale -> gray, as raw bytes via ffmpeg."""
    vf = []
    if crop:
        x, y, w, h = crop
        vf.append(f"crop={w}:{h}:{x}:{y}")
    vf.append(f"scale={down[0]}:{down[1]}")
    vf.append("format=gray")
    r = subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-i", path,
         "-vf", ",".join(vf), "-f", "rawvideo", "-"],
        capture_output=True, check=True,
    )
    return r.stdout


def compare(a, b):
    if len(a) != len(b):
        sys.exit(f"cam_match: frame sizes differ after downscale ({len(a)} vs {len(b)})")
    n = len(a)
    total = 0
    changed = 0
    for x, y in zip(a, b):
        d = x - y
        if d < 0:
            d = -d
        total += d
        if d > 16:
            changed += 1
    return total / n, 100.0 * changed / n


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("frame")
    ap.add_argument("reference")
    ap.add_argument("--crop", help="X,Y,W,H region of interest in the frame")
    ap.add_argument("--down", default="160x90", help="downscale WxH (default 160x90)")
    ap.add_argument("--threshold", type=float, default=12.0)
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args()

    crop = None
    if args.crop:
        crop = tuple(int(v) for v in args.crop.split(","))
        if len(crop) != 4:
            sys.exit("--crop needs X,Y,W,H")
    dw, dh = (int(v) for v in args.down.lower().split("x"))

    import os
    for f in (args.frame, args.reference):
        if not os.path.isfile(f):
            sys.exit(f"cam_match: no such file: {f!r}")

    a = raw_gray(args.frame, crop, (dw, dh))
    b = raw_gray(args.reference, crop, (dw, dh))
    mad, pct = compare(a, b)
    verdict = "MATCH" if mad < args.threshold else "DIFFERS"
    out = {
        "frame": args.frame,
        "reference": args.reference,
        "mad": round(mad, 3),
        "changed_pct_gt16": round(pct, 2),
        "threshold": args.threshold,
        "verdict": verdict,
        "downscale": f"{dw}x{dh}",
        "crop": list(crop) if crop else None,
    }
    if args.json:
        print(json.dumps(out))
    else:
        print(f"{verdict}  MAD={out['mad']}  changed(>16)={out['changed_pct_gt16']}%  "
              f"threshold={args.threshold}  ({args.frame} vs {args.reference})")


if __name__ == "__main__":
    main()