#!/usr/bin/env python3
"""Opens one app after another and keeps switching between all of them, until
memory runs out. As root, with DISPLAY and XAUTHORITY of the session, while
watch.py runs beside it:

    fill.py OUTPUT.csv                          apps until three have died
    fill.py OUTPUT.csv --apps 6 --eat 4         six apps, then a greedy program
                                                that takes 4 MB more a second
    fill.py OUTPUT.csv --apps 4 --steps 10      four apps; then 10 MB less memory
                                                in every step: how quick is
                                                switching, and opening one more?

After every new app it visits each open one: brings it to the front, makes it
draw everything again and measures how long it takes until the app answers as
fast as normal. That is three times in a row within a quarter of a second,
because the first answer can come before the drawing; a visit takes at least
0.2 s. So no app can stay packed away in swap. When the list is through, it
opens second copies.

With --steps a program holds the memory that is "gone" and uses it all the
time. Linux is told to stop that program first, so the apps stay the same in
every step, and the end is the moment when Linux had to stop it.

OUTPUT.csv: time, what (open, visit, gone, note), number of apps open, app,
process number, seconds. The process numbers match those of watch.py. "level"
begins a step (with the MB held instead of the seconds), "extra" is the time to
open one more app, "ready" how long it then takes to answer. compare.py makes a table of several such files.
"""
import argparse
import configparser
import ctypes
import os
import pwd
import select
import signal
import subprocess
import sys
import time

from watch import before_all_others, uptime

ACTIVITIES = '/usr/share/sugar/activities'
# Not here: Record and Measure (camera, microphone), Speak (noise)
APPS = ('Calculate Write Paint TurtleBlocks Read Memorize Terminal Chat Maze '
        'Labyrinth Pippy Log ImageViewer Clock Abacus Chart Portfolio').split()
HERE = os.path.dirname(os.path.abspath(__file__))
STAY = 2                                    # seconds with each app
PATIENCE = 180                              # seconds until an app is given up
EXTRA = 'Memorize'                          # opened and closed in every step
NORMAL = 0.25                               # seconds

CLIENT_MESSAGE, NOTIFY, REDIRECT = 33, 1 << 19, 1 << 20
LONG, WINDOW, INT = ctypes.c_long, ctypes.c_ulong, ctypes.c_int
POINTER = ctypes.c_void_p


class Message(ctypes.Structure):
    """XClientMessageEvent, with room for every other event."""
    _fields_ = [('type', INT), ('serial', WINDOW), ('sent', INT),
                ('display', POINTER), ('window', WINDOW), ('kind', WINDOW),
                ('format', INT), ('data', LONG * 5), ('room', LONG * 24)]


class Screen:
    def __init__(self):
        self.x = x = ctypes.CDLL('libX11.so.6')
        for name, result, arguments in (
                ('XOpenDisplay', POINTER, [ctypes.c_char_p]),
                ('XDefaultRootWindow', WINDOW, [POINTER]),
                ('XConnectionNumber', INT, [POINTER]),
                ('XInternAtom', WINDOW, [POINTER, ctypes.c_char_p, INT]),
                ('XSelectInput', INT, [POINTER, WINDOW, LONG]),
                ('XSendEvent', INT, [POINTER, WINDOW, INT, LONG, POINTER]),
                ('XClearArea', INT, [POINTER, WINDOW] + [INT] * 5),
                ('XPending', INT, [POINTER]),
                ('XNextEvent', INT, [POINTER, POINTER]),
                ('XSync', INT, [POINTER, INT]),
                ('XFree', INT, [POINTER]),
                ('XGetWindowProperty', INT, [POINTER, WINDOW, WINDOW, LONG,
                 LONG, INT, WINDOW] + [POINTER] * 5)):
            function = getattr(x, name)
            function.restype, function.argtypes = result, arguments
        # Windows vanish while we look at them: not an error here
        handler = ctypes.CFUNCTYPE(INT, POINTER, POINTER)
        self.ignore = handler(lambda display, error: 0)
        x.XSetErrorHandler(self.ignore)
        self.display = x.XOpenDisplay(None)
        if not self.display:
            sys.exit('no screen: set DISPLAY and XAUTHORITY')
        self.root = x.XDefaultRootWindow(self.display)
        x.XSelectInput(self.display, self.root, NOTIFY)
        self.pings = 0

    def atom(self, name):
        return self.x.XInternAtom(self.display, name.encode(), 0)

    def read(self, window, name):
        """A property as a list of numbers or as text."""
        kind, size, count = WINDOW(), INT(), WINDOW()
        rest, data = WINDOW(), POINTER()
        by = ctypes.byref
        self.x.XGetWindowProperty(
            self.display, window, self.atom(name), 0, 1024, 0, 0, by(kind),
            by(size), by(count), by(rest), by(data))
        if not data.value:
            return []
        if size.value == 32:
            value = list((WINDOW * count.value).from_address(data.value))
        else:
            value = ctypes.string_at(data, count.value).decode().strip('\0')
        self.x.XFree(data)
        return value

    def send(self, to, about, name, *data, mask=0):
        message = Message(type=CLIENT_MESSAGE, window=about, format=32,
                          kind=self.atom(name))
        message.data[:len(data)] = data
        self.x.XSendEvent(self.display, to, 0, mask, ctypes.byref(message))
        self.x.XSync(self.display, 0)

    def apps(self):
        """window -> (bundle, process number) of every open activity"""
        found = {}
        for window in self.read(self.root, '_NET_CLIENT_LIST'):
            bundle = self.read(window, '_SUGAR_BUNDLE_ID')
            pid = self.read(window, '_NET_WM_PID')
            if bundle and pid and \
                    self.read(window, '_SUGAR_WINDOW_TYPE') != 'launcher':
                found[window] = bundle, pid[0]
        return found

    def answers(self, window, patience):
        """Asks "are you there?"; True if the app answers in time."""
        self.pings += 1
        self.send(window, window, 'WM_PROTOCOLS', self.atom('_NET_WM_PING'),
                  self.pings, window)
        end, event = uptime() + patience, Message()
        while True:
            while self.x.XPending(self.display):
                self.x.XNextEvent(self.display, ctypes.byref(event))
                if event.type == CLIENT_MESSAGE and \
                        event.data[1] == self.pings and \
                        event.data[2] == window:
                    return True
            left = end - uptime()
            if left <= 0:
                return False
            select.select([self.x.XConnectionNumber(self.display)], [], [],
                          left)

    def visit(self, window):
        """Seconds until the app is in front and as quick as normal."""
        started = uptime()
        self.send(self.root, window, '_NET_ACTIVE_WINDOW', 2, 0, 0,
                  mask=NOTIFY | REDIRECT)
        self.x.XClearArea(self.display, window, 0, 0, 0, 0, 1)
        quick = 0
        while uptime() - started < PATIENCE:
            asked = uptime()
            if self.answers(window, 5) and uptime() - asked < NORMAL:
                quick += 1
                if quick == 3:
                    return uptime() - started
            else:
                quick = 0
            if window not in self.read(self.root, '_NET_CLIENT_LIST'):
                return None
            time.sleep(0.1)
        return PATIENCE


def as_olpc(command, bundle='', folder='/', log=subprocess.DEVNULL,
            stdin=None):
    """Starts an ordinary program of the user, without our privileges."""
    user = pwd.getpwnam('olpc')
    environment = dict(
        os.environ, HOME=user.pw_dir, USER='olpc', LOGNAME='olpc',
        SUGAR_BUNDLE_PATH=folder, SUGAR_BUNDLE_ID=bundle,
        SUGAR_ACTIVITY_ROOT='%s/.sugar/default/%s' % (user.pw_dir, bundle),
        PATH='%s/bin:%s' % (folder, os.environ['PATH']))

    def ordinary():
        with open('/proc/self/oom_score_adj', 'w') as score:
            score.write('0')
        os.sched_setscheduler(0, os.SCHED_OTHER, os.sched_param(0))
        os.initgroups('olpc', user.pw_gid)
        os.setgid(user.pw_gid)
        os.setuid(user.pw_uid)
        if bundle:
            for part in 'instance', 'data', 'tmp':
                os.makedirs(environment['SUGAR_ACTIVITY_ROOT'] + '/' + part,
                            exist_ok=True)

    return subprocess.Popen(command, cwd=folder, env=environment,
                            stdin=stdin, stdout=log, stderr=log,
                            preexec_fn=ordinary)


def rank(pid, score):
    """The higher, the sooner Linux stops this program."""
    try:
        with open('/proc/%d/oom_score_adj' % pid, 'w') as file:
            file.write(str(score))
    except OSError:
        pass                                # it has just ended


class Trial:
    def __init__(self, output):
        self.output = open(output, 'a', buffering=1)
        self.log = open(output + '.log', 'a')
        self.output.write('uptime,what,open,app,pid,seconds\n')
        self.screen = Screen()
        self.open = {}                      # window -> (bundle, pid)
        self.gone = 0

    def write(self, what, app='', pid='', seconds=''):
        self.output.write('%.0f,%s,%d,%s,%s,%s\n' % (
            uptime(), what, len(self.open), app, pid,
            '%.1f' % seconds if seconds != '' else ''))
        os.fsync(self.output.fileno())

    def count(self):
        """Notices which apps have died."""
        now = self.screen.apps()
        for window in self.open.keys() - now.keys():
            app, pid = self.open.pop(window)
            self.gone += 1
            self.write('gone', app, pid)
        return now

    def start(self, name, what='open'):
        """Opens an app. Returns its window, or None."""
        folder = '%s/%s.activity' % (ACTIVITIES, name)
        info = configparser.ConfigParser(interpolation=None, strict=False)
        info.read(folder + '/activity/activity.info')
        info = info['Activity']
        bundle = info.get('bundle_id') or info['service_name']
        number = os.urandom(20).hex()
        before, started = set(self.screen.apps()), uptime()
        as_olpc(info['exec'].split() + ['-b', bundle, '-a', number], bundle,
                folder, self.log)
        while uptime() - started < PATIENCE:
            for window, app in self.count().items():
                if window not in before and app[0] == bundle:
                    self.open[window] = app
                    self.write(what, *app, uptime() - started)
                    return window
            time.sleep(0.2)
        self.write('note', name + ' did not open')
        return None

    def close(self, window):
        """Ends an app we opened, and waits until it is gone."""
        app, pid = self.open.pop(window)
        started = uptime()
        while window in self.screen.apps():
            rank(pid, 900)
            try:
                os.kill(pid, signal.SIGTERM if uptime() - started < 20
                        else signal.SIGKILL)
            except ProcessLookupError:
                pass
            time.sleep(1)

    def round(self):
        """One visit to every open app."""
        for window in list(self.open):
            if window in self.open:
                app, pid = self.open[window]
                seconds = self.screen.visit(window)
                if seconds is not None:
                    self.write('visit', app, pid, seconds)
                    time.sleep(STAY)
            self.count()


def steps(trial, size, kind):
    """Less memory in every step; the same work in each."""
    for app, pid in trial.open.values():
        rank(pid, 300)
    holder = as_olpc([sys.executable, '-u', HERE + '/eat.py', str(size), kind,
                      '--wait'], log=trial.log, stdin=subprocess.PIPE)
    time.sleep(3)
    rank(holder.pid, 600)
    level = 0
    while True:
        trial.write('level', 'held', holder.pid, level)
        for _ in range(2):
            trial.round()
        window = trial.start(EXTRA, 'extra')
        if window:
            seconds = trial.screen.visit(window)
            if seconds is not None:
                trial.write('ready', 'after it opened', '', seconds)
            trial.close(window)
        if holder.poll() is not None or trial.gone or not window:
            break
        level += size
        try:
            os.write(holder.stdin.fileno(), b'more\n')
        except BrokenPipeError:             # it has just been stopped
            break
        time.sleep(5)
    trial.write('note', 'stopped by Linux: ' +
                ('nobody' if holder.poll() is None and not trial.gone else
                 'an app' if trial.gone else 'the holder'), holder.pid, level)
    if holder.poll() is None:
        holder.kill()
    for _ in range(3):                      # does it recover?
        trial.round()


def main():
    options = argparse.ArgumentParser()
    options.add_argument('output')
    options.add_argument('--apps', type=int, default=60)
    options.add_argument('--eat', type=int, default=0)
    options.add_argument('--steps', type=int, default=0)
    options.add_argument('--kind', choices=('hard', 'easy'), default='hard')
    options = options.parse_args()

    before_all_others()
    trial = Trial(options.output)
    names = [name for name in APPS
             if not (options.steps and name == EXTRA) and os.path.isdir('%s/%s.activity' % (ACTIVITIES, name))]
    missing = sorted(set(APPS) - set(names))
    if missing:
        trial.write('note', 'not installed: ' + ' '.join(missing))

    failures = 0
    for number in range(options.apps):
        failures = 0 if trial.start(names[number % len(names)]) \
            else failures + 1
        trial.round()
        if trial.gone >= 3 or failures == 2:
            break

    if options.steps:
        steps(trial, options.steps, options.kind)
    elif options.eat:
        eater = as_olpc([sys.executable, '-u', HERE + '/eat.py',
                         str(options.eat), options.kind], log=trial.log)
        trial.write('note', 'eat.py started', eater.pid)
        while eater.poll() is None and trial.open:
            trial.round()
        trial.write('note', 'eat.py ended', eater.pid)
        if eater.poll() is None:
            eater.kill()
        for _ in range(3):                  # does it recover?
            trial.round()
    trial.write('note', 'end')


if __name__ == '__main__':
    main()
