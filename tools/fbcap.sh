#!/usr/bin/env bash
# fbcap.sh [name] — capture the XO framebuffer while X runs and decode it to PNG.
# Usage: fbcap.sh name  -> prints path to ~/Build/Apps/artifacts/cam/<name>.png
# FORMAT (A-61, 2026-12-15): X runs at depth 24, so fb0 holds 1200x900 XRGB8888, stride 4800, 4,320,000 bytes
# per frame. The 2026-12-13 "fix" decoded it as RGB565 from sysfs's stale 16 bpp (the console's mode) and read only
# 2,160,000 bytes, i.e. the top 450 rows as stripes (Q-K1-1). Decoding is now tools/fb2png.py.
set -e
NAME="${1:-fbcap}"
SCRATCH=/home/skorpin/.hermes/cache/scratch
OUT="$HOME/Build/Apps/artifacts/cam/$NAME.png"
mkdir -p "$HOME/Build/Apps/artifacts/cam"
ssh -o ConnectTimeout=8 root@192.168.3.152 'dd if=/dev/fb0 bs=4320000 count=1 2>/dev/null' > "$SCRATCH/fb.raw"
python3 "$(dirname "$0")/fb2png.py" "$SCRATCH/fb.raw" "$OUT" >/dev/null
echo "$OUT"
