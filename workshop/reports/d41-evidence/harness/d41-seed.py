#!/usr/bin/env python3
"""d41-seed.py — seed 200 Journal entries into a vxo rootfs COPY (D41).

Same seeder as D36 (d36-seed.py) with the image path parameterised:

    python3 d41-seed.py /path/to/rootfs.img

Runs on smarty with the VM STOPPED. Creates /home/olpc/.sugar/default/
datastore (carquinyol layout v6) with N=200 entries owned by olpc
(uid/gid 1000), NO index dir and NO ds_clean/index_updated flags, so the
DataStore service does a full index rebuild at first Journal open — the
realistic "journal accumulated 200 entries" state, and the exact D36 seed
(entry UIDs are the same deterministic uuid5 values, titles identical).

Idempotent: rm -r's any previous datastore dir in the copy first.
Verify after: rdump back, count 36-char entry dirs, spot-check metadata,
zebra known-answer count.
"""
import os
import subprocess
import sys
import time
import uuid

IMG = os.path.expanduser(sys.argv[1] if len(sys.argv) > 1
                         else '~/vxo-d40/rootfs.img')
DBFS = '/sbin/debugfs'
DS = '/home/olpc/.sugar/default/datastore'
HOME_DS_PARENT = '/home/olpc/.sugar/default'
N = 200
BUNDLES = ['org.laptop.Calculate', 'org.laptop.Chat', 'vu.lux.olpc.Maze',
           'org.laptop.Memorize', 'org.laptop.Oficina',
           'org.laptop.sugar.ReadActivity', 'org.laptop.Terminal',
           'org.laptop.TurtleArtActivity', 'org.laptop.AbiWordActivity']
ICON_COLORS = ['blue', 'green', 'red', 'yellow']
UID_NS = uuid.NAMESPACE_URL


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

    stage = '/tmp/d41-stage'
    sh('mkdir -p %s' % stage, check=True)

    # wipe any previous seed (idempotency); error ok when absent
    sh('%s -w -R "rm -r %s" %s' % (DBFS, DS, IMG))

    lines = []          # debugfs script lines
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

    # tree skeleton. NB: /home/olpc/.sugar/default already exists in the
    # D40-seeded copy (owner.key etc.); debugfs mkdir on an existing path
    # errors but the -f script continues, and the writes below still land.
    mkdir('/home/olpc')
    mkdir('/home/olpc/.sugar')
    mkdir(HOME_DS_PARENT)
    mkdir(DS)
    mkdir(DS + '/checksums')
    mkdir(DS + '/checksums/queue')
    write('6\n', DS + '/version')

    base = int(time.time())
    two_char_dirs = set()
    for i in range(N):
        uid = str(uuid.uuid5(UID_NS, 'd36-entry-%03d' % i))
        assert len(uid) == 36, uid
        pre = uid[:2]
        if pre not in two_char_dirs:
            two_char_dirs.add(pre)
            mkdir('%s/%s' % (DS, pre))
        ed = '%s/%s/%s' % (DS, pre, uid)
        mkdir(ed)
        mkdir(ed + '/metadata')
        if i % 10 == 0:
            title = 'zebraquixotic report %03d' % i
        else:
            title = 'D36 entry %03d' % i
        ts = base - (N - 1 - i) * 30240   # ~8.4 h apart, oldest = entry 000
        meta = ed + '/metadata'
        write(title, meta + '/title')
        write(str(ts), meta + '/timestamp')
        write(BUNDLES[i % len(BUNDLES)], meta + '/activity')
        write(str(uuid.uuid5(UID_NS, 'd36-act-%03d' % i)),
              meta + '/activity_id')
        write('0', meta + '/keep')
        write(ICON_COLORS[i % len(ICON_COLORS)], meta + '/icon-color')
        write('0', meta + '/title_set_by_user')
        write('text/plain', meta + '/mime_type')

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
    vdir = '/tmp/d41-verify'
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
    print('VERIFY: entry dirs found = %d (expect %d)' % (count, N))
    if count != N:
        sys.exit(1)
    # spot-check one entry + ownership
    rc, out = sh('%s -R "stat %s/00/%s" %s 2>&1 | head -6'
                 % (DBFS, DS,
                    str(uuid.uuid5(UID_NS, 'd36-entry-000')), IMG))
    print(out)
    rc, out = sh('find %s -path "*/metadata" -type d | head -1' % vdir)
    md = out.strip().splitlines()
    if md:
        d = md[0]
        print('metadata keys:', sorted(os.listdir(d)))
        print('title:', open(os.path.join(d, 'title')).read())
        print('timestamp:', open(os.path.join(d, 'timestamp')).read())
    zc = 0
    for dp, _, fns in os.walk(root):
        if 'title' in fns:
            t = open(os.path.join(dp, 'title')).read()
            if 'zebraquixotic' in t:
                zc += 1
    print('VERIFY: zebraquixotic titles = %d (expect 20)' % zc)
    if zc != 20:
        sys.exit(1)
    print('D41 SEED DONE: %d entries, layout v6, no index (rebuild on first open)'
          % N)


if __name__ == '__main__':
    main()