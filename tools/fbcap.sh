#!/usr/bin/env bash
# fbcap.sh [name] — capture XO framebuffer, decode (600x900@32bpp -> 1200x900), save PNG.
# Usage: fbcap.sh name  -> prints path to ~/Build/Apps/artifacts/cam/<name>.png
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
    for x in range(600):
        b = raw[base+4*x]; g = raw[base+4*x+1]; r = raw[base+4*x+2]
        o = (y*1200 + 2*x)*3
        out[o] = r; out[o+1] = g; out[o+2] = b
        out[o+3] = r; out[o+4] = g; out[o+5] = b
open(sys.argv[2],'wb').write(b'P6\n1200 900\n255\n'+bytes(out))
EOF
ffmpeg -y -loglevel error -i "$SCRATCH/fb-decoded.ppm" "$OUT"
echo "$OUT"