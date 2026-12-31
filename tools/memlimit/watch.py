#!/usr/bin/env python3
"""Watches a small machine run out of memory, and saves it if it chokes.
As root:

    watch.py OUTPUT.csv [--stuck SECONDS] [--limit SECONDS]

One line a second goes to OUTPUT.csv (put it on the card, not in /tmp: /tmp is
memory). A program that ends is named in a line that begins with "#", with the
memory it had: that is how you see whom Linux sacrificed.

It holds its own memory in place and goes before all others, so that it still
works when nothing else does. That costs about 10 MB; say so in the report.

If the screen does not answer for --stuck seconds (default 90), it stops the
largest ordinary program, one after another. If that does not help either, or
after --limit seconds (default 3600), it restarts the machine. It ends by
itself with Ctrl-C or TERM.
"""
import argparse
import ctypes
import os
import signal
import subprocess
import sys
import threading
import time

MCL_CURRENT, MCL_FUTURE = 1, 2
USER = 1000                                 # olpc
# Without these there is no Sugar left: never stopped by this program
CORE = ('jarabe', 'xorg', 'xinit', 'metacity', 'datastore', 'dbus',
        'telepathy', 'gvfs', 'dconf', 'xweetx-session')
COLUMNS = ('uptime late screen available_kb swap_free_kb zram_data_kb '
           'zram_uses_kb waiting_some waiting_all swapped_out major_faults '
           'oom_kills programs').split()


def uptime():
    return time.clock_gettime(time.CLOCK_BOOTTIME)


def table(path):
    """'name: number' or 'name number' lines as a dictionary."""
    with open(path) as lines:
        return {parts[0].rstrip(':'): int(parts[1])
                for parts in map(str.split, lines)
                if len(parts) > 1 and parts[1].isdigit()}


def zram():
    try:
        with open('/sys/block/zram0/mm_stat') as stat:
            numbers = stat.read().split()
        return int(numbers[0]) // 1024, int(numbers[2]) // 1024
    except OSError:
        return '', ''


def pressure():
    """Share of the last ten seconds in which some, or all, had to wait."""
    try:
        with open('/proc/pressure/memory') as lines:
            return [line.split()[1].split('=')[1] for line in lines]
    except OSError:
        return ['', '']


NAMES = {}


def name_of(pid):
    """The command line, read once: reading it can wait for swapped memory."""
    if pid not in NAMES:
        with open('/proc/%s/cmdline' % pid) as line:
            NAMES[pid] = line.read().replace('\0', ' ').strip()[:120]
    return NAMES[pid]


def programs():
    """pid -> (name, kB of its own memory, user, parent)"""
    found = {}
    for pid in filter(str.isdigit, os.listdir('/proc')):
        try:
            status = table('/proc/%s/status' % pid)
            if 'RssAnon' not in status:     # a thread of the kernel
                continue
            found[int(pid)] = (name_of(pid),
                               status['RssAnon'] + status['VmSwap'],
                               status['Uid'], status['PPid'])
        except (OSError, KeyError):
            continue                        # it has just ended
    return found


class Screen(threading.Thread):
    """Asks the X server something every second; `waiting` says how long the
    last question has been open or took."""

    def __init__(self):
        super().__init__(daemon=True)
        self.asked = self.answered = None
        self.took = ''
        self.x = ctypes.CDLL('libX11.so.6')
        self.x.XOpenDisplay.restype = ctypes.c_void_p
        self.x.XOpenDisplay.argtypes = [ctypes.c_char_p]
        self.x.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]
        self.display = self.x.XOpenDisplay(None)
        if not self.display:
            sys.exit('no screen: set DISPLAY and XAUTHORITY')

    def run(self):
        while True:
            self.asked = uptime()
            self.x.XSync(self.display, 0)   # libX11 ends us if X is gone
            self.answered = uptime()
            self.took = '%.2f' % (self.answered - self.asked)
            time.sleep(1)

    def silent(self):
        if self.asked is None or (self.answered or 0) >= self.asked:
            return 0
        return uptime() - self.asked


def before_all_others():
    """Its memory stays in place, it is never sacrificed, it runs first."""
    threading.stack_size(256 * 1024)        # 8 MB each would be held in place
    libc = ctypes.CDLL(None, use_errno=True)
    if libc.mlockall(MCL_CURRENT | MCL_FUTURE):
        sys.exit('mlockall: ' + os.strerror(ctypes.get_errno()))
    with open('/proc/self/oom_score_adj', 'w') as score:
        score.write('-1000')
    os.sched_setscheduler(0, os.SCHED_FIFO, os.sched_param(10))


def expendable(pid, everybody):
    name, _, user, parent = everybody[pid]
    if user != USER or any(core in name.lower() for core in CORE):
        return False
    # Activities started by the zygote have its name; only the first one stays
    return 'zygote' not in name or 'zygote' in everybody.get(parent, ('',))[0]


def rescue(say):
    """Stops the largest program that is not part of Sugar itself."""
    everybody = programs()
    sizes = [(everybody[pid][1], pid) for pid in everybody
             if expendable(pid, everybody)]
    if not sizes:
        return False
    size, pid = max(sizes)
    say('RESCUE: stop %d, %d kB, %s' % (pid, size, everybody[pid][0]))
    try:
        os.kill(pid, signal.SIGKILL)
    except ProcessLookupError:
        pass
    return True


def restart(say, why):
    say('RESTART: ' + why)
    threading.Thread(target=subprocess.call, args=(['reboot'],),
                     daemon=True).start()
    time.sleep(90)
    ctypes.CDLL(None).reboot(0x01234567)    # the way without any program


def main():
    options = argparse.ArgumentParser()
    options.add_argument('output')
    options.add_argument('--stuck', type=int, default=90)
    options.add_argument('--limit', type=int, default=3600)
    options = options.parse_args()

    output = open(options.output, 'a', buffering=1)

    def say(text):
        output.write('# %.0f %s\n' % (uptime(), text))
        os.fsync(output.fileno())

    before_all_others()
    screen = Screen()
    screen.start()
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))

    output.write(','.join(COLUMNS) + '\n')
    started = due = last_rescue = uptime()
    known = programs()
    second = rescues = 0
    while True:
        due += 1
        time.sleep(max(0, due - uptime()))
        late = uptime() - due
        due = max(due, uptime() - 1)        # don't catch up after a long wait
        second += 1

        if second % 3 == 0:                 # reading all of /proc is slow
            now = programs()
            for pid in known.keys() - now.keys():
                name, size = known[pid][:2]
                NAMES.pop(str(pid), None)
                if size > 1000:
                    say('ENDED: %d, %d kB, %s' % (pid, size, name))
            known = now

        memory, counters = table('/proc/meminfo'), table('/proc/vmstat')
        silent = screen.silent()
        output.write(','.join(map(str, (
            '%.0f' % uptime(), '%.1f' % late,
            '>%.0f' % silent if silent > 1 else screen.took,
            memory['MemAvailable'], memory['SwapFree'], *zram(), *pressure(),
            counters['pswpout'], counters['pgmajfault'],
            counters['oom_kill'], len(known)))) + '\n')

        if uptime() - started > options.limit:
            restart(say, 'the time is over')
        if silent > options.stuck and uptime() - last_rescue > 20:
            last_rescue = uptime()
            rescues += 1
            if rescues > 8 or not rescue(say):
                restart(say, 'the screen does not come back')


if __name__ == '__main__':
    main()
