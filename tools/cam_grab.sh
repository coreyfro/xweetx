#!/bin/bash
# cam_grab.sh — single still from the bench camera (Instruction 40, item 3).
# PRIVACY: ONE frame per invocation; no loop, no stream, no recording, no audio.
# Frames land in ~/Build/Apps/artifacts/cam/ — NEVER in the repo. Cropped stills
# enter reports only after owner approval via reports/HERMES-STATUS.md.
# The camera node is re-resolved by USB id every run (a replug changes /dev/videoN);
# locked settings are re-applied after resolution (cameras reset them on replug).
# Locked settings (recorded 2026-12-12, report reports/bench-camera-2026-12-12.md):
#   H264 USB Camera 05a3:9422, MJPG 1920x1080 @ 15 fps (overrides: CAM_SIZE/CAM_FMT/CAM_FPS)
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
OUT="${1:-$CAMDIR/$(date -u +%Y%m%dT%H%M%SZ)-${NODE##*/}.png}"
timeout 25 ffmpeg -hide_banner -loglevel error -f v4l2 -input_format "$FMT" \
  -video_size "$SIZE" -i "$NODE" -frames:v 1 -y "$OUT"
echo "$OUT"