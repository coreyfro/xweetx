#!/usr/bin/env python3
"""d74-seed-journal.py — seed two TurtleBlocks Journal entries into a COPY
of the v0.1 card's xo-home.ext4, for the D74 multi-launch repro (O14 line 4).

Runs on smarty with the VM STOPPED (debugfs -w on the image copy). Layout is
the exact D41/D36 carquinyol v6 seeder format (workshop/reports/d41-evidence/harness/
d41-seed.py), reduced to N=2:

  entry A  'd74-ta-entry-with-id'  -- has an activity_id file (the realistic
           case: an activity journals itself with its own id). Exercises the
           pre-notify_launch gap: every activation before the first instance
           registers spawns another one.
  entry B  'd74-ta-entry-no-id'    -- NO activity_id file. resume() reads
           metadata.get('activity_id', '') -> '' and launch() mints a FRESH
           random activity_id at every activation, so no lookup can ever
           match the in-flight (or even the mapped) instance. The nasty case.

Both point at org.laptop.TurtleArtActivity via the 'activity' metadata field
(get_activities() resolves that first, mime_type is secondary), owned by
olpc (uid/gid 1000), so the first Journal open does a full index rebuild --
the realistic "owner used TurtleArt yesterday" state.

    python3 d74-seed-journal.py /path/to/home-seeded.img

Idempotent: rm -r's any previous datastore dir in the copy first.
"""
import os
import subprocess
import sys
import time
import uuid

IMG = os.path.expanduser(sys.argv[1] if len(sys.argv) > 1 else '~/d74/home-seeded.img')
DBFS = '/sbin/debugfs'
# xo-home.ext4 is mounted at /home (fstab: LABEL=xo-home /home ext4, mounted
# by inittab's `mount -a`; verified 2026-12-20). The factory image has no
# /olpc yet -- xweetx-session creates it on first boot (mkdir, chown 1000,
# chmod 700); the seed pre-creates it identically, so paths here are
# RELATIVE TO THE IMAGE ROOT: /olpc/.sugar/default/datastore appears in the
# guest as /home/olpc/.sugar/default/datastore.
DS = '/olpc/.sugar/default/datastore'
BUNDLE = 'org.laptop.TurtleArtActivity'
UID_NS = uuid.NAMESPACE_URL

ENRIES = [
    # (seed-name, title, write-activity-id?)
    ('d74-ta-entry-with-id', 'D74 TA with-id', True),
    ('d74-ta-entry-no-id', 'D74 TA no-id', False),
]


def sh(cmd, check=False):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True)
    if check and r.returncode != 0:
        print('FAIL: %s\n%s%s' % (cmd, r.stdout, r.stderr))
        sys.exit(1)
    return r.returncode, (r.stdout or '') + (r.stderr or '')


def main():
    if not os.path.isfile(IMG):
        print('FAIL: no %s' % IMG)
        sys.exit(1)

    stage = '/tmp/d74-stage'
    sh('mkdir -p %s' % stage, check=True)
    sh('%s -w -R "rm -r %s" %s' % (DBFS, DS, IMG))  # idempotency; error ok

    lines = []
    nfiles = 0

    def mkdir(p):
        lines.append('mkdir %s' % p)
        lines.append('sif %s uid 1000' % p)
        lines.append('sif %s gid 1000' % p)
        lines.append('sif %s mode 040755' % p)

    def write(content, remote):
        nonlocal nfiles
        name = '%08d' % nfiles
        nfiles += 1
        local = os.path.join(stage, name)
        with open(local, 'wb') as fh:
            fh.write(content.encode())
        lines.append('write %s %s' % (local, remote))
        lines.append('sif %s uid 1000' % remote)
        lines.append('sif %s gid 1000' % remote)
        lines.append('sif %s mode 0100644' % remote)

    # tree skeleton; mkdir on an existing path errors but -f continues.
    # /olpc matches what xweetx-session creates on first boot (700, uid 1000).
    lines.append('mkdir /olpc')
    lines.append('sif /olpc uid 1000')
    lines.append('sif /olpc gid 1000')
    lines.append('sif /olpc mode 040700')
    mkdir('/olpc/.sugar')
    mkdir('/olpc/.sugar/default')
    mkdir(DS)
    mkdir(DS + '/checksums')
    mkdir(DS + '/checksums/queue')
    write('6\n', DS + '/version')

    ts = str(int(time.time()))
    prefixes = set()
    for seed, title, with_id in ENRIES:
        uid = str(uuid.uuid5(UID_NS, seed))
        assert len(uid) == 36, uid
        pre = uid[:2]
        if pre not in prefixes:
            prefixes.add(pre)
            mkdir('%s/%s' % (DS, pre))
        ed = '%s/%s/%s' % (DS, pre, uid)
        mkdir(ed)
        mkdir(ed + '/metadata')
        meta = ed + '/metadata'
        write(title, meta + '/title')
        write(ts, meta + '/timestamp')
        write(BUNDLE, meta + '/activity')
        if with_id:
            # 2026-12-20: the id MUST be dash-free 40-hex like the real
            # create_activity_id() output (verified in-guest: 40 hex chars,
            # no separators; NOTE uuid5().hex is only 32 -- wrong length).
            # A dashed string reaches ActivityService's dbus object path and
            # the activity dies at startup: ValueError: Invalid object path
            # '/org/laptop/Activity/<id>': contains invalid character '-'
            # (seen live 2026-12-20, first repro attempt). sha1 hexdigest =
            # exactly 40 hex chars, deterministic for idempotent reseeds.
            import hashlib as _hl
            write(_hl.sha1((seed + '-act').encode()).hexdigest(),
                  meta + '/activity_id')
        write('0', meta + '/keep')
        write('green', meta + '/icon-color')
        write('0', meta + '/title_set_by_user')
        write('text/plain', meta + '/mime_type')
        # 2026-12-20: field-compare vs a LIVE journal entry on the .93 card
        # showed real entries carry 17 fields, we wrote 8/7. resume() reads
        # metadata['uid'] BY INDEX -- a seeded entry without it raises KeyError
        # inside the activation handler and NOTHING launches, silently (row
        # selects, no error, no log). These were added after that debug cycle;
        # keep them or reseeds reproduce the dead-entry trap.
        import hashlib
        write(uid, meta + '/uid')
        write(ts, meta + '/creation_time')
        write(ts, meta + '/launch-times')
        write('1998', meta + '/filesize')
        write(hashlib.md5((title + uid).encode()).hexdigest(), meta + '/checksum')
        write(time.strftime('%Y-%m-%dT%H:%M:%S.000000', time.gmtime()), meta + '/mtime')
        write('private', meta + '/share-scope')
        write('0', meta + '/spent-times')
        print('entry %s: uid=%s activity_id=%s'
              % (seed, uid, 'yes' if with_id else 'NO'))

    script = os.path.join(stage, 'script.fls')
    with open(script, 'w') as fh:
        fh.write('\n'.join(lines) + '\n')
    print('seed script: %d commands, %d staged files' % (len(lines), nfiles))

    rc, out = sh('%s -w -f %s %s 2>&1' % (DBFS, script, IMG))
    errs = [l for l in out.splitlines()
            if 'error' in l.lower() or 'fail' in l.lower()]
    if errs:
        print('WARN: %d debugfs error lines (first 5):' % len(errs))
        for l in errs[:5]:
            print('  ' + l)

    # ---- verify ----
    vdir = '/tmp/d74-verify'
    sh('rm -rf %s; mkdir -p %s' % (vdir, vdir), check=True)
    sh('%s -R "rdump %s %s" %s >/dev/null 2>&1' % (DBFS, DS, vdir, IMG))
    root = os.path.join(vdir, 'datastore')
    count = 0
    for pre in os.listdir(root):
        pp = os.path.join(root, pre)
        if os.path.isdir(pp) and len(pre) == 2:
            for g in os.listdir(pp):
                if len(g) == 36 and os.path.isdir(os.path.join(pp, g)):
                    count += 1
    print('VERIFY: entry dirs found = %d (expect %d)' % (count, len(ENRIES)))
    if count != len(ENRIES):
        sys.exit(1)
    for seed, title, with_id in ENRIES:
        uid = str(uuid.uuid5(UID_NS, seed))
        pre = uid[:2]
        ed = os.path.join(root, pre, uid, 'metadata')
        files = sorted(os.listdir(ed)) if os.path.isdir(ed) else []
        has_aid = 'activity_id' in files
        ok = has_aid == with_id
        aid_shape = ''
        if has_aid:
            with open(os.path.join(ed, 'activity_id')) as fh:
                aid = fh.read().strip()
            # real create_activity_id() shape: 40 hex chars, no separators
            ok = ok and len(aid) == 40 and all(c in '0123456789abcdef' for c in aid)
            aid_shape = ' aid=%s%s' % (aid[:8] + '...', ' OK' if ok else ' BAD-SHAPE')
        print('  %s: %d metadata files, activity_id=%s %s%s'
              % (seed, len(files), has_aid, 'OK' if ok else 'MISMATCH', aid_shape))
        if not ok:
            sys.exit(1)
    print('seed OK')


if __name__ == '__main__':
    main()