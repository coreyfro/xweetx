#!/usr/bin/env python3
"""Many runs of fill.py on the bench XO-1, one after another, without anybody
watching. Runs on the Raspberry Pi, in tmux, and takes some hours:

    series.py ~/xo-logs/k72 plain1 zygote1 zygote2 plain2 plain3 zygote3
    series.py ~/xo-logs/k72 plain4 zygote4 plain5 --fill "--apps 60"

    series.py ~/xo-logs/k77 zygote9 --fill "--apps 60" --before "some command"

The name of a run says which kind it is: "plain..." starts every app from
nothing, "zygote..." with the zygote. For each run: restart the XO, prepare it,
start watch.py and fill.py, wait for the end, fetch the files.

Start it again with the same words after any trouble: finished runs are left
out. DIARY.txt in the folder says what has happened so far.

It never restarts an XO that somebody uses or that is locked for somebody else.
Exit code 0: every run is there. 1: stopped, the last line says why.
"""
import argparse
import os
import shlex
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.dirname(HERE)
ZYGOTE = TOOLS + '/wp13-zygote/zygote.py'
LOCK = 'series'
# In memory on the XO: gone after the restart, the card stays as it is
THERE = '/tmp/memlimit'
RESULTS = '/root/memlimit-out'
POLL = float(os.environ.get('SERIES_POLL', 30))         # seconds; tests: less
BOOT = 45 * 60                              # the network adapter may need long
LONGEST = 80 * 60                           # watch.py restarts it after 60

START = '''
cd {results} || exit 1
set -a; . /tmp/.k45-session.env; set +a
{{ cat /proc/sys/kernel/random/boot_id; uname -r; cat /proc/swaps
  for p in /proc/[0-9]*; do
    [ $p = /proc/$$ ] && continue
    line=$(tr '\\0' ' ' < $p/cmdline 2>/dev/null)
    case "$line" in *Xorg*|*jarabe*|*zygote*|*metacity*)
      echo "${{p#/proc/}} oom_score_adj $(cat $p/oom_score_adj): $line";;
    esac
  done; }} > {name}-facts.txt 2>&1
setsid python3 {there}/watch.py {name}-watch.csv \\
  > {name}-watch.log 2>&1 < /dev/null &
echo $! > {there}/watch.pid
sleep 10
setsid python3 {there}/fill.py {name}-fill.csv {fill} \\
  > {name}-fill.log 2>&1 < /dev/null &
echo $! > {there}/fill.pid
'''
FINISH = '''
kill $(cat {there}/watch.pid) 2>/dev/null; sleep 2
dmesg > {name}-dmesg.txt; sync; sha256sum {name}-*
'''


class Stop(Exception):
    pass


class Series:
    def __init__(self, folder, host):
        self.folder = os.path.abspath(os.path.expanduser(folder))
        self.host = host
        os.makedirs(self.folder, exist_ok=True)

    def say(self, text):
        line = time.strftime('%m-%d %H:%M  ') + text
        print(line, flush=True)
        with open(self.folder + '/DIARY.txt', 'a') as diary:
            diary.write(line + '\n')

    def there(self, command, data=None, patience=90):
        """Runs a command on the XO. Returns (worked, output)."""
        try:
            done = subprocess.run(
                ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=20',
                 self.host, command], input=data or b'', timeout=patience,
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        except subprocess.TimeoutExpired:
            return False, 'no answer in %d seconds' % patience
        return done.returncode == 0, done.stdout.decode(errors='replace')

    def must(self, command, data=None, patience=90):
        worked, output = self.there(command, data, patience)
        if not worked:
            raise Stop('"%s" failed: %s' % (command.strip()[:60],
                                            output.strip()[-300:]))
        return output

    def boot_id(self):
        worked, output = self.there('cat /proc/sys/kernel/random/boot_id')
        return output.strip() if worked else ''

    def restart(self):
        """Only if nobody uses it. Waits until it is back."""
        before = self.boot_id()
        if not before:
            raise Stop('the XO does not answer')
        self.must('/usr/sbin/xo-lock take %s "memory runs" --ttl 180' % LOCK)
        with open(TOOLS + '/owner-check.py', 'rb') as check:
            self.must('python3 -', check.read())
        self.there('sync; reboot')          # the answer may get lost
        end = time.time() + BOOT
        while time.time() < end:
            time.sleep(POLL)
            if self.boot_id() not in ('', before):
                return
        raise Stop('not back %d minutes after the restart' % (BOOT / 60))

    def prepare(self, kind):
        """The scripts onto the XO; Sugar up; with or without the zygote."""
        tar = subprocess.run(['tar', '-C', HERE, '-cf', '-', 'fill.py', 'eat.py',
                              'watch.py'], check=True, stdout=subprocess.PIPE)
        self.must('mkdir -p %s && tar -C %s -xf - && chmod -R a+rX %s' % (
            (THERE,) * 3), tar.stdout)
        with open(ZYGOTE, 'rb') as file:    # must be the one on the card
            wanted = subprocess.run(['sha256sum'], stdin=file, check=True,
                                    stdout=subprocess.PIPE).stdout[:64]
        command = 'SHA_03=%s sh /root/k45-tools/k45-run.sh pre %s' % (
            wanted.decode(), 'plain' if kind == 'plain' else 'c')
        for _ in range(8):                  # Home needs a while
            time.sleep(POLL)
            worked, output = self.there(command, patience=400)
            if worked and 'PRE DONE' in output:
                return
        raise Stop('the XO is up but not ready: ' + output.strip()[-400:])

    def wait(self, name):
        """Until fill.py has ended. Being slow to answer is normal here."""
        boot, end = self.boot_id(), time.time() + LONGEST
        ask = ('cat /proc/sys/kernel/random/boot_id; tail -n 1 %s/%s-fill.csv;'
               ' [ -d /proc/$(cat %s/fill.pid) ] && echo running || echo ended'
               % (RESULTS, name, THERE))
        while time.time() < end:
            time.sleep(POLL)
            worked, output = self.there(ask)
            if not worked:
                continue
            if boot and boot not in output:
                return 'the XO restarted during the run'
            if output.rstrip().endswith('ended'):
                return ('complete' if ',end,' in output
                        else 'fill.py stopped early: see the .log')
        return 'still not at its end after %d minutes' % (LONGEST / 60)

    def fetch(self, name):
        sums = self.must('cd %s; %s' % (RESULTS, FINISH.format(
            there=THERE, name=name)))
        for line in sums.splitlines():
            wanted, _, file = line.partition('  ')
            if not file.startswith(name + '-'):
                continue
            with open(os.path.join(self.folder, file), 'wb') as here:
                subprocess.run(['ssh', '-o', 'BatchMode=yes', self.host,
                                'cat %s/%s' % (RESULTS, shlex.quote(file))],
                               stdin=subprocess.DEVNULL, stdout=here,
                               check=True, timeout=300)
            with open(here.name, 'rb') as copy:
                got = subprocess.run(['sha256sum'], stdin=copy, check=True,
                                     stdout=subprocess.PIPE).stdout[:64]
            if got.decode() != wanted:
                raise Stop(file + ' arrived damaged')

    def right_kind(self, name, kind):
        """Did every app start the way the name says?"""
        with open('%s/%s-fill.csv' % (self.folder, name)) as file:
            started = sum(line.split(',')[1] in ('open', 'extra')
                          for line in file if line.count(',') >= 5)
        with open('%s/%s-fill.csv.log' % (self.folder, name),
                  errors='replace') as file:
            hits = file.read().count('zygote hit')
        self.say('%s: %d apps started, %d by the zygote' % (
            name, started, hits))
        # When memory is short Linux may stop the zygote itself. That is a
        # result, not a mistake; so only the first four apps have to be right.
        return started > 0 and (hits == 0 if kind == 'plain'
                                else hits >= min(4, started))

    def run(self, name, fill, before):
        kind = 'plain' if name.startswith('plain') else 'zygote'
        done = '%s/%s.done' % (self.folder, name)
        if os.path.exists(done):
            return
        self.say('%s: restarting the XO' % name)
        self.restart()
        self.prepare(kind)
        # Leftovers of a try that was broken off must not mix with this one
        self.must('mkdir -p %s && chmod 700 %s && rm -f %s/%s-*' % (
            RESULTS, RESULTS, RESULTS, name))
        if before:
            self.say('%s: %s: %s' % (name, before, self.must(before).strip()))
        self.must(START.format(results=RESULTS, there=THERE, name=name,
                               fill=fill))
        self.say('%s: running' % name)
        how = self.wait(name)
        self.fetch(name)
        self.say('%s: %s' % (name, how))
        if not self.right_kind(name, kind):
            raise Stop('%s does not count: its apps did not start the way its '
                       'name says. Look at %s-fill.csv.log.' % (name, name))
        with open(done, 'w') as file:
            file.write(how + '\n')


def main():
    options = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawTextHelpFormatter)
    options.add_argument('folder')
    options.add_argument('runs', nargs='+')
    options.add_argument('--fill', default='--apps 4 --steps 10')
    options.add_argument('--before', default='', metavar='COMMAND',
                         help='on the XO, before each run; must succeed')
    options.add_argument('--host', default='root@192.168.3.152')
    options = options.parse_args()
    for name in options.runs:
        if not name.isalnum() or not name.startswith(('plain', 'zygote')):
            sys.exit(name + ': a run is called plain1, zygote2 and so on')
    series = Series(options.folder, options.host)
    try:
        for name in options.runs:
            series.run(name, options.fill, options.before)
    except (Stop, OSError, subprocess.SubprocessError) as why:
        series.say('STOPPED: %s' % why)
        return 1
    finally:
        series.there('/usr/sbin/xo-lock release ' + LOCK)
    series.say('ALL DONE: ' + ' '.join(options.runs))
    return 0


if __name__ == '__main__':
    sys.exit(main())
