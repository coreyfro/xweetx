#!/usr/bin/env python3
"""Start the image's own Sugar in every language it offers, and look at what is on the screen.

  language-test.py ROOT RESULTS [--languages ar_EG,ja_JP] [--jobs 4] [--pictures all|ar_EG,ja_JP]

ROOT is the unpacked root file system of an image, RESULTS a new folder. For each language, with a fresh home folder
each time: Sugar's own settings code stores the language, then the whole Sugar starts, and a helper (inside/) opens
every page and every activity. English goes first: what is wrong there too isn't the language's fault.
The sheet is RESULTS/languages.md. Exit 0: everything passed. 1: faults. 77: this machine can't run the test.
README.md says what is checked and what isn't.
"""
import argparse
import collections
import concurrent.futures
import json
import os
import queue
import re
import shutil
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
LONGEST = 600                   # seconds for one language
ENGLISH = 'en_US'


class Screen:
    """A screen nobody sees, as big as the XO's."""

    def __init__(self, number):
        self.name = ':%d' % number
        self.server = subprocess.Popen(
            # -extension MIT-SHM: the sandbox below runs with --unshare-ipc, so a
            # client's shmget() ids live in a namespace the X server cannot see;
            # XShmAttach then lands on a foreign or missing segment and the next
            # XShmPutImage raises BadShmSeg, which GDK's default handler turns into
            # a fatal exit (observed: 62 of 155 languages on 2027-01-02). With the
            # extension absent GDK falls back to plain XPutImage: same pixels, no
            # shared memory, and the sandbox keeps its IPC isolation.
            ['Xvfb', self.name, '-ac', '-nolisten', 'tcp',
             '-extension', 'MIT-SHM',
             '-screen', '0', '1200x900x24'],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        for _ in range(100):
            if os.path.exists('/tmp/.X11-unix/X%d' % number):
                return
            time.sleep(0.1)
        sys.exit('language-test: Xvfb does not start')

    def stop(self):
        self.server.terminate()
        self.server.wait()


def inside(root, home, command, screen=None, **settings):
    """Run a command in the image, as its user, with no network; only the home folder can be written."""
    words = ['bwrap', '--unshare-user', '--uid', '1000', '--gid', '1000',
             '--unshare-pid', '--unshare-net', '--unshare-ipc',
             '--die-with-parent', '--new-session',
             '--ro-bind', root, '/', '--proc', '/proc', '--dev', '/dev',
             '--tmpfs', '/tmp', '--tmpfs', '/run', '--tmpfs', '/var',
             '--dir', '/var/log', '--dir', '/var/tmp',
             '--bind', home, '/home/olpc', '--chdir', '/home/olpc',
             '--ro-bind', HERE + '/inside', '/mnt', '--clearenv']
    if screen:
        words += ['--bind', '/tmp/.X11-unix', '/tmp/.X11-unix']
        settings['DISPLAY'] = screen.name
    settings.update(HOME='/home/olpc', USER='olpc', LOGNAME='olpc',
                    SHELL='/bin/sh',
                    PATH='/usr/sbin:/usr/bin:/sbin:/bin')
    for name, value in settings.items():
        words += ['--setenv', name, value]
    return subprocess.run(words + ['/bin/sh', '-c', command], text=True,
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                          errors='replace', timeout=LONGEST)


def offered(root, work):
    """[(name of the language in itself, country, code)], from the Language page's own code."""
    answer = inside(root, work, 'python3 -c "import json, sys\n'
                    'sys.path.insert(0, \'/usr/share/sugar/extensions\')\n'
                    'from cpsection.language import model\n'
                    'print(json.dumps(model.read_all_languages()))"')
    try:
        return json.loads(answer.stdout.strip().split('\n')[-1])
    except ValueError:
        print(answer.stdout[-1500:])
        return []


# Errors in the logs that have nothing to do with a language:
# - this test has no network and no system services, so calls to them fail;
# - the shell misses the splash window of an activity now and then, in English as well (D137).
NOT_A_LANGUAGE = re.compile(r'org\.freedesktop\.DBus\.Error\.|ConnectionWatcher|has no attribute .add_window.')


def last_lines(folder):
    """What went wrong in the session: the last line of each Python traceback in its logs."""
    found = set()
    for top, _, names in os.walk(folder):
        for name in names:
            if not name.endswith('.log'):
                continue
            with open(os.path.join(top, name), errors='replace') as f:
                text = f.read()
            for block in text.split('Traceback (most recent call last):')[1:]:
                for line in block.split('\n')[1:]:
                    if line and not line[0].isspace():
                        if NOT_A_LANGUAGE.search(line):
                            break
                        found.add((re.sub(r'-\d+\.log$|\.log$', '', name),
                                   re.sub(r'0x[0-9a-f]+', '0x…', line)[:160]))
                        break
    return found


def one(root, results, screens, args, language):
    """One language, from choosing it to the last activity. Returns its report."""
    name, country, code = language
    short = code.split('.')[0]
    home = os.path.join(results, 'homes', short)
    os.makedirs(home + '/out')
    os.chmod(home, 0o777)
    os.chmod(home + '/out', 0o777)
    screen = screens.get()
    began = time.time()
    faults, programs = [], {}
    try:
        answer = inside(
            root, home, 'python3 -c "import sys\n'
            'sys.path.insert(0, \'/usr/share/sugar/extensions\')\n'
            'from cpsection.language import model\n'
            'model.set_languages_list([sys.argv[1]])" ' + code)
        if answer.returncode or not os.path.exists(home + '/.i18n'):
            faults.append(['-', 'the language cannot be stored',
                           answer.stdout[-300:]])
        settings = {'PYTHONPATH': '/mnt', 'PYTHONDONTWRITEBYTECODE': '1',
                    'LANGUAGE_TEST_NAME': name}
        if args.activities is not None:
            settings['LANGUAGE_TEST_ACTIVITIES'] = args.activities
        if args.pictures == 'all' or short in args.pictures.split(','):
            settings['LANGUAGE_TEST_PICTURES'] = '1'
        # ends the session when the helper says so, or after a while
        inside(root, home,
               '(n=0; until grep -qs \'"done": true\' out/shell.json || '
               '[ $((n += 1)) -gt %d ]; do sleep 1; done; kill -9 -1) & '
               'dbus-run-session -- /bin/sh -c "DBUS_SYSTEM_BUS_ADDRESS=\\$DBUS_SESSION_BUS_ADDRESS '
               'exec /usr/bin/sugar" > out/sugar.txt 2>&1'
               % (LONGEST - 60), screen, **settings)
    except subprocess.TimeoutExpired:
        faults.append(['-', 'the session hangs', ''])
    finally:
        screens.put(screen)
    for path in sorted(os.listdir(home + '/out')):
        if path.endswith('.json'):
            with open(os.path.join(home, 'out', path)) as f:
                programs[path[:-5]] = json.load(f)
    if not programs.get('shell', {}).get('done'):
        faults.append(['shell', 'Sugar did not get to the end', ''])
    for program in programs.values():
        faults += [[program['name'] + ': ' + step, kind, text]
                   for step, kind, text in program['faults']]
        if program['from the right'] != program['should be from the right'] \
                and program['translated']:
            faults.append([program['name'], 'reads in the wrong direction',
                           ''])
    if name.lower() == short.split('_')[0] or re.search('[(（]', name):
        faults.append(['Settings language', 'not the name of a language',
                       name])
    page = programs.get('shell', {}).get('steps', {}) \
        .get('Settings language', [])
    if not any(name in text for text in page):
        faults.append(['Settings language',
                       'the page does not show the language', name])
    faults += [[program, 'an error in the log', line]
               for program, line in sorted(last_lines(home + '/.sugar'))]
    return {'code': short, 'name': name, 'country': country,
            'seconds': round(time.time() - began), 'faults': faults,
            'programs': programs}


# In English these are remarks: a picture that is a little too high is nothing a language can help. In any other
# language they count as faults if English doesn't have them.
ONLY_A_REMARK = ('shortened', 'outside its window', 'too wide for the screen',
                 'too high for the screen', 'an error in the log')


def judge(reports):
    """Take away from each language what is the same in English. Returns (English's remarks, the high ones).

    An open toolbar pushes the page down, in English too (Chat, Memorize), and closing it brings the page back. So "too high"
    while a toolbar is open is not a fault in a language with taller letters either; the sheet names it.
    """
    def same(fault):
        where, kind, text = fault
        # the text is another one in each language: compare the program
        return (where.split(':')[0], kind,
                text if kind == 'an error in the log' else '')
    english = reports[0]
    remarks = [f for f in english['faults'] if f[1] in ONLY_A_REMARK]
    english['faults'] = [f for f in english['faults'] if f not in remarks]
    high = collections.defaultdict(list)
    for report in reports[1:]:
        left = collections.Counter(map(same, remarks))
        own = []
        for fault in report['faults']:
            if ': toolbar' in fault[0] and fault[1].startswith('too high'):
                if left[same(fault)] <= 0:
                    high[fault[0]].append(report['code'])
                left[same(fault)] -= 1
            elif left[same(fault)] > 0:
                left[same(fault)] -= 1
            else:
                own.append(fault)
        report['faults'] = own
    return remarks, high


def sheet(reports, remarks, high, seconds):
    bad = [r for r in reports if r['faults']]
    lines = ['# Languages: %s' % ('%d OF %d HAVE FAULTS' % (
        len(bad), len(reports)) if bad else 'ALL %d PASS' % len(reports)), '',
        '%d minutes. Every page and activity was opened in each language; '
        'what is checked: tools/languages/README.md.' % (seconds / 60), '',
        '| Code | Language | Result | Texts seen | Activities started | '
        'Sugar translated |', '|---|---|---|---|---|---|']
    for r in reports:
        texts = set()
        for program in r['programs'].values():
            for step in program['steps'].values():
                texts.update(step)
        shell = r['programs'].get('shell', {})
        lines.append('| %s | %s | %s | %d | %d | %s |' % (
            r['code'], r['name'], '**%d faults**' % len(r['faults'])
            if r['faults'] else 'pass', len(texts),
            sum(p['done'] for n, p in r['programs'].items() if n != 'shell'),
            '-' if r['code'] == ENGLISH or not shell.get('of') else
            '%d %%' % (100 * shell['translated'] / shell['of'])))
    kinds = collections.defaultdict(lambda: collections.defaultdict(list))
    for r in bad:
        for where, kind, text in r['faults']:
            kinds[kind][(where, text)].append(r['code'])
    for kind, places in sorted(kinds.items()):
        lines += ['', '## ' + kind, '']
        for (where, text), codes in sorted(
                places.items(), key=lambda item: -len(item[1])):
            lines.append('- %s: %s (%s)' % (
                where, text.replace('\n', ' ')[:200] or '-',
                ', '.join(codes) if len(codes) < 12
                else '%d languages' % len(codes)))
    if remarks:
        lines += ['', '## The same in English, so not the fault of a language',
                  '']
        lines += ['- %s: %s: %s' % tuple(f) for f in remarks]
    if high:
        lines += ['', '## Too high while a toolbar is open, back when it is closed', '']
        lines += ['- %s (%s)' % (where, ', '.join(codes))
                  for where, codes in sorted(high.items())]
    return '\n'.join(lines) + '\n'


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawTextHelpFormatter)
    parser.add_argument('root')
    parser.add_argument('results')
    parser.add_argument('--languages', default='')
    parser.add_argument('--jobs', type=int, default=4)
    parser.add_argument('--pictures', default='')
    parser.add_argument('--activities', help='only these (bundle ids)')
    args = parser.parse_args()
    for tool in ('bwrap', 'Xvfb'):
        if not shutil.which(tool):
            print('language-test: %s is missing on this machine' % tool)
            sys.exit(77)
    root = os.path.abspath(args.root)
    results = os.path.abspath(args.results)
    os.makedirs(results + '/homes')
    began = time.time()
    probe = inside(root, results, 'echo it runs')
    if 'it runs' not in probe.stdout:
        print('language-test: this machine cannot start programs of the '
              'image: %s\n(Ubuntu may not let ordinary users make the closed '
              'room bwrap needs; see tools/languages/README.md)'
              % probe.stdout.strip()[-300:])
        sys.exit(77)
    languages = offered(root, results)
    if len(languages) < 2:
        sys.exit('language-test: FAIL: the Language page offers %d languages'
                 % len(languages))
    wanted = args.languages.split(',') if args.languages else None
    unknown = set(wanted or ()) - {x[2].split('.')[0] for x in languages}
    if unknown:
        sys.exit('language-test: not offered by this image: %s'
                 % ', '.join(sorted(unknown)))
    languages = [x for x in languages if x[2].startswith(ENGLISH + '.')] + [
        x for x in languages if not x[2].startswith(ENGLISH + '.') and
        (not wanted or x[2].split('.')[0] in wanted)]
    screens, servers = queue.Queue(), []
    for job in range(args.jobs):
        servers.append(Screen(200 + os.getpid() % 500 + job * 500))
        screens.put(servers[-1])
    try:
        with concurrent.futures.ThreadPoolExecutor(args.jobs) as pool:
            reports = []
            for report in pool.map(
                    lambda x: one(root, results, screens,
                                  args, x), languages):
                reports.append(report)
                print('%3d of %d: %s %s, %d s, %d remarks' % (
                    len(reports), len(languages), report['code'],
                    report['name'], report['seconds'],
                    len(report['faults'])), flush=True)
    finally:
        for server in servers:
            server.stop()
    remarks, high = judge(reports)
    with open(results + '/languages.json', 'w') as f:
        json.dump(reports, f, ensure_ascii=False, indent=1)
    text = sheet(reports, remarks, high, time.time() - began)
    with open(results + '/languages.md', 'w') as f:
        f.write(text)
    print(text)
    sys.exit(any(r['faults'] for r in reports))


if __name__ == '__main__':
    main()
