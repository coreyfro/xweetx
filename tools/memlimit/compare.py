#!/usr/bin/env python3
"""One table out of several runs of "fill.py --steps": how quick the machine is
while its memory runs out, side by side for two or more ways of doing things.

    compare.py plain=plain1 zygote=zygote1 plain=plain2 zygote=zygote2

"plain1" stands for the files plain1-fill.csv and plain1-watch.csv. Runs with
the same name before the "=" are put together: the table shows their median and,
in brackets, the smallest and largest value of all.
"""
import csv
import statistics
import sys


def rows(name):
    with open(name) as file:
        return list(csv.DictReader(line for line in file if line[0] != '#'))


def levels(run):
    """MB held -> what was measured while so much was held"""
    found, here = {}, None
    for row in rows(run + '-fill.csv'):
        what, seconds = row['what'], row['seconds']
        if what == 'level':
            here = found[int(float(seconds))] = {
                'switch': [], 'open': [], 'free': [], 'zram': [],
                'from': float(row['uptime'])}
        elif what == 'note' and here is not None:
            here['to'] = float(row['uptime'])
            break
        elif here is None or not seconds:
            continue
        elif what == 'visit':
            here['switch'].append(float(seconds))
        elif what == 'extra':
            here['open'].append(float(seconds))
        elif what == 'ready' and here['open']:
            here['open'][-1] += float(seconds)
    starts = [level['from'] for level in found.values()][1:] + [1e12]
    watched = rows(run + '-watch.csv')
    for level, end in zip(found.values(), starts):
        end = level.pop('to', end)
        for row in watched:
            if level['from'] <= float(row['uptime']) < end:
                level['free'].append(int(row['available_kb']) / 1024)
                level['zram'].append(int(row['zram_data_kb']) / 1024)
    return found


def show(values, digits=1):
    if not values:
        return '-'
    text = '%.*f' % (digits, statistics.median(values))
    if len(values) > 1:
        text += ' (%.*f to %.*f)' % (digits, min(values), digits, max(values))
    return text


def main():
    if len(sys.argv) < 2 or '=' not in sys.argv[1]:
        sys.exit(__doc__)
    ways = {}
    for argument in sys.argv[1:]:
        way, run = argument.split('=', 1)
        ways.setdefault(way, []).append(levels(run))
    print('| MB held | way | runs | switch to an app, s | open one more, s '
          '| memory free, MB | in zram, MB |')
    print('|---|---|---|---|---|---|---|')
    for held in sorted({h for runs in ways.values() for run in runs
                        for h in run}):
        for way, runs in ways.items():
            here = [run[held] for run in runs if held in run]
            every = {key: [value for run in here for value in run[key]]
                     for key in ('switch', 'open', 'free', 'zram')}
            print('| %d | %s | %d | %s | %s | %s | %s |' % (
                held, way, len(here), show(every['switch']),
                show(every['open']), show(every['free'], 0),
                show(every['zram'], 0)))


if __name__ == '__main__':
    main()
