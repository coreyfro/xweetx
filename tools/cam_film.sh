#!/bin/bash
# cam_film.sh — BOUNDED video capture for Instruction 40 item 5 (filmed
# warm-reboot validation). SANCTIONED EXCEPTION to cam_grab.sh's one-still rule:
# item 5's done-when requires filming at 5 fps; this tool exists only for that.
# PRIVACY GUARDS (non-negotiable): fixed max duration, artifacts dir only (NEVER
# the repo), no audio, one bounded run per invocation, no streaming. Frames are
# used for stage-timing detection only; no video enters the repo without owner
# crop-approval (same rule as stills).
# Applies the same LOCK as cam_grab.sh (A-6 step 2 / A-7 update: refs and filmed
# evidence come from the locked camera; refuses unlocked frames).
# Usage: cam_film.sh <duration_s> [outfile]   (max 300 s; default 120)
set -eu
CAMDIR="${CAMDIR:-$HOME/Build/Apps/artifacts/cam}"
VEND="05""a3"; PROD=9422   # H264 USB Camera (split literal: mask-layer artifact)
SIZE="${CAM_SIZE:-1920x1080}"; FMT="${CAM_FMT:-mjpeg}"; FPS="${CAM_FPS:-5}"
DUR="${1:-120}"
[ "$DUR" -le 300 ] || { echo "cam_film: duration capped at 300 s (bounded-capture rule)" >&2; exit 1; }
mkdir -p "$CAMDIR"
NODE=""
for d in /sys/class/video4linux/video*; do
  vn="${d##*/}"
  props=$(udevadm info -q property -n "/dev/$vn" 2>/dev/null) || continue
  idv=$(printf '%s\n' "$props" | sed -n 's/^ID_VENDOR_ID=//p')
  idp=$(printf '%s\n' "$props" | sed -n 's/^ID_MODEL_ID=//p')
  if [ "${idv:-}" = "$VEND" ] && [ "${idp:-}" = "$PROD" ]; then NODE="/dev/$vn"; break; fi
done
[ -z "$NODE" ] && { echo "cam_film: camera $VEND:$PROD not found — plugged in?" >&2; exit 1; }
v4l2-ctl -d "$NODE" --set-parm=15 >/dev/null 2>&1 || true   # sensor rate; ffmpeg decimates to $FPS
CAM_EXPOSURE="${CAM_EXPOSURE:-232}"; CAM_WBTEMP="${CAM_WBTEMP:-4600}"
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
if ! apply_lock; then sleep 1; apply_lock || { echo "cam_film: camera lock failed — refusing an unlocked recording" >&2; exit 2; }; fi
sleep 0.5
OUT="${2:-$CAMDIR/film-$(date -u +%Y%m%dT%H%M%SZ)-${FPS}fps.avi}"
# Timing anchor for filmed validations (item 5): the instant the recorder starts,
# so frame times can be mapped to the wall clock (first frame adds ffmpeg init).
echo "film_start_epoch=$(date -u +%s.%3N)"
# -an: no audio, ever. MJPG in AVI (all-intra): robust + frame-exact for analysis.
timeout $(( DUR + 30 )) ffmpeg -hide_banner -loglevel error -f v4l2 -input_format "$FMT" \
  -video_size "$SIZE" -framerate 15 -i "$NODE" -vf "fps=$FPS" -an -c:v mjpeg -q:v 5 -t "$DUR" -y "$OUT"
echo "$OUT"