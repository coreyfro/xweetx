#!/usr/bin/env bash
# fbcap.sh [name] — capture XO framebuffer, decode (1200x900@16bpp RGB565 -> PNG), save PNG.
# Usage: fbcap.sh name  -> prints path to ~/Build/Apps/artifacts/cam/<name>.png
# FIX 2026-12-13 (07:00 run): the original decode assumed 600x900@32bpp BGR and
# duplicated pixels 2x-wide; the real fb0 on the v0.1 card is 1200x900@16bpp
# (RGB565 LE, stride 2400 -- /sys/class/graphics/fb0/{bits_per_pixel,virtual_size,stride}).
# Total bytes coincide (2,160,000), so geometry stayed ~1:1 but every colour was
# garbage (adjacent RGB565 pixels smeared into fake BGR triples -- the "halftone"
# look). Decode now reads the true format. Coordinates in the PNG are 1:1 with X.
set -e
NAME="${1:-fbcap}"
SCRATCH=/home/skorpin/.hermes/cache/scratch
OUT="$HOME/Build/Apps/artifacts/cam/$NAME.png"
mkdir -p "$HOME/Build/Apps/artifacts/cam"
ssh -o ConnectTimeout=8 root@192.168.3.152 'dd if=/dev/fb0 bs=2160000 count=1 2>/dev/null' > "$SCRATCH/fb.raw"
python3 - "$SCRATCH/fb.raw" "$SCRATCH/fb-decoded.ppm" <<'EOF'
import sys
raw = open(sys.argv[1],'rb').read()
out = bytearray(1200*900*3)
for y in range(900):
    base = y*2400
    row = (y*1200)*3
    for x in range(1200):
        v = raw[base+2*x] | (raw[base+2*x+1] << 8)   # RGB565, little-endian
        o = row + 3*x
        out[o]   = (v >> 11) << 3                     # R5 -> R8
        out[o+1] = ((v >> 5) & 0x3F) << 2             # G6 -> G8
        out[o+2] = (v & 0x1F) << 3                    # B5 -> B8
open(sys.argv[2],'wb').write(b'P6\n1200 900\n255\n'+bytes(out))
EOF
ffmpeg -y -loglevel error -i "$SCRATCH/fb-decoded.ppm" "$OUT"
echo "$OUT"