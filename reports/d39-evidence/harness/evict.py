#!/usr/bin/env python3
"""Evict a file's clean pages from the host page cache (POSIX_FADV_DONTNEED).

Cold-cache prep for D39: best-effort; run `sync` first so freshly written
pages are clean and evictable. POSIX fadvise never reports failure when it
cannot evict, so the driver logs the attempt, not a guarantee.
"""
import os
import sys

if len(sys.argv) != 2:
    print("usage: evict.py <file>", file=sys.stderr)
    sys.exit(2)

path = sys.argv[1]
if not os.path.isfile(path):
    print(f"evict: not a file: {path}", file=sys.stderr)
    sys.exit(1)

fd = os.open(path, os.O_RDONLY)
try:
    os.posix_fadvise(fd, 0, 0, os.POSIX_FADV_DONTNEED)
    print(f"evict: DONTNEED issued for {path} ({os.fstat(fd).st_size} bytes)")
finally:
    os.close(fd)