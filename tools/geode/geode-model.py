#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Replay an xtrace log of RENDER requests through a model of EXA's
dispatch (xserver 21.1 exa_render.c / exa_glyphs.c / mirect.c) and the
geode driver's lx_check_composite (xf86-video-geode 2.18.2), and count
which operations reach the 2D engine and which fall back to the CPU.
Usage: geode_model.py LOG [--patched]"""
import re, sys, collections
patched = '--patched' in sys.argv
log = sys.argv[1]

FMT = {}          # format id -> name
PIC = {}          # picture id -> dict
DRAW = {}         # drawable id -> (w, h, depth)
ROOT_DEPTH = None

def fmtname(depth, a, am, r, rm, g, gm, b, bm):
    if depth == 32 and am == 0xff and r == 16: return 'a8r8g8b8'
    if depth == 32 and am == 0xff and r == 0: return 'a8b8g8r8'
    if depth == 24 and r == 16: return 'x8r8g8b8'
    if depth == 24 and r == 0: return 'x8b8g8r8'
    if depth == 16 and rm == 0x1f and r == 11: return 'r5g6b5'
    if depth == 16 and r == 0 and rm == 0x1f and gm == 0x3f: return 'b5g6r5'
    if depth == 8 and am == 0xff: return 'a8'
    if depth == 1: return 'a1'
    if depth == 4: return 'a4'
    return 'd%d' % depth

LXFMT = {'a8r8g8b8': 8, 'x8r8g8b8': 0, 'x8b8g8r8': 0, 'a4r4g4b4': 4,
         'a1r5g5b5': 1, 'r5g6b5': 0, 'b5g6r5': 0, 'r3g3b2': 0, 'a8': 8}
BPP = {'a8r8g8b8': 32, 'x8r8g8b8': 32, 'x8b8g8r8': 32, 'a8b8g8r8': 32,
       'r5g6b5': 16, 'b5g6r5': 16, 'a8': 8, 'a1': 1, 'a4': 4}
HAS_A = {'a8r8g8b8', 'a8b8g8r8', 'a8', 'a1', 'a4', 'a4r4g4b4', 'a1r5g5b5'}
OPS = ['Clear', 'Src', 'Dst', 'Over', 'OverReverse', 'In', 'InReverse',
       'Out', 'OutReverse', 'Atop', 'AtopReverse', 'Xor', 'Add', 'Saturate']
def src_alpha(op): return op in ('Over', 'In', 'Out', 'Atop', 'AtopReverse', 'Xor', 'OutReverse', 'InReverse') and op not in ('In','Out') or op in ('Atop','Xor','OverReverse')
# usesSrcAlpha / usesDstAlpha from lx_exa.c
def usesSrcAlpha(op): return op in ('Over', 'InReverse', 'OutReverse', 'Atop', 'AtopReverse', 'Xor') or op in ('Atop',)
def usesDstAlpha(op): return op in ('OverReverse', 'In', 'Out', 'Atop', 'AtopReverse', 'Xor')
def usesPasses(op): return op in ('Atop', 'AtopReverse', 'Xor')

stats = collections.Counter()
reasons = collections.Counter()

def integer_translation(t):
    return t is None or (t[0] == 1 and t[1] == 0 and t[3] == 0 and t[4] == 1
                         and t[6] == 0 and t[7] == 0 and t[8] == 1
                         and float(t[2]).is_integer() and float(t[5]).is_integer())

def lx_check(op, s, m, d):
    """Return None if accepted, else the fallback reason (line-for-line lx_check_composite)."""
    if OPS.index(op) > OPS.index('Add'): return 'op>Add'
    if m and m.get('solid') is not None: return 'solid/gradient mask'
    if s.get('gradient'): return 'gradient source'
    if m and op == 'Add': return 'Add with mask'
    if op == 'Add' and s['fmt'] in ('a8r8g8b8', 'x8r8g8b8', 'r5g6b5') and d['fmt'] == 'a8': return None
    if usesPasses(op) and not m: return 'multipass without mask'
    filt = s.get('filter', 'nearest')
    if filt not in ('nearest', 'fast', 'good', 'best'):
        if not (patched and integer_translation(s.get('transform'))):
            return 'bilinear/convolution filter'
    if m and m.get('transform') is not None: return 'mask transform'
    t = s.get('transform')
    if t is not None and not integer_translation(t):
        a, b, c, e = t[0], t[1], t[3], t[4]
        ok = t[8] == 1 and a == e and b == -c and (a, c) in ((1, 0), (0, 1), (-1, 0), (0, -1))
        if not ok: return 'non-trivial transform'
    if op != 'Add' and (s['fmt'] == 'a8' or d['fmt'] == 'a8'): return 'a8 src/dst (not Add)'
    if m and op != 'Clear':
        if m['fmt'] not in ('a8', 'a4'): return 'mask not a8/a4'
        if s.get('w') is not None and (s['w'] != 1 or s['h'] != 1): return 'mask with non-1x1 source'
        if not s.get('repeat') and s.get('solid') is None: return 'mask, non-repeat source'
    else:
        if s.get('solid') is not None: return 'solid source without mask'
    sf = LXFMT.get(s['fmt']); df = LXFMT.get(d['fmt'])
    if sf is None: return 'source format %s' % s['fmt']
    if df is None: return 'dest format %s' % d['fmt']
    if not m and sf == 0 and usesSrcAlpha(op): return 'needs src alpha'
    if not m and df == 0 and usesDstAlpha(op): return 'needs dst alpha'
    if sf == 0 and df != 0: return 'src no alpha, dst alpha'
    return None

def composite(op, s, m, d, w, h, kind):
    """exaComposite's tree; returns 'solid', 'copy', 'hw' or 'sw:<reason>'."""
    area = max(w, 1) * max(h, 1)
    res = None
    if not m and (op == 'Src' or (op == 'Over' and s['fmt'] not in HAS_A and s.get('solid') is None)):
        if (s.get('w') == 1 and s.get('h') == 1 and s.get('repeat')) or s.get('solid') is not None:
            res = 'solid'
        elif s.get('w') is not None and s.get('transform') is None and (s['fmt'] == d['fmt'] or op == 'Src') and not s.get('repeat'):
            res = 'copy'
    if res is None:
        r = lx_check(op, s, m, d)
        if r is None: res = 'hw'
        elif op == 'Over' and m and (m.get('ca') or (s.get('solid') is not None or (s.get('w') == 1 and s.get('h') == 1 and s.get('repeat')))):
            # magic two pass: OutReverse then Add, both with the mask
            r1 = lx_check('OutReverse', s, m, d); r2 = lx_check('Add', s, m, d)
            res = 'hw2' if (r1 is None and r2 is None) else 'sw:' + r
        else:
            res = 'sw:' + r
    cls = res.split(':')[0]
    stats[(kind, cls)] += 1
    stats[(kind, cls, 'px')] += area
    if cls == 'sw':
        reasons[(kind, res[3:])] += area

def P(pid):
    return PIC.setdefault(pid, {'fmt': '?'})

reqre = re.compile(r'RENDER-Request\(\d+,\d+\): (\w+) (.*)')
for line in open(log, errors='replace'):
    if 'Reply to QueryPictFormats' in line:
        for m in re.finditer(r'id=0x([0-9a-f]+) type=\w+\(0x\d+\) depth=0x([0-9a-f]+) red=0x([0-9a-f]+) redMask=0x([0-9a-f]+) green=0x([0-9a-f]+) greenMask=0x([0-9a-f]+) blue=0x([0-9a-f]+) blueMask=0x([0-9a-f]+) alpha=0x([0-9a-f]+) alphaMask=0x([0-9a-f]+)', line):
            i, dep, r, rm, g, gm, b, bm, a, am = [int(x, 16) for x in m.groups()]
            FMT[i] = fmtname(dep, a, am, r, rm, g, gm, b, bm)
        continue
    if ' CreatePixmap ' in line:
        m = re.search(r'depth=0x([0-9a-f]+) pid=0x([0-9a-f]+) drawable=0x[0-9a-f]+ width=(\d+) height=(\d+)', line)
        if m: DRAW[int(m.group(2), 16)] = (int(m.group(3)), int(m.group(4)), int(m.group(1), 16))
        continue
    m = reqre.search(line)
    if not m: continue
    req, rest = m.groups()
    kv = dict(re.findall(r'(\w+)=([^ ]+)', rest))
    if req == 'CreatePicture':
        pid = int(kv['pid'], 16); dr = int(kv['drawable'], 16)
        p = {'fmt': FMT.get(int(kv['format'], 16), '?')}
        if dr in DRAW: p['w'], p['h'] = DRAW[dr][:2]
        else: p['w'], p['h'] = 1200, 900   # a window
        if 'repeat=' in rest and not re.search(r'repeat=(false|None)', rest): p['repeat'] = True
        if 'componentAlpha=true' in rest: p['ca'] = True
        PIC[pid] = p
    elif req == 'ChangePicture':
        p = P(int(kv['picture'], 16))
        if re.search(r'repeat=(true|Normal|Pad|Reflect)', rest): p['repeat'] = True
        elif re.search(r'repeat=(false|None)', rest): p['repeat'] = False
        if 'componentAlpha=true' in rest: p['ca'] = True
    elif req == 'SetPictureFilter':
        P(int(kv['picture'], 16))['filter'] = re.search(r"name='(\w*)'", rest).group(1)
    elif req == 'SetPictureTransform':
        t = [round(float(x), 6) for x in re.search(r'transform=([-0-9.,]+)', rest).group(1).rstrip(',;').split(',')]
        ident = t == [1, 0, 0, 0, 1, 0, 0, 0, 1]
        P(int(kv['picture'], 16))['transform'] = None if ident else t
    elif req == 'CreateSolidFill':
        PIC[int(kv['picture'], 16)] = {'fmt': 'a8r8g8b8', 'solid': 1}
    elif req in ('CreateLinearGradient', 'CreateRadialGradient', 'CreateConicalGradient'):
        PIC[int(kv['picture'], 16)] = {'fmt': 'a8r8g8b8', 'gradient': 1}
    elif req == 'FreePicture':
        PIC.pop(int(kv['picture'], 16), None)
    elif req == 'Composite':
        op = re.search(r'op=([A-Za-z]+)', rest).group(1)
        s = P(int(kv['src'], 16)); d = P(int(kv['dst'], 16))
        mk = 0 if kv['mask'].startswith('None') else int(kv['mask'], 16); mm = P(mk) if mk else None
        composite(op, s, mm, d, int(kv['width']), int(kv['height']), 'Composite')
    elif req == 'Trapezoids' or req == 'Triangles':
        op = re.search(r'op=([A-Za-z]+)', rest).group(1)
        s = P(int(kv['src'], 16)); d = P(int(kv['dst'], 16))
        # exaTrapezoids: rasterise into an a8 mask on the CPU, then one Composite
        stats[('Trapezoids', 'raster-cpu')] += 1
        composite(op, s, {'fmt': 'a8'}, d, 40, 20, 'Trapezoids')
    elif req.startswith('CompositeGlyphs'):
        op = re.search(r'op=([A-Za-z]+)', rest).group(1)
        s = P(int(kv['src'], 16)); d = P(int(kv['dst'], 16))
        n = max(1, rest.count('glyph'))
        if not kv.get('maskFormat', 'None').startswith('None'):
            composite('Add', {'fmt': 'a8', 'w': 64, 'h': 64}, None, {'fmt': 'a8'}, 8, 12, 'Glyphs:to-mask')
            composite(op, s, {'fmt': 'a8'}, d, 8 * n, 12, 'Glyphs:mask-to-dst')
        else:
            composite(op, s, {'fmt': 'a8'}, d, 8 * n, 12, 'Glyphs:direct')
    elif req == 'FillRectangles':
        op = re.search(r'op=([A-Za-z/]+)', rest).group(1).split('/')[-1]
        alpha = re.search(r'alpha=0x([0-9a-f]+)', rest)
        if alpha and int(alpha.group(1), 16) == 0xffff and op == 'Over': op = 'Src'
        d = P(int(kv['dst'], 16))
        n = rest.count('{x=')
        if op in ('Src', 'Clear'):
            stats[('FillRectangles', 'solid')] += n
        else:
            for _ in range(n):
                composite(op, {'fmt': 'a8r8g8b8', 'solid': 1}, None, d, 50, 20, 'FillRectangles')

kinds = sorted({k[0] for k in stats})
print('%-20s %8s %8s %8s %8s %8s' % ('request', 'solid', 'copy', 'hw', 'hw2pass', 'CPU'))
for k in kinds:
    print('%-20s %8d %8d %8d %8d %8d' % (k, stats[(k, 'solid')], stats[(k, 'copy')], stats[(k, 'hw')], stats[(k, 'hw2')], stats[(k, 'sw')]))
print('\nCPU fallbacks by reason (operations, weighted by pixels):')
tot = sum(reasons.values()) or 1
for (k, r), v in reasons.most_common(12):
    print('  %5.1f%%  %-20s %s' % (100.0 * v / tot, k, r))
