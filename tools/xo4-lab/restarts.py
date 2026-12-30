#!/usr/bin/env python3
"""Does the XO-4 start every time? On the Pi, with the serial cable's log running:

    restarts.py [how many, 20] [folder for the logs]

Restarts it with restart.sh again and again and prints one line for each
start. An XO that isn't back after ten minutes ends the test. The first start
is the yardstick: "new" counts the lines of dmesg that weren't there then.
XO is the address (environment, else root@192.168.3.53).
"""
import os
import pathlib
import re
import subprocess
import sys
import time

XO = os.environ.get('XO', 'root@192.168.3.53')
HERE = pathlib.Path(__file__).resolve().parent
GIVE_UP = float(os.environ.get('GIVE_UP', 600))
SETTLED = 135                               # seconds after the start

LOOK = r'''
up=$(cut -d. -f1 /proc/uptime); [ $up -ge SETTLED ] || sleep $((SETTLED - up))
echo "wifi $(cat /sys/class/net/mlan0/carrier 2>/dev/null || echo 0)"
echo "battery $(cat /sys/class/power_supply/*/capacity 2>/dev/null | head -n 1)"
echo "sound $(grep -c OLPC_XO /proc/asound/cards)"
echo "waiting $(grep -c . /sys/kernel/debug/devices_deferred 2>/dev/null)"
cat /sys/class/input/event*/device/name | sort | sed 's/^/input /'
sed 's/^/screen /' /run/homewatch 2>/dev/null
ls /sys/fs/pstore | sed 's/^/pstore /'
dmesg | sed 's/^/dmesg /'
'''.replace('SETTLED', str(SETTLED))


def ssh(script, seconds):
    """Run SCRIPT on the XO. Returns its output, or None if that failed."""
    try:
        done = subprocess.run(
            ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=5', XO,
             'sh', '-s'], input=script, capture_output=True, text=True,
            errors='replace', timeout=seconds)
    except subprocess.TimeoutExpired:
        return None
    return done.stdout if done.returncode == 0 else None


def answers():
    return subprocess.run(['ping', '-c', '1', '-W', '1', XO.split('@')[-1]],
                          stdout=subprocess.DEVNULL).returncode == 0


def restart():
    """Restart the XO; return seconds until it answers, None if never."""
    begin = time.time()
    ssh((HERE / 'restart.sh').read_text(), 15)
    while answers():                        # still the old start
        if time.time() - begin > 60:
            sys.exit('it did not go down: restart.sh had no effect')
        time.sleep(1)
    while time.time() - begin < GIVE_UP:
        if answers():
            return time.time() - begin
        time.sleep(1)
    return None


def look():
    """Everything LOOK prints, as {word: [lines]}."""
    for _ in range(20):
        output = ssh(LOOK, SETTLED + 60)
        if output:
            break
        time.sleep(3)
    else:
        return None
    seen = {}
    for line in output.splitlines():
        word, _, rest = line.partition(' ')
        seen.setdefault(word, []).append(rest)
    return seen


def home_after(screen):
    """Seconds from the kernel's start until the picture stays the same."""
    points = [tuple(map(int, line.split())) for line in screen
              if len(line.split()) == 2]
    if not points:
        return None
    last, home = points[-1][1], None
    for when, size in reversed(points):
        if abs(size - last) > 0.03 * last:
            break
        home = when
    return home


def plain(line):
    """A line of dmesg without the time and the numbers that always differ."""
    return re.sub(r'0x[0-9a-f]+|\d+', '#', re.sub(r'^\[[^]]*\] ', '', line))


def main():
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 20
    folder = pathlib.Path(sys.argv[2] if len(sys.argv) > 2 else 'restarts')
    folder.mkdir(parents=True, exist_ok=True)
    print('start  time      ping s  home s  wifi  battery  inputs  sound  '
          'waiting  pstore  new', flush=True)
    first, inputs = None, None
    for number in range(1, count + 1):
        clock = time.strftime('%H:%M:%S')
        seconds = restart()
        if seconds is None:
            sys.exit('start %d (%s): not back after %d s. Stop.' % (
                number, clock, GIVE_UP))
        seen = look()
        if seen is None:
            sys.exit('start %d (%s): answers ping, but no login. Stop.' % (
                number, clock))
        dmesg = seen.get('dmesg', [])
        (folder / ('dmesg-%02d.txt' % number)).write_text('\n'.join(dmesg))
        if first is None:
            first = {plain(line) for line in dmesg}
            inputs = seen.get('input', [])
        new = [line for line in dmesg if plain(line) not in first]
        (folder / ('new-%02d.txt' % number)).write_text('\n'.join(new))
        same = seen.get('input', []) == inputs
        print('%5d  %s  %6.0f  %6s  %4s  %7s  %6s  %5s  %7s  %6d  %3d' % (
            number, clock, seconds, home_after(seen.get('screen', [])),
            seen['wifi'][0], seen['battery'][0] or '-',
            '%d%s' % (len(seen.get('input', [])), '' if same else '!'),
            seen['sound'][0], seen['waiting'][0], len(seen.get('pstore', [])),
            len(new)), flush=True)


if __name__ == '__main__':
    main()
