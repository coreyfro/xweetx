#!/usr/bin/env python3
"""K25 delta analysis: parse io.csv, print per-leg numbers for the report."""
import sys

rows = {}
order = []
with open(sys.argv[1]) as f:
    hdr = f.readline().rstrip('\n').split('\t')
    for line in f:
        p = line.rstrip('\n').split('\t')
        if len(p) < 9 or not p[0]:
            continue
        tag, up = p[0], float(p[1])
        # p: 0 tag, 1 uptime, 2 utc, 3 reads, 4 rsectors, 5 rms, 6 writes,
        #    7 wsectors, 8 wms, 9 doing_io_ms, 10..16 cpu jiffies
        keys = ['reads','rsectors','rms','writes','wsectors','wms','doing_io_ms']
        rec = dict(zip(keys, [int(x) if x else 0 for x in p[3:10]]))
        rec['tag'] = tag; rec['uptime_s'] = up
        cpu = [int(x) if x else 0 for x in p[10:17]]
        rec['cpu'] = dict(zip(['user','sys','idle','iowait','irq','sirq','steal'], cpu))
        # duplicate tags: keep list (the failed-attempt PRE/WIN pair shares tags)
        rows.setdefault(tag, []).append(rec)
        order.append((tag, up))

def d(a, b, key):  # delta a->b
    return b[key] - a[key]

def leg(name, pre, post, wall_s, note=''):
    rsec = d(pre, post, 'rsectors'); rms = d(pre, post, 'rms')
    wsec = d(pre, post, 'wsectors'); wms = d(pre, post, 'wms')
    rr = d(pre, post, 'reads'); wr = d(pre, post, 'writes')
    busy = rms + wms
    i0 = pre['cpu']['iowait']; i1 = post['cpu']['iowait']
    tot = sum(post['cpu'][k] - pre['cpu'][k] for k in ['user','sys','idle','iowait','irq','sirq','steal'])
    print(f"{name}: wall={wall_s:.2f}s reads={rr} req / {rsec*512/1e6:.2f} MB / {rms} ms | "
          f"writes={wr} req / {wsec*512/1e6:.2f} MB / {wms} ms | busy={busy} ms ({busy/(wall_s*1000)*100:.1f}% of wall) | "
          f"iowait d={i1-i0} of {tot} jiffies ({(i1-i0)/tot*100 if tot else 0:.1f}%) {note}")

# --- leg (a): boot -> Home (counters are since-boot; HOME-STABLE = totals)
su = rows['SESSION-UP'][0]; hs = rows['HOME-STABLE'][0]
print("== leg (a) boot -> Home (new boot 29975893, kernel-side wall %.2f s) ==" % hs['uptime_s'])
ZERO = dict(reads=0, rsectors=0, rms=0, writes=0, wsectors=0, wms=0,
            cpu={k: 0 for k in ['user','sys','idle','iowait','irq','sirq','steal']})
leg("  boot->SESSION-UP(35.29s)", ZERO, su, 35.29)
leg("  boot->HOME-STABLE(77.85s)", ZERO, hs, hs['uptime_s'])
tot_cpu = sum(hs['cpu'][k] for k in ['user','sys','idle','iowait','irq','sirq','steal'])
print(f"  HOME-STABLE cpu jiffies: total={tot_cpu} user={hs['cpu']['user']} sys={hs['cpu']['sys']} "
      f"idle={hs['cpu']['idle']} iowait={hs['cpu']['iowait']} ({hs['cpu']['iowait']/tot_cpu*100:.1f}%)")

# --- legs (b)/(c)/(d): use LAST occurrence of each tag (2nd Calc pair = the real run)
def last(tag): return rows[tag][-1]
print("== leg (b) Calculate WARM (attempt 2 of harness; attempt-1 rows were the permission-dead run) ==")
leg("  PRE->WIN (wall 14.71s harness / 14.81s uptime)", last('PRE-Calculate-1'), last('WIN-Calculate-1'), 14.81)
leg("  WIN->POST (kill+settle 5s)", last('WIN-Calculate-1'), last('POST-Calculate-1'), 6.22)
leg("  PRE->POST full", last('PRE-Calculate-1'), last('POST-Calculate-1'), 21.03)
print("== leg (c) Paint ==")
leg("  PRE->WIN (wall 14.97s harness / 15.08s uptime)", last('PRE-Paint-1'), last('WIN-Paint-1'), 15.08)
leg("  PRE->POST full", last('PRE-Paint-1'), last('POST-Paint-1'), 21.32)
print("== supplement: Calculate COLD (drop_caches 3 before PRE) ==")
leg("  PRE->WIN (wall 15.26s harness / 15.36s uptime)", last('PRE-Calculate-2'), last('WIN-Calculate-2'), 15.36)
leg("  PRE->POST full", last('PRE-Calculate-2'), last('POST-Calculate-2'), 21.59)

# failed-attempt window (context only)
fa = rows['PRE-Calculate-1'][0]; fw = rows['WIN-Calculate-1'][0]
print("== failed-attempt window (harness bug 1, no launch; context) ==")
leg("  PRE->WIN 142.8s", fa, fw, 142.91)