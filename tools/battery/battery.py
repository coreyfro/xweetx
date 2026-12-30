#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Run the release battery: every test in a list, several rounds, one result sheet.

    battery.py LIST OUTDIR [NAME=VALUE ...] [--rounds N] [--only STAGE] [--redo]

Each line of LIST is one test:

    stage | name | rounds | minutes | command

"rounds" is how often it runs (--rounds sets it for all tests that run more
than once), "minutes" the time after which it is stopped and counts as failed.
$NAME in a command is replaced by the VALUE given above; the command also sees
OUT, a folder of its own.

A test says how it went by its exit status: 0 passed, 77 couldn't run (no such
machine, tool missing), anything else failed. The rounds go round the whole
list, so that a test also runs after all the others.

Everything a test prints goes into OUTDIR. This program writes the sheet,
RESULT.md, from what it saw itself; nobody fills it in by hand. Started again
with the same OUTDIR it goes on where it was stopped. Exit status: 0 only if
every test passed in every round.
"""
import argparse
import hashlib
import json
import os
import signal
import string
import subprocess
import sys
import time

PASSED, FAILED, NOT_RUN = 'passed', 'FAILED', 'not run'


def read_list(path):
    tests = []
    for number, line in enumerate(open(path), 1):
        line = line.strip()
        if not line or line.startswith('#'):
            continue
        parts = [part.strip() for part in line.split('|', 4)]
        if len(parts) != 5 or not (parts[2] + parts[3]).isdigit():
            sys.exit('%s, line %d: need stage | name | rounds | minutes | '
                     'command' % (path, number))
        tests.append(dict(stage=parts[0], name=parts[1], rounds=int(parts[2]),
                          minutes=int(parts[3]), command=parts[4]))
    names = [test['name'] for test in tests]
    if len(set(names)) != len(names):
        sys.exit('%s: two tests have the same name' % path)
    return tests


def run(test, number, outdir, values):
    label = '%s-%d' % (test['name'], number)
    folder = os.path.join(outdir, label)
    os.makedirs(folder, exist_ok=True)
    log = os.path.join(outdir, label + '.log')
    command = string.Template(test['command']).safe_substitute(values)
    start = time.time()
    with open(log, 'wb') as out:
        # a group of its own, so that a stopped test leaves nothing behind
        program = subprocess.Popen(
            ['bash', '-c', command], stdin=subprocess.DEVNULL, stdout=out,
            stderr=subprocess.STDOUT, start_new_session=True,
            env=dict(os.environ, OUT=os.path.abspath(folder)))
        try:
            status = program.wait(test['minutes'] * 60)
            note = 'exit %d' % status if status not in (0, 77) else ''
        except (subprocess.TimeoutExpired, KeyboardInterrupt) as stop:
            os.killpg(program.pid, signal.SIGKILL)
            program.wait()
            if isinstance(stop, KeyboardInterrupt):
                raise
            status, note = -1, 'stopped after %d min' % test['minutes']
    return dict(name=test['name'], round=number,
                result={0: PASSED, 77: NOT_RUN}.get(status, FAILED), note=note,
                seconds=round(time.time() - start, 1), command=command,
                log=os.path.basename(log),
                sha256=hashlib.sha256(open(log, 'rb').read()).hexdigest())


def sheet(tests, done, values, outdir):
    count = {PASSED: 0, FAILED: 0, NOT_RUN: 0}
    rows, trouble = [], []
    for test in tests:
        mine = [run for run in done if run['name'] == test['name']]
        for one in mine:
            count[one['result']] += 1
            if one['result'] != PASSED:
                trouble.append('- **%s**, round %d: %s%s, see `%s`' % (
                    one['name'], one['round'], one['result'],
                    one['note'] and ' (%s)' % one['note'], one['log']))
        good = sum(one['result'] == PASSED for one in mine)
        times = sorted(one['seconds'] for one in mine) or [0]
        rows.append('| %s | %s | %d of %d | %.0f to %.0f s |' % (
            test['stage'], test['name'], good, test['rounds'], times[0],
            times[-1]))
    wanted = sum(test['rounds'] for test in tests)
    green = count[PASSED] == wanted
    lines = ['# Release battery: %s' % ('PASSED' if green else 'NOT PASSED'),
             '',
             '%d runs wanted: %d passed, %d failed, %d could not run, '
             '%d still to do.' % (wanted, count[PASSED], count[FAILED],
                                  count[NOT_RUN], wanted - len(done)),
             '']
    lines += ['- %s: `%s`' % item for item in sorted(values.items())]
    lines += ['', '| Stage | Test | Passed | Time |', '|---|---|---|---|']
    lines += rows
    if trouble:
        lines += ['', '## What did not pass', ''] + trouble
    lines += ['', 'Written by `tools/battery/battery.py`, not by hand. Every '
              'command, time and log checksum: `runs.json`.', '']
    with open(os.path.join(outdir, 'RESULT.md'), 'w') as out:
        out.write('\n'.join(lines))
    return green


def main():
    parser = argparse.ArgumentParser(
        usage=__doc__.split('\n\n')[1].strip(), add_help=True)
    parser.add_argument('list')
    parser.add_argument('outdir')
    parser.add_argument('values', nargs='*')
    parser.add_argument('--rounds', type=int)
    parser.add_argument('--only')
    parser.add_argument('--redo', action='store_true',
                        help='run again what failed or could not run')
    given = parser.parse_args()
    values = dict(value.split('=', 1) for value in given.values)
    tests = read_list(given.list)
    for test in tests:
        if given.rounds and test['rounds'] > 1:
            test['rounds'] = given.rounds
    if given.only:
        tests = [test for test in tests if test['stage'] == given.only]
    if not tests:
        sys.exit('no tests to run')
    os.makedirs(given.outdir, exist_ok=True)
    record = os.path.join(given.outdir, 'runs.json')
    done = []
    if os.path.exists(record):
        kept = json.load(open(record))
        if kept['values'] != values:
            sys.exit('%s holds a battery for something else: %s'
                     % (given.outdir, kept['values']))
        done = [one for one in kept['runs']
                if not (given.redo and one['result'] != PASSED)]
    have = {(one['name'], one['round']) for one in done}
    for number in range(1, max(test['rounds'] for test in tests) + 1):
        for test in tests:
            if number > test['rounds'] or (test['name'], number) in have:
                continue
            one = run(test, number, given.outdir, values)
            print('%-8s %s, round %d, %.0f s %s' % (
                one['result'], one['name'], number, one['seconds'],
                one['note']), flush=True)
            done.append(one)
            with open(record + '.new', 'w') as out:
                json.dump(dict(values=values, runs=done), out, indent=1)
            os.replace(record + '.new', record)
            sheet(tests, done, values, given.outdir)
    names = {test['name'] for test in tests}
    green = sheet(tests, [one for one in done if one['name'] in names],
                  values, given.outdir)
    print(open(os.path.join(given.outdir, 'RESULT.md')).read())
    return 0 if green else 1


if __name__ == '__main__':
    sys.exit(main())
