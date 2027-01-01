#!/usr/bin/env python3
"""Replaces two files on the published v0.1 page: the source file and its list
of checksums (the owner, 12-31: the same source without a login name).

    swap-source.py FOLDER          looks at everything, changes nothing
    swap-source.py FOLDER --go     does it

FOLDER holds the new xweetx-v0.1-source.tar and SHA256SUMS. It needs "gh" with
a login that may change the repository's releases.

The new files go up beside the old ones, as "….new". Only when GitHub reports
the right checksum for such a file is the old one deleted and the new one
renamed. Started again after a broken upload, it goes on where it stopped.
Every other file, the text and the tag stay as they are, and it checks that.
"""
import hashlib
import json
import os
import subprocess
import sys
import tempfile

REPO, TAG = 'coreyfro/xweetx', 'v0.1'
SOURCE, SUMS = 'xweetx-v0.1-source.tar', 'SHA256SUMS'
OLD = {
    SOURCE: '5b77e550f54fa186d2f5d882bbf48d860d23dbe17e3119d9ca9fd7dea30b5ca0',
    SUMS: 'ded22315b39c007f0d5b66efd06571c7817ccbd11dc3c047052dc4fbb1fced8b',
}
NEW = {
    SOURCE: '7a45fca8755b46201fc1d22655e95b0dd03a851fa110fae5bc91c8766b8c0cd1',
    SUMS: '516a198bacfc091cc55e9e0fe793b3255250fd86e677780706b69686f87bb71e',
}
UNTOUCHED = ('tag_name', 'target_commitish', 'name', 'body', 'draft',
             'prerelease')


def gh(*words):
    done = subprocess.run(['gh', *words], capture_output=True, text=True)
    if done.returncode:
        sys.exit('STOPPED. gh %s: %s' % (' '.join(words[:2]),
                                         done.stderr.strip()))
    return done.stdout


def release():
    return json.loads(gh('api', 'repos/%s/releases/tags/%s' % (REPO, TAG)))


def assets(page):
    """name -> (number, sha256, or None while an upload isn't complete)"""
    return {a['name']: (a['id'], (a.get('digest') or '')[7:]
                        if a['state'] == 'uploaded' else None)
            for a in page['assets']}


def sha256(path):
    total = hashlib.sha256()
    with open(path, 'rb') as file:
        while block := file.read(1 << 20):
            total.update(block)
    return total.hexdigest()


def delete(number):
    gh('api', '--method', 'DELETE',
       'repos/%s/releases/assets/%d' % (REPO, number))


def check(folder, page):
    """Stops if the folder or the page isn't what we expect."""
    for name, wanted in NEW.items():
        if sha256(os.path.join(folder, name)) != wanted:
            sys.exit('STOPPED. %s in the folder has a wrong checksum' % name)
    with open(os.path.join(folder, SUMS)) as lines:
        others = {name: total for total, name in map(str.split, lines)
                  if name != SOURCE}
    there = assets(page)
    temporary = {name + '.new' for name in NEW}
    if set(there) - temporary - set(NEW) != set(others):
        sys.exit('STOPPED. Other files than expected: %s' % sorted(there))
    for name, total in others.items():
        if there[name][1] != total:
            sys.exit('STOPPED. %s on the page is not the known one' % name)
    for name in NEW:
        if name in there and there[name][1] not in (OLD[name], NEW[name]):
            sys.exit('STOPPED. %s on the page is not the known one' % name)
        if name not in there and \
                there.get(name + '.new', (0, 0))[1] != NEW[name]:
            sys.exit('STOPPED. %s is missing on the page' % name)


def swap(folder, name):
    there = assets(release())
    if name in there and there[name][1] == NEW[name]:
        print(name, 'is the new one already')
        return
    new = name + '.new'
    if new in there and there[new][1] != NEW[name]:
        print('an incomplete', new, 'is removed')
        delete(there.pop(new)[0])
    if new not in there:
        print('uploading', new, flush=True)
        with tempfile.TemporaryDirectory() as place:
            os.symlink(os.path.abspath(os.path.join(folder, name)),
                       os.path.join(place, new))
            gh('release', 'upload', TAG, os.path.join(place, new),
               '--repo', REPO)
        there = assets(release())
    if there[new][1] != NEW[name]:
        sys.exit('STOPPED. GitHub has another checksum for %s. '
                 'The old file is still there.' % new)
    if name in there:
        delete(there[name][0])
    gh('api', '--method', 'PATCH', 'repos/%s/releases/assets/%d'
       % (REPO, there[new][0]), '-f', 'name=' + name)
    print(name, 'is replaced', flush=True)


def main():
    folder = sys.argv[1]
    before = release()
    check(folder, before)
    may = json.loads(gh('api', 'repos/' + REPO)).get('permissions', {})
    if not may.get('push'):
        sys.exit('STOPPED. This login may not change the repository')
    print('The folder and the page are as expected.')
    if sys.argv[2:] != ['--go']:
        print('Nothing changed. With --go it does it.')
        return
    for name in NEW:
        swap(folder, name)
    after = release()
    check(folder, after)
    names = {name: total for name, (_, total) in assets(after).items()}
    if any(names.get(name) != NEW[name] for name in NEW) or \
            any(name.endswith('.new') for name in names) or \
            any(before[key] != after[key] for key in UNTOUCHED):
        sys.exit('STOPPED. Look at the page: it is not as it should be')
    print('DONE. %d files on the page, two of them new.' % len(names))


if __name__ == '__main__':
    main()
