#!/usr/bin/env python3
"""fbcrop.py RAW PNG X0 Y0 W H [--bpp 16] -- a crop of a raw XO framebuffer dump; a wrapper around fb2png.py.

See fb2png.py for the format (X running: 32 bpp XRGB8888, stride 4800; A-61). The cron-1030 F1 evidence was cut
from a 16-bpp misdecode, so the "rendered toolbar vs AT-SPI extents" mismatch it showed is void.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fb2png  # noqa: E402

if __name__ == '__main__':
    a = sys.argv[1:]
    if len(a) < 6:
        print(__doc__, file=sys.stderr)
        sys.exit(2)
    sys.exit(fb2png.main(a[:2] + ['--crop'] + a[2:6] + a[6:]))
