#!/usr/bin/env python3
"""A night of work for the XO-4. On the Pi, Sugar running on the XO:

    night.py [until, 07:00] [file for the lines]

Every minute one activity opens, stays for 30 seconds and is closed, and one
line about the machine is written here on the Pi. Every tenth minute 20 MB go
there and back over Wi-Fi, every hour all of /usr is read and compared. The
speaker is off meanwhile. When the XO doesn't answer for ten minutes, the test
ends; the last line tells when it stopped.
"""
import datetime
import hashlib
import os
import subprocess
import sys
import time

XO = os.environ.get('XO', 'root@192.168.3.53')
MINUTE = float(os.environ.get('MINUTE', 60))
MEGABYTES = 20

ACTIVITIES = '''
for f in /usr/share/sugar/activities/*/activity/activity.info; do
    sed -n 's/^bundle_id *= *//p' "$f" | head -n 1
done
amixer -q -c 0 cset name="Speaker Playback Switch" off,off
'''

# Sugar's own launcher, as Sugar's user and with Sugar's environment. The
# activity's process is found by its bundle id. The XO's BusyBox has no
# pgrep and its ps does not print full arguments, so both searches walk
# /proc themselves (verified on the bench XO-4, 2026-12-29).
OPEN = r'''
shell=$(for p in /proc/[0-9]*; do
            tr '\0' ' ' < $p/cmdline 2>/dev/null | grep -q 'jarabe\.main' && echo ${p#/proc/}
        done | sort -n | tail -n 1)
[ -n "$shell" ] || { echo "opened no-sugar"; exit 0; }
python3 -c "
import os
user = os.stat('/proc/$shell').st_uid
group = os.stat('/proc/$shell').st_gid
words = open('/proc/$shell/environ').read().split(chr(0))
os.initgroups(__import__('pwd').getpwuid(user).pw_name, group)
os.setgid(group); os.setuid(user); os.setsid()
os.execvpe('sugar-launch', ['sugar-launch', 'BUNDLE'],
           dict(word.split('=', 1) for word in words if '=' in word))
" >/dev/null 2>&1 </dev/null &
sleep 30
pids=$(for p in /proc/[0-9]*; do
           tr '\0' ' ' < $p/cmdline 2>/dev/null | grep -q 'BUNDLE' && echo ${p#/proc/}
       done | sort -n)
[ -n "$pids" ] && echo "opened yes" || echo "opened no"
[ -n "$pids" ] && kill $pids
echo "free $(awk '/MemAvailable/ {print int($2 / 1024)}' /proc/meminfo)"
echo "load $(cut -d' ' -f1 /proc/loadavg)"
echo "battery $(cat /sys/class/power_supply/*/capacity 2>/dev/null | head -n 1)"
echo "signal $(if [ -r /proc/net/wireless ]; then awk '/mlan0/ {print int($4)}' /proc/net/wireless; else iw dev mlan0 link 2>/dev/null | awk '/signal:/ {print $2}'; fi)"
echo "flush $(dmesg | grep -c 'Flush failed')"
echo "oops $(dmesg | grep -c -E 'Oops|BUG:|WARNING:|stall')"
echo "up $(cut -d. -f1 /proc/uptime)"
'''


def ssh(command, seconds, data=None):
    """Run COMMAND on the XO; its output in bytes, or None if that failed."""
    try:
        done = subprocess.run(
            ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=10', XO,
             command], input=data, capture_output=True, timeout=seconds)
    except subprocess.TimeoutExpired:
        return None
    return done.stdout if done.returncode == 0 else None


def script(text, seconds):
    output = ssh('sh -s', seconds, text.encode())
    return None if output is None else output.decode(errors='replace')


def wifi():
    """20 MB there and back: megabytes a second, or what went wrong."""
    data = os.urandom(MEGABYTES << 20)
    begin = time.time()
    back = ssh('cat > /tmp/night && cat /tmp/night; rm -f /tmp/night', 180,
               data)
    if back is None:
        return 'failed'
    if back != data:
        return 'DIFFERENT'
    return '%.1f' % (2 * MEGABYTES / (time.time() - begin))


def usr():
    """One checksum for everything in /usr."""
    output = ssh('find /usr -xdev -type f | sort | tr "\\n" "\\0" | '
                 'xargs -0 md5sum', 900)
    return hashlib.md5(output).hexdigest()[:8] if output else 'failed'


def main():
    hour, minute = map(int, (sys.argv[1] if len(sys.argv) > 1
                             else '07:00').split(':'))
    path = sys.argv[2] if len(sys.argv) > 2 else 'night.txt'
    now = datetime.datetime.now()
    end = now.replace(hour=hour, minute=minute, second=0)
    if end <= now:
        end += datetime.timedelta(days=1)

    bundles = script(ACTIVITIES, 60)
    if not bundles:
        sys.exit('the XO does not answer')
    bundles = bundles.split()
    with open(path, 'a', buffering=1) as out:
        def write(text):
            print(text, flush=True)
            out.write(text + '\n')

        write('time   up_s opened free_mb load battery signal flush oops '
              'wifi_mb_s usr activity')
        heard, step = time.time(), 0
        while datetime.datetime.now() < end:
            begin, bundle = time.time(), bundles[step % len(bundles)]
            speed = wifi() if step % 10 == 0 else '-'
            files = usr() if step % 60 == 0 else '-'
            output = script(OPEN.replace('BUNDLE', bundle), 90)
            clock = time.strftime('%H:%M')
            if output is None:
                write('%s no answer' % clock)
                if time.time() - heard > 10 * MINUTE:
                    sys.exit('no answer for ten minutes. Stop.')
            else:
                heard = time.time()
                seen = dict(line.partition(' ')[::2]
                            for line in output.splitlines())
                write(' '.join([clock] + [seen.get(word) or '-' for word in (
                    'up', 'opened', 'free', 'load', 'battery', 'signal',
                    'flush', 'oops')] + [speed, files, bundle]))
            step += 1
            time.sleep(max(1, MINUTE - (time.time() - begin)))


if __name__ == '__main__':
    main()
