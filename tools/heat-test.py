#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""How hot does this computer get while its language model works?

    heat-test.py [MINUTES] [SERVER]      (10, http://127.0.0.1:8080)

Sends the model server two questions at a time and prints temperature, power
and clock speeds every 15 seconds, then a summary. Ctrl+C ends it early, with
the summary. It reads Linux's sensors and changes nothing. Made for computers
with an AMD processor.
"""
import glob
import json
import os
import shutil
import sys
import threading
import time
import urllib.request

QUESTION = ('Explain in detail, step by step and with examples, how a %s '
            'works. Write at least 2000 words.')
THINGS = ['refrigerator', 'bicycle', 'sailing boat', 'piano', 'telescope',
          'steam engine', 'clock', 'paper mill', 'lighthouse', 'windmill']
tokens, errors = [], []
stop = threading.Event()


def read(path):
    try:
        with open(path) as file:
            return file.read().strip()
    except OSError:
        return ''


def sensors():
    """(hottest in C, power in W, processor in GHz, graphics in MHz)"""
    hot, watts, graphics = [], [], []
    for chip in glob.glob('/sys/class/hwmon/hwmon*'):
        if read(chip + '/name') not in ('k10temp', 'amdgpu', 'coretemp'):
            continue
        hot += [int(read(f)) / 1000 for f in glob.glob(chip + '/temp*_input')
                if read(f).isdigit()]
        watts += [int(read(f)) / 1e6 for name in ('average', 'input')
                  for f in glob.glob(chip + '/power*_' + name)
                  if read(f).isdigit()]
        graphics += [int(read(f)) / 1e6
                     for f in glob.glob(chip + '/freq1_input')
                     if read(f).isdigit()]
    clocks = [int(read(f)) / 1e6 for f in glob.glob(
        '/sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq')
        if read(f).isdigit()]
    return (max(hot, default=0), max(watts, default=0),
            sum(clocks) / len(clocks) if clocks else 0,
            max(graphics, default=0))


def ask(server, model, number):
    while not stop.is_set():
        thing = THINGS[number % len(THINGS)]
        number += 2
        body = {'model': model, 'max_tokens': 3000,
                'messages': [{'role': 'user', 'content': QUESTION % thing}]}
        request = urllib.request.Request(
            server + '/v1/chat/completions', json.dumps(body).encode(),
            {'Content-Type': 'application/json'})
        try:
            with urllib.request.urlopen(request, timeout=900) as answer:
                usage = json.load(answer).get('usage', {})
            tokens.append(usage.get('completion_tokens', 0))
        except (OSError, ValueError) as error:
            errors.append(str(error))
            stop.wait(5)


def about():
    for line in read('/etc/os-release').splitlines():
        if line.startswith('PRETTY_NAME='):
            print('system:    ' + line.split('=', 1)[1].strip('"'))
    for line in read('/proc/cpuinfo').splitlines():
        if line.startswith('model name'):
            print('processor: %s, %d threads'
                  % (line.split(':', 1)[1].strip(), os.cpu_count()))
            break
    memory = {line.split(':')[0]: int(line.split()[1]) / 1048576
              for line in read('/proc/meminfo').splitlines()}
    print('memory:    %.0f GB, %.0f GB free'
          % (memory['MemTotal'], memory['MemAvailable']))
    print('disk:      %.0f GB free'
          % (shutil.disk_usage(os.path.expanduser('~')).free / 1e9))
    print('kvm:       ' + ('yes' if os.access('/dev/kvm', os.R_OK | os.W_OK)
                           else 'not for this user'))


def main():
    minutes = float(sys.argv[1]) if len(sys.argv) > 1 else 10
    server = sys.argv[2] if len(sys.argv) > 2 else 'http://127.0.0.1:8080'
    try:
        with urllib.request.urlopen(server + '/v1/models', timeout=10) as page:
            model = json.load(page)['data'][0]['id']
    except (OSError, ValueError, LookupError) as error:
        sys.exit('No model answers at %s (%s). Start it first.'
                 % (server, error))
    about()
    print('model:     %s\n' % model)
    before = sensors()
    if not before[0]:
        sys.exit('No temperature sensor found.')
    print('before the test: %.0f C, %.0f W' % before[:2])
    for number in (0, 1):
        threading.Thread(target=ask, args=(server, model, number),
                         daemon=True).start()
    start, seen = time.time(), []
    try:
        while time.time() - start < minutes * 60:
            time.sleep(min(15, minutes * 60))
            seen.append(sensors())
            print('%5.1f min  %3.0f C  %5.1f W  processor %.1f GHz  '
                  'graphics %4.0f MHz'
                  % (((time.time() - start) / 60,) + seen[-1]), flush=True)
            if len(errors) > 4 and not tokens:
                break
    except KeyboardInterrupt:
        print()
    stop.set()
    if not seen:
        sys.exit('Stopped before the first reading.')
    passed, late = time.time() - start, seen[len(seen) // 2:]
    print('\nhottest: %.0f C' % max(row[0] for row in seen))
    print('second half, on average: %.0f C, %.1f W, processor %.1f GHz, '
          'graphics %.0f MHz' % tuple(
              sum(row[i] for row in late) / len(late) for i in range(4)))
    print('answers finished: %d, together %d tokens in %.0f s: %.0f a second'
          % (len(tokens), sum(tokens), passed, sum(tokens) / passed))
    if errors:
        print('%d requests failed, the last one: %s'
              % (len(errors), errors[-1]))


if __name__ == '__main__':
    main()
