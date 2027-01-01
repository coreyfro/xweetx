"""Four small jobs, seconds of processor time each. Run by compare.py."""
import sys
import time


def loop():
    return sum(i * i for i in range(SIZE * 10))


class Point:
    __slots__ = ('x', 'y')

    def __init__(self, x, y):
        self.x = x
        self.y = y

    def add(self, other):
        return Point(self.x + other.x, self.y + other.y)


def objects():
    here, step = Point(0, 0), Point(1, 2)
    for _ in range(SIZE * 2):
        here = here.add(step)


def text():
    seen = {}
    for i in range(SIZE * 2):
        key = 'k%d' % (i % 5000)
        seen[key] = seen.get(key, 0) + len(key.split('k'))


def parse():
    compile(SOURCE, 'x', 'exec')


SIZE = int(sys.argv[1])
SOURCE = '\n'.join('def f%d(a, b=%d):\n    return [a + b * i for i in range(%d) if i %% 3]' % (i, i, i)
                   for i in range(SIZE // 100))
for job in (loop, objects, text, parse):
    start = time.process_time()
    job()
    print(job.__name__, '%.3f' % (time.process_time() - start))
