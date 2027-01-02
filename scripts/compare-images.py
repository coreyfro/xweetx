#!/usr/bin/env python3
"""Do both XOs' systems hold the same files? For Buildroot's two target folders:

    compare-images.py XO1/target XO4/target

Compares names, kinds and rights of all files, and the contents of everything
that isn't made for one processor. Run it with the Python that is in the images
(Buildroot's host/bin/python3): only that one can read their .pyc files. Prints each difference that EXPECTED doesn't explain, and
ends with 1 if there is one. Nothing is changed.
"""
import importlib.util
import marshal
import os
import pathlib
import re
import stat
import sys

# What may differ, and why. A new line here needs a reason a reader accepts.
EXPECTED = (
    (r'lib/modules/', 'drivers, made for one kernel'),
    (r'lib/ld-musl-', 'the C library is named after the processor'),
    (r'usr/lib/xorg/modules/drivers/geode_drv', 'the XO-1\'s graphics chip'),
    (r'usr/lib/xorg/modules/drivers/ztv_drv', 'comes with the geode driver'),
    (r'etc/X11/xorg\.conf\.d/(10-fbdev|20-hgpk-tap|30-depth16)\.conf',
     'settings for the XO-1\'s graphics chip and touchpad'),
    (r'usr/share/licenses/|usr/share/doc/|boot/', 'not used while running'),
    (r'usr/lib/girepository-1\.0/.*\.typelib', 'sizes of C structures, which '
     'differ between the processors'),
    (r'usr/lib/python3\.\d+/(_sysconfig|config-3|build-details)',
     'Python\'s notes about how it was built'),
    (r'usr/bin/(i386|arm)$', 'a command named after the processor'),
    (r'etc/shadow$', 'the same password, scrambled anew in each build'),
)
# Names of processors inside file names
PROCESSOR = re.compile(r'gnueabihf|musleabihf|armv7l|armhf|arm|x86_32|'
                       r'i[3-6]86|musl|gnu')


def files(root):
    """{name without the processor's: path} of everything below ROOT."""
    found = {}
    for folder, folders, names in os.walk(root):
        for name in names + [n for n in folders
                             if os.path.islink(os.path.join(folder, n))]:
            path = pathlib.Path(folder, name)
            relative = str(path.relative_to(root))
            if '.so' in name:
                relative = str(pathlib.Path(relative).with_name(
                    re.sub(r'-(?:%s)+(?=[-.])' % PROCESSOR.pattern, '',
                           name)))
            found[relative] = path
    return found


def why(name):
    return next((reason for pattern, reason in EXPECTED
                 if re.match(pattern, name)), None)


def compiled(data):
    return data[:4] == b'\x7fELF' or data[:8] == b'!<arch>\n'


def same_python(first, second):
    """Do two .pyc files hold the same program?

    The first 16 bytes tell when the source was written, and the same program
    can be stored in more than one way, so the programs are compared.
    """
    if first[16:] == second[16:]:
        return True
    return (first[:4] == second[:4] == importlib.util.MAGIC_NUMBER
            and marshal.loads(first[16:]) == marshal.loads(second[16:]))


def difference(one, two):
    """What differs between the files ONE and TWO, or None."""
    first, second = one.lstat(), two.lstat()
    if stat.S_IFMT(first.st_mode) != stat.S_IFMT(second.st_mode):
        return 'another kind of file'
    if one.is_symlink():
        same = PROCESSOR.sub('', os.readlink(one)) == PROCESSOR.sub(
            '', os.readlink(two))
        return None if same else 'link to another place'
    if first.st_mode != second.st_mode:
        return 'rights %o and %o' % (first.st_mode & 0o7777,
                                     second.st_mode & 0o7777)
    if not one.is_file():
        return None
    first, second = one.read_bytes(), two.read_bytes()
    if first == second or (compiled(first) and compiled(second)):
        return None
    if one.suffix == '.pyc' and same_python(first, second):
        return None
    return 'other contents'


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    one, two = (files(folder) for folder in sys.argv[1:])
    explained, open_questions = {}, []
    for name in sorted(one.keys() | two.keys()):
        if name not in two:
            text = 'only in the first'
        elif name not in one:
            text = 'only in the second'
        else:
            text = difference(one[name], two[name])
        if text is None:
            continue
        reason = why(name)
        if text.startswith('only') and '/__pycache__/' in name:
            reason = 'Python makes these files itself when one is missing'
        if reason:
            explained[reason] = explained.get(reason, 0) + 1
        else:
            open_questions.append('%s: %s' % (name, text))
    print('%d and %d files' % (len(one), len(two)))
    for reason, count in explained.items():
        print('fine, %d: %s' % (count, reason))
    for line in open_questions:
        print('DIFFERENT ' + line)
    print('same software' if not open_questions
          else '%d differences to explain or mend' % len(open_questions))
    sys.exit(bool(open_questions))


if __name__ == '__main__':
    main()
