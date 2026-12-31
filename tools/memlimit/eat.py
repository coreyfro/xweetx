#!/usr/bin/env python3
"""A greedy app: takes memory, a bit every second, until somebody stops it.

    eat.py [MB per second, default 4] [hard|easy] [--wait]

hard  data that cannot be compressed, like photos or sound (default)
easy  data that compresses to about a third, like text

--wait  takes nothing by itself, but that many MB for every line it reads

It writes to every page of its memory again and again, so nothing of it can stay
packed away. That is the hard case on purpose. fill.py starts it; by hand run
it as the user "olpc", never as root: it has to be an ordinary program.
"""
import os
import select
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
    wait = '--wait' in sys.argv
    words = [word for word in sys.argv[1:] if word != '--wait']
    speed = int(words[0]) if words else 4
    data = block(words[1] if len(words) > 1 else 'hard')
    mark = bytes(BLOCK // PAGE)
    taken = []
    while True:
        started = time.monotonic()
        if not wait or select.select([sys.stdin], [], [], 0)[0]:
            if wait and not os.read(0, 5):
                break                       # nobody there any more
            taken += [bytearray(data) for _ in range(speed)]
            print('%.0f s: %d MB' % (time.clock_gettime(time.CLOCK_BOOTTIME),
                                     len(taken)), flush=True)
        while time.monotonic() - started < 1:
            for part in taken:
                part[::PAGE] = mark
            time.sleep(0.1)


if __name__ == '__main__':
    main()
