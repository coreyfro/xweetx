#!/usr/bin/env python3
"""One row per wall run (fill.py --apps 60) out of its own CSVs, for the table
beside K67 and K70 (A-425 section 6). The CSVs must already be in the folder
(series.py fetches them there). Usage:

    python3 wall-table.py FOLDER run [run ...]

    zygote13        stands for FOLDER/zygote13-fill.csv, -watch.csv, -facts.txt

Numbers come from the CSVs only, by this script, never by hand (A-412). Per run
it reports: apps opened; the first visit over 10 s that is not TurtleBlocks'
first draw (the known slow first draw, always at open=4, always before the
wall); the first death (first ENDED or RESCUE in the watch log that is not
fill.py or watch.py itself); the longest silence (the biggest `screen` value);
zram's data and uses at that death and at the end, and the fullest moment
(`data` over the disksize from the run's own /proc/swaps line); and the OOM
kills. Exit 0: every run found. 1: a file missing.
"""
import csv
import os
import re
import sys

TURTLE = 'org.laptop.TurtleArtActivity'          # TurtleBlocks
RUNNERS = ('memlimit/fill.py', 'memlimit/watch.py')


def read(folder, run, part):
    path = os.path.join(folder, '%s-%s' % (run, part))
    with open(path, errors='replace') as file:
        return file.read()


def fill_rows(folder, run):
    return list(csv.DictReader(
        line for line in read(folder, run, 'fill.csv').splitlines()
        if line and line[0] != '#'))


def watch(folder, run):
    """(rows, comment events): rows are dicts, events are (uptime, text)."""
    rows, events = [], []
    for line in read(folder, run, 'watch.csv').splitlines():
        if line.startswith('#'):
            m = re.match(r'#\s*(\d+)\s+(ENDED|RESCUE|REBOOT):\s*(.*)', line)
            if m:
                events.append((int(m.group(1)), m.group(2), m.group(3)))
        elif line:
            rows.append(line)
    return list(csv.DictReader(rows)), events


def facts_disksize(folder, run):
    """The zram0 disksize (kB) from the run's own /proc/swaps capture."""
    for line in read(folder, run, 'facts.txt').splitlines():
        parts = line.split()
        if len(parts) >= 3 and 'zram' in parts[0]:
            return int(parts[2])
    return 0


def at_time(rows, uptime):
    """The last watch row at or before `uptime`."""
    best = None
    for row in rows:
        try:
            t = int(float(row['uptime']))
        except (KeyError, ValueError):
            continue
        if t <= uptime and (best is None or t >= int(float(best['uptime']))):
            best = row
    return best


def analyse(folder, run):
    fills, (watches, events) = fill_rows(folder, run), watch(folder, run)
    opens = [r for r in fills if r['what'] == 'open']
    gone = [r for r in fills if r['what'] == 'gone']
    extras = [r for r in fills if r['what'] == 'extra']
    visits = [r for r in fills if r['what'] == 'visit' and r['seconds']]
    slow = [v for v in visits if float(v['seconds']) > 10]
    turtle_first = next((v for v in visits if v['app'] == TURTLE), None)
    first_slow = next((v for v in slow
                       if not (turtle_first and v is turtle_first)), None)

    deaths = [(t, kind, rest) for t, kind, rest in events
              if not any(r in rest for r in RUNNERS)]
    first = deaths[0] if deaths else None
    open_at = None
    if first:
        t = first[0]
        open_at = (sum(1 for r in opens if int(float(r['uptime'])) <= t)
                   - sum(1 for r in gone if int(float(r['uptime'])) <= t))

    # The screen column is the last XSync's duration, or ">N" while the screen
    # has not answered for N seconds (watch.py): the silences are the ">N"s.
    silences = []
    for r in watches:
        s = r['screen']
        if s and s.startswith('>'):
            try:
                silences.append((int(float(r['uptime'])), int(s[1:])))
            except ValueError:
                pass
    longest = max(silences, key=lambda s: s[1]) if silences else None
    oom_last = int(watches[-1]['oom_kills']) if watches else 0
    oom_first = next((int(float(r['uptime'])) for r in watches
                      if int(r['oom_kills']) > 0), None)

    disk = facts_disksize(folder, run)
    at = at_time(watches, first[0]) if first else (watches[-1] if watches else None)
    data = [r for r in watches if r['zram_data_kb']]
    fullest = max(data, key=lambda r: int(r['zram_data_kb'])) if data else None

    def kb(row, col):
        return int(row[col]) if row and row[col] else 0

    return {
        'run': run, 'disk': disk,
        'opened': len(opens), 'extras': len(extras), 'gone': len(gone),
        'nslow': len(slow),
        'firstslow': ('none' if not first_slow else
                      '%s: open=%s at t=%s, took %s s' % (first_slow['app'],
                       first_slow['open'], first_slow['uptime'],
                       first_slow['seconds'])),
        'firstdeath': ('none' if not first else
                       't=%d %s: %s (open=%s)' % (first[0], first[1],
                        first[2][:60], open_at)),
        'longest': ('screen silent %d s at t=%d' % (longest[1], longest[0]))
        if longest else 'none over 1 s',
        'zram_at_death': ('data %d kB / uses %d kB (avail %d, swap_free %d)'
                          % (kb(at, 'zram_data_kb'), kb(at, 'zram_uses_kb'),
                             kb(at, 'available_kb'), kb(at, 'swap_free_kb'))
                          if at else 'no row'),
        'fullest': ('%d kB = %d%% of %d kB, at t=%s'
                    % (int(fullest['zram_data_kb']),
                       100 * int(fullest['zram_data_kb']) // disk if disk else 0,
                       disk, fullest['uptime']) if fullest and disk else 'n/a'),
        'zram_end': ('data %d kB / uses %d kB' % (
            kb(watches[-1], 'zram_data_kb'), kb(watches[-1], 'zram_uses_kb'))
            if watches else 'no row'),
        'oom': '%d (first at t=%s)' % (oom_last, oom_first)
               if oom_first else '%d' % oom_last,
        'n_deaths': len(deaths),
    }


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    folder, runs = sys.argv[1], sys.argv[2:]
    print('| run | zram disksize | apps opened | first >10 s visit, not TB first draw'
          ' | first death | longest silence | zram data/uses at death'
          ' | fullest zram | OOM kills |')
    print('|---|---|---|---|---|---|---|---|---|')
    missing = 0
    for run in runs:
        for part in ('fill.csv', 'watch.csv', 'facts.txt'):
            if not os.path.exists(os.path.join(folder, '%s-%s' % (run, part))):
                print('MISSING: %s/%s-%s' % (folder, run, part))
                missing = 1
        if missing:
            continue
        a = analyse(folder, run)
        print('| %s | %d kB | %d (+%d extra) | %d over 10 s: %s | %s | %s'
              ' | %s | %s | %s |' % (a['run'], a['disk'], a['opened'],
              a['extras'], a['nslow'], a['firstslow'], a['firstdeath'],
              a['longest'], a['zram_at_death'], a['fullest'], a['oom']))
    return missing


if __name__ == '__main__':
    sys.exit(main())