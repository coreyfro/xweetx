#!/usr/bin/env python3
"""og.py - the pieces of the hands-free films of the original system (K47).

  og.py initrd OS883.IMG OUT               take the original's own initrd out of OLPC's release file
  og.py pack INITRD OGCLICK PLAN OUT       that initrd + our pointer + a plan = og.img
  og.py plan recon [--wait S]              a plan that opens nothing: the pointer at four known places, then the
                                           activity list: its end, then 1, 2, 3, 4 and 5 steps up from there
  og.py plan round POSITIONS [--wait S]    a plan that opens the activities one after another
  og.py plan ours                          the same for our own system, in its List view
  og.py map X1,Y1 X2,Y2 X3,Y3 X4,Y4  NAME=X,Y ...
        from film pixels to screen pixels. The first four are the tip of the pointer in the recon film,
        in the recon plan's order; then the middle of each icon in the list view that shows it whole.
        Prints NAME X Y. Add how many steps up from the end that view was, and the four lines are a POSITIONS file:
            Calculate 84 260 3

Plans go to standard output. Nothing here talks to an XO.
"""
import hashlib
import os
import struct
import sys
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
INITRD = b'initrd-2.6.35.13_xo1-20111005.1403.olpc.c2bd7b9.img'
INITRD_SHA = '99ec6be9455eb72d09d9e5a7db8afe45ae7a6677aca339cfbd1fa72ea27fb713'
MARKS = ((100, 100), (1100, 100), (1100, 800), (100, 800))
PARK = (1180, 880)
# The List view on both systems: there a click starts a new document. In the original's ring it reopens the last one.
# Paint last: ours can't be closed with a click.
ORDER = ('Calculate', 'TurtleArt', 'Write', 'Paint')
HOLD, ASK, HOME = 40, 5, 8      # seconds: open, for the "name this entry" box, back at Home
ORIGINAL = {'List': (1088, 37), 'Stop': (1088, 37), 'Tick': (1085, 114), 'Down': (1194, 860), 'Up': (1194, 125)}
OURS = {'Write': (84, 536), 'Calculate': (84, 88), 'TurtleArt': (84, 480), 'Paint': (84, 312),
        'List': (1119, 30), 'Stop': (1119, 26)}


def die(msg):
    sys.exit('og.py: ' + msg)


def read(path):
    with open(path, 'rb') as f:
        return f.read()


def initrd(img, out):
    """A small reader for JFFS2, only as much as one file needs."""
    m = read(img)
    inode, version, pieces, at = None, -1, [], 0
    for look in ('name', 'data'):
        at = 0
        while at < len(m) - 12:
            magic, kind, size = struct.unpack_from('<HHI', m, at)
            if magic != 0x1985 or size < 12:
                at = (at // 0x20000 + 1) * 0x20000 if magic == 0xffff else at + 4
                continue
            if look == 'name' and kind == 0xe001:
                ver, ino = struct.unpack_from('<II', m, at + 16)
                if m[at + 40:at + 40 + m[at + 28]] == INITRD and ver > version and ino:
                    inode, version = ino, ver
            if look == 'data' and kind == 0xe002 and struct.unpack_from('<I', m, at + 12)[0] == inode:
                ver = struct.unpack_from('<I', m, at + 16)[0]
                off, clen, dlen = struct.unpack_from('<III', m, at + 44)
                pieces.append((ver, off, dlen, m[at + 56], m[at + 68:at + 68 + clen]))
            at += (size + 3) & ~3
        if inode is None:
            die('no initrd in %s: is it os883.img?' % img)
    data = bytearray()
    for ver, off, dlen, how, raw in sorted(pieces):
        if how not in (0, 1, 6):
            die('a compression this small reader does not know: %d' % how)
        raw = raw if how == 0 else bytes(dlen) if how == 1 else zlib.decompress(raw)
        data[len(data):] = bytes(max(0, off + dlen - len(data)))
        data[off:off + dlen] = raw
    if hashlib.sha256(data).hexdigest() != INITRD_SHA:
        die('the initrd came out different from the expected one; not written')
    with open(out, 'wb') as f:
        f.write(data)


def steps(text):
    return [line.split() for line in text.splitlines() if line.strip() and not line.startswith('#')]


def check(text):
    """The original must always come back to us: refuse a plan that might not."""
    plan = steps(text)
    if not plan or plan[-1] != ['restart']:
        die('a plan for the original must end with "restart"')
    total = 0
    for s in plan[:-1]:
        if s[0] == 'wait' and len(s) == 2 and s[1].isdigit():
            total += int(s[1])
            if int(s[1]) > 150000:
                die('one wait is over 150 s: the original dims its screen at 180 s')
        elif s[0] == 'move' and len(s) == 3 and int(s[1]) < 1200 and int(s[2]) < 900:
            pass
        elif s != ['click']:
            die('not a step for the original: ' + ' '.join(s))
    if total > 900000:
        die('the plan is longer than 15 minutes')


def pack(base, helper, plan, out):
    if hashlib.sha256(read(base)).hexdigest() != INITRD_SHA:
        die("%s is not the original's initrd" % base)
    if read(helper)[:4] != b'\x7fELF' or read(helper)[18:20] != b'\x03\x00':
        die('%s is not a 32-bit x86 program' % helper)
    check(read(plan).decode())
    files = [('og', 0o40755, b''), ('og/ogclick', 0o100755, read(helper)), ('og/plan', 0o100644, read(plan)),
             ('pre-pivot', 0o40755, b''),
             ('pre-pivot/05ogclick.sh', 0o100755, read(os.path.join(HERE, 'ogclick-hook.sh'))),
             ('TRAILER!!!', 0, b'')]
    cpio = b''
    for n, (name, mode, data) in enumerate(files):
        name = name.encode() + b'\0'
        head = (n + 1, mode, 0, 0, 2 if mode & 0o40000 else 1, 0, len(data), 0, 0, 0, 0, len(name), 0)
        cpio += b'070701' + b''.join(b'%08X' % v for v in head) + name
        cpio += bytes(-len(cpio) % 4) + data
        cpio += bytes(-len(cpio) % 4)
    gz = zlib.compressobj(9, zlib.DEFLATED, 31)
    with open(out, 'wb') as f:
        f.write(read(base) + gz.compress(cpio) + gz.flush())


def wait(seconds):
    return ['wait %d' % (seconds * 1000)]


def at(place, click=True):
    return ['move %d %d' % place] + (['wait 500', 'click'] if click else [])


def tap(place):
    return ['move %d %d' % place, 'wait 150', 'click', 'wait 150']


def scroll(up):
    """The original's activity list: to its end, then some steps up."""
    return tap(ORIGINAL['Down']) * 10 + tap(ORIGINAL['Up']) * up + wait(2)


def awake(seconds):
    """Wait, but move the pointer a little on the way so that the screen stays bright."""
    out = []
    while seconds > 100:
        out += wait(100) + at((PARK[0] - 10, PARK[1]), False) + at(PARK, False)
        seconds -= 100
    return out + wait(seconds)


def plan_recon(first):
    out = awake(first)
    for mark in MARKS:
        out += at(mark, False) + wait(8)
    out += at(ORIGINAL['List']) + wait(5) + scroll(0) + wait(10)
    for _ in range(5):
        out += tap(ORIGINAL['Up']) + wait(9)
    return out + at(PARK, False) + wait(5) + ['restart']


def plan_round(pos, first):
    out = awake(first) + at(pos['List']) + wait(5)
    for name in ORDER:
        out += scroll(pos[name][2]) + ['# ' + name] + at(pos[name][:2]) + wait(HOLD)
        if name != ORDER[-1]:
            out += at(pos['Stop']) + wait(ASK) + at(pos['Tick']) + wait(HOME)
    return out + wait(45) + ['restart']


def plan_ours():
    out = wait(3) + at(OURS['List']) + wait(5)
    for name in ORDER:
        out += ['# ' + name] + at(OURS[name]) + wait(HOLD)
        if name != ORDER[-1]:
            out += at(OURS['Stop']) + wait(ASK + HOME)
    return out + ['end']


def positions(path):
    pos = dict(ORIGINAL)
    for s in steps(read(path).decode()):
        if s[0] not in ORDER or len(s) != 4 or not (int(s[1]) < 1200 and int(s[2]) < 900 and int(s[3]) <= 5):
            die('a line of %s is not NAME X Y STEPS-UP: %s' % (path, ' '.join(s)))
        pos[s[0]] = (int(s[1]), int(s[2]), int(s[3]))
    missing = [n for n in ORDER if n not in pos]
    if missing:
        die('no position for ' + ', '.join(missing))
    return pos


def solve(m):
    n = len(m)
    for i in range(n):
        k = max(range(i, n), key=lambda r: abs(m[r][i]))
        if abs(m[k][i]) < 1e-9:
            die('these four marks are not a four-cornered shape')
        m[i], m[k] = m[k], m[i]
        m[i] = [v / m[i][i] for v in m[i]]
        for r in range(n):
            if r != i:
                m[r] = [a - m[r][i] * b for a, b in zip(m[r], m[i])]
    return [row[-1] for row in m]


def to_screen(args):
    if len(args) < 5 or any('=' not in a for a in args[4:]):
        die('map needs four marks and at least one NAME=X,Y')
    rows = []
    for mark, (u, v) in zip(args[:4], MARKS):
        x, y = map(float, mark.split(','))
        rows += [[x, y, 1, 0, 0, 0, -u * x, -u * y, u], [0, 0, 0, x, y, 1, -v * x, -v * y, v]]
    a, b, c, d, e, f, g, h = solve(rows)
    out = []
    for arg in args[4:]:
        name, place = arg.split('=')
        x, y = map(float, place.split(','))
        w = g * x + h * y + 1
        u, v = (a * x + b * y + c) / w, (d * x + e * y + f) / w
        if not (0 <= u < 1200 and 0 <= v < 900):
            die('%s is off the screen (%d, %d)' % (name, u, v))
        out.append('%s %d %d' % (name, round(u), round(v)))
    return out


def main(a):
    first = 0
    if '--wait' in a:
        i = a.index('--wait')
        first = int(a[i + 1])
        del a[i:i + 2]
    if a[:1] == ['initrd'] and len(a) == 3:
        return initrd(*a[1:])
    if a[:1] == ['pack'] and len(a) == 5:
        return pack(*a[1:])
    if a == ['plan', 'recon']:
        out = plan_recon(first or 130)
    elif a[:2] == ['plan', 'round'] and len(a) == 3:
        out = plan_round(positions(a[2]), first or 160)
    elif a == ['plan', 'ours']:
        out = plan_ours()
    elif a[:1] == ['map']:
        out = to_screen(a[1:])
    else:
        sys.exit(__doc__)
    print('\n'.join(out))


main(sys.argv[1:])
