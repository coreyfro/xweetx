#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Find a word that should not be there in a dump of a VM's memory (N74).

    echo 'pmemsave 0 0x10000000 "/full/path/ram.bin"' | socat - UNIX:mon.sock
    memscan.py ram.bin [--word 0x80000000] [--clean DIR_OR_FILE ...]

pmemsave only reads: the VM keeps running (it pauses for a moment). Prints how
often the word is at each place in a page, the page numbers (PFN) that start
with it, and, with --clean, which pages are a page of a clean file but for a
few words, wherever in memory they are.
"""
import argparse
import os
import struct
import sys
from collections import Counter

PG = 4096


def files(paths):
    for path in paths:
        if os.path.isfile(path):
            yield path
        for top, _, names in os.walk(path):
            for name in names:
                full = os.path.join(top, name)
                if os.path.isfile(full) and not os.path.islink(full):
                    yield full


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('dump')
    ap.add_argument('--word', type=lambda s: int(s, 0), default=0x80000000)
    ap.add_argument('--clean', nargs='*', default=[])
    a = ap.parse_args()
    ram = open(a.dump, 'rb').read()
    want = struct.pack('<I', a.word)

    places, starts, at = Counter(), [], ram.find(want)
    while at >= 0:
        if at % 4 == 0:
            places[at % PG] += 1
            if at % PG == 0:
                starts.append(at // PG)
        at = ram.find(want, at + 1)
    total = sum(places.values())
    print('%d pages; word %08x at %d aligned places' % (
        len(ram) // PG, a.word, total))
    print('at the start of a page: %d; the usual count for one place: %.2f' % (
        places[0], (total - places[0]) / (PG / 4 - 1)))
    print('most often at:', ', '.join('+%d (%d)' % p
                                      for p in places.most_common(6)))
    for pfn in starts:
        page = ram[pfn * PG:pfn * PG + PG]
        rest = page[4:].count(0)
        before = ram[pfn * PG - 4:pfn * PG].hex() if pfn else '-'
        print('pfn %6d (%05x)  next words %s  zeros %3d %%  word before %s' % (
            pfn, pfn, page[4:16].hex(' ', 4), 100 * rest // (PG - 4), before))

    # A clean page is known by its second half or its first (without word 0).
    know = {}
    for path in files(a.clean):
        with open(path, 'rb') as f:
            data = f.read()
        for off in range(0, len(data) - PG + 1, PG):
            page = data[off:off + PG]
            if page.count(0) < PG * 0.9:
                know.setdefault(page[2048:], (path, off, page))
                know.setdefault(page[4:2048], (path, off, page))
    if a.clean:
        same = 0
        for at in range(0, len(ram) - PG + 1, PG):
            page = ram[at:at + PG]
            hit = know.get(page[2048:]) or know.get(page[4:2048])
            if not hit:
                continue
            path, off, clean = hit
            if page == clean:
                same += 1
                continue
            diff = [i for i in range(0, PG, 4)
                    if page[i:i + 4] != clean[i:i + 4]]
            if len(diff) <= 16:
                print('DAMAGED pfn %d = %s at %d: %s' % (
                    at // PG, path, off, ', '.join('+%d %s->%s' % (
                        i, clean[i:i + 4].hex(), page[i:i + 4].hex())
                        for i in diff)))
        print('%d pages hold a clean file page unchanged' % same)


if __name__ == '__main__':
    sys.exit(main())
