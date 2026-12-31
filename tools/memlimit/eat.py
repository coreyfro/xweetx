#!/usr/bin/env python3
"""A greedy app: takes memory, a bit every second, until somebody stops it.

    eat.py [MB per second, default 4] [hard|easy]

hard  data that cannot be compressed, like photos or sound (default)
easy  data that compresses to about a third, like text

It writes to every page of its memory again and again, so nothing of it can stay
packed away. That is the hard case on purpose. fill.py starts it; by hand run
it as the user "olpc", never as root: it has to be an ordinary program.
"""
import os
import sys
import time

BLOCK = 1024 * 1024
PAGE = 4096


def block(kind):
    if kind == 'hard':
        return os.urandom(BLOCK)
    return b''.join(os.urandom(PAGE // 3).ljust(PAGE, b'x')
                    for _ in range(BLOCK // PAGE))


def main():
    with open('/proc/self/oom_score_adj', 'w') as score:
        score.write('300')      # what Sugar gives every activity
    speed = int(sys.argv[1]) if len(sys.argv) > 1 else 4
    data = block(sys.argv[2] if len(sys.argv) > 2 else 'hard')
    mark = bytes(BLOCK // PAGE)
    taken = []
    while True:
        started = time.monotonic()
        taken += [bytearray(data) for _ in range(speed)]
        print('%.0f s: %d MB' % (time.clock_gettime(time.CLOCK_BOOTTIME),
                                 len(taken)), flush=True)
        while time.monotonic() - started < 1:
            for part in taken:
                part[::PAGE] = mark
            time.sleep(0.1)


if __name__ == '__main__':
    main()
