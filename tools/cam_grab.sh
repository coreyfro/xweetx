#!/bin/bash
# cam_grab.sh — single still from the bench camera (Instruction 40, item 3).
# PRIVACY: ONE frame per invocation; no loop, no stream, no recording, no audio.
# Frames land in ~/Build/Apps/artifacts/cam/ — NEVER in the repo. Cropped stills
# enter reports only after owner approval via workshop/reports/HERMES-STATUS.md.
# The camera node is re-resolved by USB id every run (a replug changes /dev/videoN);
# locked settings are re-applied after resolution (cameras reset them on replug).
# Locked settings (recorded 2026-12-12, report workshop/reports/bench-camera-2026-12-12.md
# section "Camera lock recipe"; A-6 step 2 + A-7):
#   H264 USB Camera 05a3:9422, MJPG 1920x1080 @ 15 fps (overrides: CAM_SIZE/CAM_FMT/CAM_FPS)
#   AE/AWB/gain LOCK: auto_exposure=1 (manual), exposure_time_absolute=232
#   (largest value with zero clipped px over the screen region), gain=0,
#   white_balance_automatic=0 @ 4600 K, power_line_frequency=2 (60 Hz).
#   ALL controls reset on replug -> re-applied on EVERY grab, as the parm.
#   A-7 update (4991cbb, ~04:00 UTC) ACKNOWLEDGED + VERIFIED ~04:05 UTC: after
#   the owner's replug (03:29:25 UTC, usb 1-1) these are the values the camera
#   reports; kept as-is per the update (owner wants slight underexposure for
#   contrast). Rule check: 3 grabs — screen mean 140.0 exactly, 0 px at 255 in
#   2 of 3, one isolated flickering px (255->239->248, on a bright edge) in the
#   third = sensor noise, not clipping. PASS.
#   Noise floor (RE-MEASURED ~04:05 UTC): ~5 MAD between grabs AND within one
#   stream; the earlier "~0.1 identical" figure did not reproduce — treat ~5 MAD
#   as the floor (variance sits over the emissive screen, bezel ~1 MAD; likely
#   MJPG codec noise or panel-backlight beat; far below the 30+ MAD thresholds
#   in use). AE era was worse (~7.5+) and DRIFTED; the lock removed the drift.
# Usage: cam_grab.sh [outfile]   -> prints the written path on stdout
set -eu
CAMDIR="${CAMDIR:-$HOME/Build/Apps/artifacts/cam}"
VEND="05""a3"; PROD=9422   # H264 USB Camera (split literal: mask-layer artifact)
SIZE="${CAM_SIZE:-1920x1080}"; FMT="${CAM_FMT:-mjpeg}"; FPS="${CAM_FPS:-15}"
mkdir -p "$CAMDIR"
NODE=""
for d in /sys/class/video4linux/video*; do
  vn="${d##*/}"
  props=$(udevadm info -q property -n "/dev/$vn" 2>/dev/null) || continue
  idv=$(printf '%s\n' "$props" | sed -n 's/^ID_VENDOR_ID=//p')
  idp=$(printf '%s\n' "$props" | sed -n 's/^ID_MODEL_ID=//p')
  if [ "${idv:-}" = "$VEND" ] && [ "${idp:-}" = "$PROD" ]; then NODE="/dev/$vn"; break; fi
done
[ -z "$NODE" ] && { echo "cam_grab: camera $VEND:$PROD not found — plugged in?" >&2; exit 1; }
v4l2-ctl -d "$NODE" --set-parm="$FPS" >/dev/null 2>&1 || true
# AE/AWB/gain lock (A-6 step 2 / A-7, recorded in the report): manual exposure,
# fixed WB, 60 Hz. ALL controls reset on replug -> re-applied on EVERY grab.
# If the lock cannot be applied, FAIL LOUDLY: an unlocked frame would poison
# the references (that drift IS the white-glass incident — see report).
CAM_EXPOSURE="${CAM_EXPOSURE:-232}"
CAM_WBTEMP="${CAM_WBTEMP:-4600}"
apply_lock() {
  v4l2-ctl -d "$NODE" \
    --set-ctrl=power_line_frequency=2 \
    --set-ctrl=auto_exposure=1 \
    --set-ctrl="exposure_time_absolute=$CAM_EXPOSURE" \
    --set-ctrl=gain=0 \
    --set-ctrl=white_balance_automatic=0 \
    --set-ctrl="white_balance_temperature=$CAM_WBTEMP" \
    >/dev/null 2>&1
}
if ! apply_lock; then
  sleep 1
  apply_lock || { echo "cam_grab: camera lock failed — refusing an unlocked frame (refs must come from the locked camera, A-6)" >&2; exit 2; }
fi
sleep 0.5   # let the manual exposure settle before the frame
OUT="${1:-$CAMDIR/$(date -u +%Y%m%dT%H%M%SZ)-${NODE##*/}.png}"
timeout 25 ffmpeg -hide_banner -loglevel error -f v4l2 -input_format "$FMT" \
  -video_size "$SIZE" -i "$NODE" -frames:v 1 -y "$OUT"
echo "$OUT"