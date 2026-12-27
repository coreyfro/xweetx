#!/usr/bin/env python3
"""Every language Sugar offers must work. Run on an unpacked image.

  test-languages.py ROOT_DIR      (tools/build.sh runs it on output/*/target)

For each language `locale -av` offers (what the Language panel shows):
1. Sugar's own translation is there;
2. every translation of Sugar and of the activities loads in Python, and each
   string takes the values its English original takes (a wrong marker raises);
3. the image's fonts have every letter those translations use;
4. Sugar finds each activity's texts (/usr/share/locale), and shows its name
   in that language (activity.linfo).
Exit 1 on any fault. Needs fontconfig's fc-query on the machine it runs on.
"""
import configparser
import gettext
import glob
import importlib.util
import os
import subprocess
import sys
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location(
    'fix', os.path.join(HERE, '..', 'scripts', 'fix-catalogs.py'))
fix = importlib.util.module_from_spec(spec)
sys.dont_write_bytecode = True
spec.loader.exec_module(fix)


def offered(root):
    out = subprocess.run(
        ['sh', root + '/usr/bin/locale', '-av'], text=True, check=True,
        stdout=subprocess.PIPE, env=dict(
            os.environ, LOCALE_DIR=root + '/usr/share/locale',
            LOCALE_TABLE=root + '/usr/share/xweetx/locales')).stdout
    return [line.split()[1][:-len('.utf8')] for line in out.split('\n')
            if line.startswith('locale: ')]


def letters(root):
    have = set()
    for path in glob.glob(root + '/usr/share/fonts/**/*.[to]t[fc]',
                          recursive=True):
        text = subprocess.run(['fc-query', '-f', '%{charset}\n', path],
                              text=True, check=True,
                              stdout=subprocess.PIPE).stdout
        for part in text.split():
            first, _, last = part.partition('-')
            have.update(range(int(first, 16), int(last or first, 16) + 1))
    return have


def check(path, have):
    """The faults in one translation, as text."""
    try:
        with open(path, 'rb') as f:
            strings = gettext.GNUTranslations(f)._catalog
    except Exception as e:
        return ['does not load: %s' % e]
    faults, missing = [], set()
    for key, text in strings.items():
        source = key[0] if isinstance(key, tuple) else key
        if not source:
            continue
        missing.update(c for c in text if ord(c) not in have
                       and unicodedata.category(c)[0] not in 'CZ')
        want = fix.shape(source)
        if want is None or want == (set(), []) or \
                source.startswith('%d ') and 'toolkit' in path:
            continue
        names, kinds = want
        value = dict.fromkeys(names, 3) if names else \
            tuple('x' if k == 's' else 3 for k in kinds)
        try:
            text % value
        except Exception as e:
            faults.append('%r: %s' % (source[:40], e))
    if missing:
        faults.append('no font for %d letters: %s'
                      % (len(missing), ''.join(sorted(missing)[:8])))
    return faults


def activity(path, root):
    """What stops Sugar from using one activity translation, as text."""
    folder = os.path.dirname(os.path.dirname(path))
    english = configparser.ConfigParser(interpolation=None, strict=False)
    english.read(folder + '/../../activity/activity.info', encoding='utf-8')
    info = english['Activity']
    if os.path.basename(path)[:-3] != (info.get('bundle_id') or
                                       info.get('service_name')):
        return []               # some other text the activity carries
    # as sugar3.activity.activityinstance looks for it
    used = '%s/usr/share/locale/%s/LC_MESSAGES/%s' % (
        root, os.path.basename(folder), os.path.basename(path))
    if not (os.path.exists(used) and os.path.samefile(used, path)):
        return ['Sugar does not find it in /usr/share/locale']
    with open(path, 'rb') as f:
        want = gettext.GNUTranslations(f)._catalog.get(info['name'])
    if not want:
        return []
    try:
        # as sugar3.bundle.activitybundle reads it
        found = configparser.ConfigParser()
        with open(folder + '/activity.linfo', 'rb') as f:
            found.read_string(f.read().decode())
        name = found.get('Activity', 'name')
        found.get('Activity', 'summary', fallback='')
    except (OSError, ValueError, configparser.Error) as e:
        return ['the name %r is not used: %s' % (want, e)]
    return [] if name == ' '.join(want.split()) else [
        'the name is %r, not %r' % (name, want)]


def main():
    root = sys.argv[1].rstrip('/')
    names, have = offered(root), letters(root)
    if len(names) < 2 or not have:
        sys.exit('test-languages: FAIL: %d languages offered, %d letters in '
                 'the fonts' % (len(names), len(have)))
    faults, seen = [], set()
    for name in names:
        short = name.split('_')[0]
        sugar = '%s/usr/share/locale/%%s/LC_MESSAGES/sugar.mo' % root
        if not (os.path.exists(sugar % name) or os.path.exists(sugar % short)):
            if name != 'en_US':
                faults.append('%s: offered, but Sugar has no such text' % name)
        for lang in (name, short):
            seen.update(
                glob.glob('%s/usr/share/locale/%s/LC_MESSAGES/sugar*.mo'
                          % (root, lang)) +
                glob.glob('%s/usr/share/sugar/activities/*/locale/%s/'
                          'LC_MESSAGES/*.mo' % (root, lang)))
    for path in sorted(seen):
        faults += ['%s: %s' % (os.path.relpath(path, root), f)
                   for f in check(path, have) +
                   (activity(path, root) if '/activities/' in path else [])]
    for fault in faults:
        print('test-languages: FAIL: ' + fault)
    print('test-languages: %d choices, %d translations, %d faults'
          % (len(names), len(seen), len(faults)))
    sys.exit(1 if faults else 0)


if __name__ == '__main__':
    main()
