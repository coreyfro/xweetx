#!/usr/bin/env python3
"""Importtime nesting is POSTORDER: a line's parent = nearest FOLLOWING line with strictly smaller indent."""
import re, os

here = os.path.dirname(os.path.abspath(__file__))
pat = re.compile(r'^import time:\s+(\d+) \|\s+(\d+) \|\s+(\S+)')

def parse(fn):
    rows = []
    with open(os.path.join(here, fn)) as f:
        for line in f:
            m = pat.match(line)
            if m:
                pkgfield = line.rstrip('\n').split('|')[-1]  # hierarchy indent lives after the LAST pipe
                rows.append({'ind': len(pkgfield) - len(pkgfield.lstrip()), 'self': int(m.group(1)),
                             'cum': int(m.group(2)), 'pkg': m.group(3)})
    return rows

def ancestors(rows, i):
    """Postorder: walk FORWARD for strictly smaller indents."""
    chain, target = [], rows[i]['ind']
    for j in range(i + 1, len(rows)):
        if rows[j]['ind'] < target:
            chain.append(rows[j])
            target = rows[j]['ind']
            if target == 0:
                break
    return chain  # parent -> grandparent -> ... (indent decreasing)

for fn in ['c4-jarabe2.txt', 'c4-jarabe3.txt']:
    rows = parse(fn)
    total = max(r['cum'] for r in rows) / 1e6
    jrows = [(i, r) for i, r in enumerate(rows) if 'journal' in r['pkg']]
    print(f"== {fn}: total={total:.2f}s, {len(jrows)} journal* lines")
    # ancestor chains
    chains = {}
    for i, r in jrows:
        chains[r['pkg']] = [a['pkg'] for a in ancestors(rows, i)]
    ja = chains.get('jarabe.journal.journalactivity', [])
    print(f"   journalactivity ancestor chain: {ja}")
    jt = chains.get('jarabe.journal.journaltoolbox', [])
    print(f"   journaltoolbox  ancestor chain: {jt}")
    # common ancestors of ALL journal modules
    common = set(chains[jrows[0][1]['pkg']])
    for pkg, ch in chains.items():
        common &= set(ch)
    print(f"   common ancestors of all {len(jrows)} journal modules: {sorted(common)}")
    # Journal stack cost = cum of the deepest common ancestor (tightest container)
    if common:
        cand = [(r['pkg'], r['ind'], r['cum']) for r in rows if r['pkg'] in common]
        pkg, ind, cum = max(cand, key=lambda x: x[1])
        print(f"   tightest container of the whole Journal stack: `{pkg}` (indent {ind}, cum {cum/1e6:.2f}s = {100*cum/1e6/total:.0f}% of total)")
    ja_cum = [r['cum'] for r in rows if r['pkg'] == 'jarabe.journal.journalactivity'][0]
    print(f"   journalactivity cum={ja_cum/1e6:.2f}s = {100*ja_cum/1e6/total:.0f}% of total")
    # keyhandler own cost
    kh = [r for r in rows if r['pkg'] == 'jarabe.view.keyhandler'][0]
    print(f"   keyhandler: cum={kh['cum']/1e6:.2f}s self={kh['self']/1e6:.2f}s")
    print()
