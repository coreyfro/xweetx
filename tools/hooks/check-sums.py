#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Refuse checksums that were typed instead of copied (A-412).

    check-sums.py COMMIT-RANGE

A language model that has only the first eight digits of a SHA-256 sum in
front of it sometimes makes up the other 56. Such a sum begins like a real one
and then goes on differently, which never happens by chance. So: a new sum in
the pushed commits must not share its first eight digits with another sum in
the project, or with the real sum of a file in it.
"""
import collections
import hashlib
import re
import subprocess
import sys

SUM = re.compile(rb'(?<![0-9a-fA-F])[0-9a-f]{64}(?![0-9a-fA-F])')


def git(*words, data=None):
    return subprocess.run(('git',) + words, input=data, check=True,
                          stdout=subprocess.PIPE).stdout


def blobs(names):
    """The contents behind the object NAMES, read in one go."""
    out = git('cat-file', '--batch', data=b'\n'.join(names) + b'\n')
    at = 0
    while at < len(out):
        end = out.index(b'\n', at)
        size = int(out[at:end].split()[2])
        yield out[end + 1:end + 1 + size]
        at = end + size + 2


def main():
    diff = git('log', '-p', '--text', '--format=', *sys.argv[1:])
    new = set()
    for line in diff.split(b'\n'):
        if line.startswith(b'+'):
            new.update(SUM.findall(line))
    if not new:
        return 0
    known = collections.defaultdict(set)
    tip = sys.argv[1].split('..')[-1]
    names = [line.split()[2] for line in git('ls-tree', '-r', tip).split(b'\n')
             if line.split()[1:2] == [b'blob']]
    for content in blobs(names):
        for found in SUM.findall(content):
            known[found[:8]].add(found)
        real = hashlib.sha256(content).hexdigest().encode()
        known[real[:8]].add(real)
    bad = [s for s in sorted(new) if len(known[s[:8]] | {s}) > 1]
    for s in bad:
        print('pre-push: checksum %s begins like another one and then differs:'
              % s.decode(), file=sys.stderr)
        for other in sorted(known[s[:8]] - {s}):
            print('          %s' % other.decode(), file=sys.stderr)
    if bad:
        print('pre-push: one of them was not copied. Nothing was pushed. '
              'Read A-412.', file=sys.stderr)
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
