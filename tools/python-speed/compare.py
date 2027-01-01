#!/usr/bin/env python3
"""Which Python is fastest here? Every way runs in turn, in a new order each round; medians are printed.

    compare.py FOLDER [--rounds 5] [--size 10000] [--sugar] [--lib /usr/lib/python3.14]

FOLDER holds one folder per way (build.sh), each with `python` and perhaps `libpython3.14.so.1.0`. Nothing is installed
or changed: on an XO, FOLDER is in /tmp. --sugar also times `import sugar3.activity.activity` (needs Sugar running).
"""
import argparse
import collections
import os
import random
import statistics
import subprocess
import time

p = argparse.ArgumentParser()
p.add_argument('folder')
p.add_argument('--rounds', type=int, default=5)
p.add_argument('--size', type=int, default=10000)
p.add_argument('--sugar', action='store_true')
p.add_argument('--lib', default='/usr/lib/python3.14')
a = p.parse_args()

here = os.path.dirname(os.path.abspath(__file__))
order = ['ship', 'switch', 'static', 'nopie', 'trained', 'plain']
ways = [w for w in order if os.path.exists(f'{a.folder}/{w}/python')]
times = collections.defaultdict(list)


def run(way, *args):
    env = dict(os.environ, LD_LIBRARY_PATH=f'{a.folder}/{way}', PYTHONHOME='/usr', PYTHONDONTWRITEBYTECODE='1')
    if a.lib != '/usr/lib/python3.14':                       # a try on another computer, without Sugar
        env.pop('PYTHONHOME')
        env['PYTHONPATH'] = a.lib
        args = ('-S',) + args
    start = time.monotonic()
    done = subprocess.run([f'{a.folder}/{way}/python', *args], env=env, capture_output=True, text=True)
    if done.returncode:
        raise SystemExit(f'{way}: {done.stderr[-800:]}')
    return done.stdout, time.monotonic() - start


random.seed(1)
for _ in range(a.rounds):
    for way in random.sample(ways, len(ways)):
        for line in run(way, f'{here}/bench.py', str(a.size))[0].splitlines():
            job, seconds = line.split()
            times[job, way].append(float(seconds))
        times['start', way].append(sum(run(way, '-c', 'pass')[1] for _ in range(5)))
        if a.sugar:
            times['sugar', way].append(run(way, '-c', 'import sugar3.activity.activity')[1])

print('seconds, median of %d (fastest to slowest); start = five starts' % a.rounds)
for job in dict.fromkeys(job for job, _ in times):
    first = statistics.median(times[job, ways[0]])
    for way in ways:
        t = times[job, way]
        m = statistics.median(t)
        print(f'{job:8} {way:8} {m:7.3f}  ({min(t):.3f} to {max(t):.3f})  {100 * (m / first - 1):+5.1f} %')
