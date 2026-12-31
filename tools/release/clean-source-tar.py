#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Take a computer's login name out of a source archive that is already made.

    python3 clean-source-tar.py OLD_FOLDER NEW_FOLDER NEW_COMMIT [LOGIN_NAME]

OLD_FOLDER holds the files of a release and SHA256SUMS; it is only read. NEW_FOLDER
must not exist yet. It gets a new source archive, a new SHA256SUMS, and links to the
files that stay as they are. In the archive nothing changes except: the login name
(this computer's, if none is given) becomes "user", and the release notes get a
paragraph about it, with NEW_COMMIT, today's id of the commit the release came from.
At the end both archives are compared, file by file. Needs neither git nor the network.
"""
import getpass
import glob
import hashlib
import io
import os
import re
import sys
import tarfile

NOTE = '''
## A name removed (2026-12-31)
The login name of a computer was taken out of this archive and of the repository's
history; it says "user" now, in %s. Nothing that goes into the system has changed.
The commits got new ids again: the one this release was made from is now `%s`.
'''


def replace(data, name):
    return re.sub(re.escape(name.encode()), b'user', data, flags=re.I)


def content(archive, member):
    return archive.extractfile(member).read() if member.isreg() else b''


def fingerprint(member):
    """Everything about a file except its content and size."""
    return (member.name, member.type, member.mode, member.mtime,
            member.linkname, member.uid, member.gid)


def is_notes(member):
    return re.fullmatch(r'[^/]+/RELEASE-SOURCE-NOTES[^/]*\.md', member.name)


def copy(old, new, name, commit):
    """Write the new archive; return the names of the files with the login name."""
    changed = []
    with tarfile.open(old) as source:
        for member in source:
            if replace(content(source, member), name) != \
                    content(source, member):
                changed.append(member.name)
        where = ' and '.join('`%s`' % one.split('/', 2)[-1]
                             for one in changed)
        notes = [one for one in source.getmembers() if is_notes(one)]
        assert len(notes) == 1, 'release notes in the archive: %s' % notes
        with tarfile.open(new, 'x', format=tarfile.GNU_FORMAT) as target:
            for member in source.getmembers():
                data = replace(content(source, member), name)
                if member is notes[0]:
                    data += (NOTE % (where, commit[:7])).encode()
                if member.isreg():
                    member.size = len(data)
                target.addfile(member, io.BytesIO(data))
    return changed, notes[0].name


def compare(old, new, name, changed, notes):
    with tarfile.open(old) as one, tarfile.open(new) as two:
        first, second = one.getmembers(), two.getmembers()
        assert list(map(fingerprint, first)) == \
            list(map(fingerprint, second)), 'not the same list of files'
        for before, after in zip(first, second):
            a, b = content(one, before), content(two, after)
            assert name.encode().lower() not in b.lower(), after.name
            if after.name == notes:
                assert b.startswith(replace(a, name)), notes
            elif after.name in changed:
                assert b == replace(a, name), after.name
            else:
                assert a == b, after.name
        return len(first)


def checksum(path):
    with open(path, 'rb') as data:
        return hashlib.file_digest(data, 'sha256').hexdigest()


def main():
    old_folder, new_folder, commit = sys.argv[1:4]
    name = sys.argv[4] if len(sys.argv) > 4 else getpass.getuser()
    assert re.fullmatch('[a-z][a-z0-9_-]{4,}', name), 'not a login name'
    assert name not in ('redacted', 'xweetx'), 'give the login name to look for'
    assert re.fullmatch('[0-9a-f]{40}', commit), 'NEW_COMMIT: all 40 letters'
    archive, = map(os.path.basename,
                   glob.glob(os.path.join(old_folder, '*-source.tar')))
    with open(os.path.join(old_folder, 'SHA256SUMS')) as text:
        sums = [line.split() for line in text]
    for expected, file in sums:
        assert checksum(os.path.join(old_folder, file)) == expected, \
            '%s is damaged' % file
    os.mkdir(new_folder)
    old, new = (os.path.join(folder, archive)
                for folder in (old_folder, new_folder))
    changed, notes = copy(old, new, name, commit)
    assert changed, 'the name is not in the archive: nothing to do'
    print('the name was in:', *changed, sep='\n   ')
    print('compared:', compare(old, new, name, changed, notes), 'files')
    assert os.path.getsize(new) < 2 ** 31, "over GitHub's limit of 2 GiB"
    with open(os.path.join(new_folder, 'SHA256SUMS'), 'x') as text:
        for expected, file in sums:
            if file == archive:
                expected = checksum(new)
            else:
                os.symlink(os.path.realpath(os.path.join(old_folder, file)),
                           os.path.join(new_folder, file))
            text.write('%s  %s\n' % (expected, file))
    with open(os.path.join(new_folder, 'SHA256SUMS')) as text:
        print(text.read(), end='')
    print('DONE:', new_folder)


main()
