#!/usr/bin/env python3
"""bench-realworld.py — turn the owner's phone notes into the medians table.

A-185/D83. Input is the note shape docs/BENCH-REALWORLD.md asks for:

    stock r1: 1=12.3, 2=4.5, 3=none / r2: 1=11.8, ... / ours r1: 1=...

Tolerant of spacing, case, "round N" spellings, missing rows and missing
whole rounds; "none"/"n/a"/"-" count as "could not do it" (excluded from
medians, reported as such). Output: per-row medians (stock vs ours, ratio)
plus a spread flag for any cell whose round-to-round spread exceeds 20 % of
its median (one odd run should not move the median, but a wide spread is
worth a look at the video).

Usage:
    bench-realworld.py notes.txt      # or pipe notes on stdin
    bench-realworld.py --selftest     # run the built-in fake-note cases
"""
import re, sys, statistics

ROWS = {
    1:  "Boot to Home drawn",
    2:  "Write launch (first this boot)",
    3:  "Type + close Write",
    4:  "Write relaunch + close",
    5:  "Calculate launch + close",
    6:  "Paint launch + close",
    7:  "TurtleArt launch + close",
    8:  "Record launch + close",
    9:  "Journal open",
    10: "Resume Write entry",
    11: "Stick: Read test.pdf p1",
    12: "Read jump to p10 + close",
    13: "Three activities + Frame switch",
    14: "Terminal: free",
    15: "Shut down",
}
SYSTEMS = {"stock": "stock", "original": "stock", "ours": "ours"}

def parse_notes(text):
    """-> {system: {round: {row: float|None}}}; None = 'none'."""
    data = {}
    # Split on system markers; everything before the first marker is ignored
    # (phones prepend junk). Markers: stock/ours/original, optionally followed
    # by round info. Round segments: r1/r2/r3 or round 1/2/3.
    marker = re.compile(r"\b(stock|ours|original)\b", re.I)
    roundm = re.compile(r"\b(?:r|round)\s*([123])\b", re.I)
    item = re.compile(r"\b([1-9]|1[0-5])\s*=\s*([0-9]+(?:\.[0-9]+)?|none|n/?a|-)", re.I)

    pos = 0
    cur_sys = None
    cur_round = None
    # walk through the text; maintain last-seen system/round as defaults
    for m in re.finditer(r"\b(?:stock|ours|original)\b|\b(?:r|round)\s*[123]\b|\b(?:[1-9]|1[0-5])\s*=\s*(?:[0-9]+(?:\.[0-9]+)?|none|n/?a|-)|/", text, re.I):
        tok = m.group(0)
        low = tok.lower()
        if low in SYSTEMS:
            cur_sys = SYSTEMS[low]
            data.setdefault(cur_sys, {})
        elif re.match(r"^(r|round)\s*[123]$", low):
            rm = roundm.match(tok)
            if rm:
                cur_round = int(rm.group(1))
                if cur_sys:
                    data[cur_sys].setdefault(cur_round, {})
        elif "=" in tok:
            im = item.match(tok)
            if im and cur_sys and cur_round:
                val = im.group(2).lower()
                data[cur_sys][cur_round][int(im.group(1))] = \
                    None if val in ("none", "n/a", "-", "na") else float(val)
        # "/" is just a separator; nothing to do
    # prune empty rounds: a stray "r2" mention (or a header with no values
    # after it) must not invent a round -- no items == missing round
    for sysname in list(data):
        data[sysname] = {rd: items for rd, items in data[sysname].items() if items}
    return data

def cell(values):
    """values: list of float|None across rounds -> (median|None, spread_pct|None, n_none)."""
    nums = [v for v in values if v is not None]
    n_none = len(values) - len(nums)
    if not nums:
        return None, None, n_none
    med = statistics.median(nums)
    spread = (max(nums) - min(nums)) if len(nums) > 1 else 0.0
    pct = (spread / med * 100.0) if med else None
    return med, pct, n_none

def table(data):
    lines = []
    flags = [0]
    lines.append(f"{'row':>3}  {'action':34}  {'stock':>8}  {'ours':>8}  {'ratio':>6}  flags")
    lines.append("-" * 82)
    for r in sorted(ROWS):
        meds, pcts, nones = {}, {}, {}
        for sysname in ("stock", "ours"):
            vals = []
            for rd in sorted(data.get(sysname, {})):
                vals.append(data[sysname][rd].get(r, "MISSING"))
            med, pct, n_none = cell([v for v in vals if v != "MISSING"])
            meds[sysname], pcts[sysname], nones[sysname] = med, pct, n_none
        def fmt(med, pct):
            if med is None:
                return "   none"
            s = f"{med:7.1f}"
            if pct is not None and pct > 20.0:
                s += f" !spread {pct:.0f}%"
                flags[0] += 1
            return s
        stock_s = fmt(meds["stock"], pcts["stock"])
        ours_s  = fmt(meds["ours"],  pcts["ours"])
        if meds["stock"] and meds["ours"]:
            ratio = f"{meds['ours']/meds['stock']:5.2f}"
        else:
            ratio = "     -"
        miss = []
        for sysname in ("stock", "ours"):
            if nones[sysname]:
                miss.append(f"{sysname}:{nones[sysname]}x-none")
        lines.append(f"{r:>3}  {ROWS[r]:34}  {stock_s}  {ours_s}  {ratio}  {' '.join(miss)}")
    lines.append("-" * 82)
    lines.append("ratio = ours/stock (<1 means ours faster). '!' = round spread >20% of median.")
    return "\n".join(lines), flags[0]

def main():
    if len(sys.argv) > 1 and sys.argv[1] == "--selftest":
        rc = selftest()
        sys.exit(rc)
    if len(sys.argv) > 1:
        text = open(sys.argv[1]).read()
    else:
        text = sys.stdin.read()
    data = parse_notes(text)
    if not data or not any(data.get(s) for s in ("stock", "ours")):
        print("ERROR: no parsable notes found (expected e.g. 'stock r1: 1=12.3, 2=4.5 / ours r1: ...')",
              file=sys.stderr)
        sys.exit(2)
    out, nflags = table(data)
    print(out)
    if nflags:
        print(f"({nflags} spread flag(s) above)")

FAKE_GOOD = """
stock r1: 1=45.2, 2=6.1, 3=8.4, 4=3.9, 5=4.2, 6=4.5, 7=5.8, 8=6.2, 9=2.1, 10=3.3, 11=7.7, 12=2.8, 13=9.9, 14=5.5, 15=12.1
stock r2: 1=44.8, 2=6.4, 3=8.1, 4=4.1, 5=4.0, 6=4.7, 7=5.5, 8=6.0, 9=2.3, 10=3.1, 11=7.9, 12=2.9, 13=10.2, 14=5.3, 15=12.4
stock r3: 1=46.0, 2=6.0, 3=8.8, 4=3.8, 5=4.4, 6=4.4, 7=6.1, 8=6.5, 9=2.0, 10=3.5, 11=7.5, 12=2.7, 13=9.5, 14=5.8, 15=11.9
ours r1: 1=38.5, 2=3.2, 3=5.1, 4=2.4, 5=2.6, 6=2.8, 7=3.4, 8=3.9, 9=1.4, 10=2.2, 11=4.8, 12=1.9, 13=6.1, 14=3.7, 15=9.8
ours r2: 1=37.9, 2=3.4, 3=4.9, 4=2.5, 5=2.5, 6=2.9, 7=3.2, 8=4.1, 9=1.5, 10=2.0, 11=5.0, 12=2.0, 13=6.4, 14=3.5, 15=10.1
ours r3: 1=39.2, 2=3.1, 3=5.3, 4=2.3, 5=2.7, 6=2.7, 7=3.6, 8=3.8, 9=1.3, 10=2.3, 11=4.6, 12=1.8, 13=5.9, 14=3.9, 15=9.5
"""

FAKE_NONE_MISSING = """
# messy: extra spaces, CASE, a 'none', a missing round, a missing row
Stock  R1:  1=45.2 ,  2=6.1, 3=NONE, 5=4.2, 9=2.1, 11=7.7, 14=5.5
ours r1: 1=38.5, 2=3.2, 3=5.1, 5=2.6, 9=1.4, 11=4.8, 14=3.7
OURS round 2: 1=37.9, 2=3.4, 3=4.9, 5=2.5, 9=1.5, 11=5.0, 14=3.5
stock r3: 1=46.0, 2=6.0, 3=8.8, 5=4.4, 9=2.0, 11=7.5, 14=5.8   (r2 never sent)
"""

FAKE_WIDE_SPREAD = """
stock r1: 1=45.0, 2=6.0
stock r2: 1=45.2, 2=6.1
stock r3: 1=70.0, 2=6.2
ours r1: 1=38.0, 2=3.0
ours r2: 1=38.2, 2=3.1
ours r3: 1=38.4, 2=25.0
"""

def selftest():
    ok = True
    # case 1: well-formed notes -> medians are the middle round's values
    d = parse_notes(FAKE_GOOD)
    assert set(d) == {"stock", "ours"}, d.keys()
    med_s1 = cell([d["stock"][r][1] for r in (1, 2, 3)])[0]
    assert abs(med_s1 - 45.2) < 1e-9, med_s1
    med_o1 = cell([d["ours"][r][1] for r in (1, 2, 3)])[0]
    assert abs(med_o1 - 38.5) < 1e-9, med_o1
    print("case 1 (well-formed): medians OK (stock r1 median %.1f, ours %.1f)" % (med_s1, med_o1))
    # case 2: 'none' excluded, missing round/row tolerated
    d2 = parse_notes(FAKE_NONE_MISSING)
    assert d2["stock"][1][3] is None, "NONE not parsed"
    assert 2 not in d2["stock"], "missing round should be absent"
    assert 4 not in d2["stock"][1], "unlisted row should be absent"
    med2 = cell([d2["stock"][r].get(3) for r in (1, 3)])[0]
    assert med2 is not None and abs(med2 - 8.8) < 1e-9, med2  # only r3 has a number
    print("case 2 (none + missing round/row): OK (row 3 stock median %.1f from r3 only)" % med2)
    # case 3: wide spreads flagged
    d3 = parse_notes(FAKE_WIDE_SPREAD)
    med, pct, _ = cell([d3["stock"][r][1] for r in (1, 2, 3)])
    assert pct and pct > 20.0, (med, pct)   # 45.0,45.2,70.0 -> spread 25/45.2 ~ 55%
    med2, pct2, _ = cell([d3["ours"][r][2] for r in (1, 2, 3)])
    assert pct2 and pct2 > 20.0, (med2, pct2)  # 3.0,3.1,25.0
    print("case 3 (wide spread): flagged OK (stock r1 spread %.0f%%, ours r2 spread %.0f%%)" % (pct, pct2))
    # render all three and make sure the table prints without crashing
    for notes in (FAKE_GOOD, FAKE_NONE_MISSING, FAKE_WIDE_SPREAD):
        t, _ = table(parse_notes(notes))
        assert "ratio" in t
    print("case 4 (table renders on all three): OK")
    print("SELFTEST PASS")
    return 0 if ok else 1

if __name__ == "__main__":
    main()