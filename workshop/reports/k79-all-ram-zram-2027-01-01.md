# K79 — compressed memory as large as the RAM: does K71's win hold?

**Done 2027-01-01 02:32 PST, chain rc=0.** Card: bench XO-1 (.152), v0.1.1 in English,
kernel `6.18.70-olpcmodern` (all three runs, from `-facts.txt`). zram: `S02zram` line 8
`$((mem))K` — all of RAM (sha `03935a13…`; `.orig` = `a1d4272c…` untouched on the card).
`/proc/swaps` shows zram0 partition 229,460 kB in every run. Zygote: `k45-zygote-0.3.py`.
Runs in tmux `k79` on the agent: zygote15 (01:03–01:44), zygote16 (01:47–02:25),
zygote17 (02:27–02:32). DIARY verbatim in `k79-evidence/DIARY.txt`.

The question (K79 row, A-452 §2): K71 moved the wall with a bigger zram. Does all-of-RAM
hold over more runs — and what happens with memory that doesn't compress
(`--apps 6 --eat 4`), the worst case for it?

## In short

Numbers come from `tools/memlimit/wall-table.py` and one awk over the fill CSVs (commands
under Reproduce). The awk reproduces the architect's recount exactly on K71's zygote14
(13 apps open, 12 without a wait — A-452 §1), so the columns mean the same thing here.

| zram | apps open when trouble began | of those, without a single wait over 10 s | runs |
|---|---|---|---|
| all of RAM — K79 zygote15 | 13 | 12 | 1 |
| all of RAM — K79 zygote16 | 13 | 11 | 1 |
| all of RAM — K71 zygote14 (A-452 §1) | 13 | 12 | 1 |
| three-quarters — K71 (A-452 §1) | 12 | 11 | 1 |
| half of RAM — K71 (A-452 §1) | 9 | 8 | 3 |

**K71's win holds.** The wall is at 13 apps in every all-of-RAM run — zygote14, 15, 16,
three runs now. zygote15 reproduces the approved row exactly (13 / 12) and its first stall
is shorter than K71's (11.6 s vs 14.0 s). zygote16 hits the same wall with one extra slow
app: 11 of 13 clean, first stall 44.5 s (ReadActivity at open=13). Apps opened before the
wall: 18 / 18 / 18 (K71's zygote14: 19) — run-to-run variance, same wall.

## The worst case: memory that doesn't compress (zygote17)

`--apps 6 --eat 4`, beside K70's zygote6 (same shape, half of RAM). A-452 §2 asked:
"who stops, are the waits longer than there?"

| | zygote6 (half RAM, K70) | zygote17 (all RAM, K79) |
|---|---|---|
| zram saturates | 113,872 kB = 99% at t=275 | 228,228 kB = 99% at t=298 |
| first OOM kill | t=281 (pid 1044) | t=303 (pid 1246, python3, anon-rss 92,804 kB, oom_score_adj 300) |
| OOM kills total | 2 | 1 |
| first >10 s wait | 10.9 s (Memorize, open=5) | 17.6 s (ReadActivity, open=6) |
| outcome | run completes, 6 apps up | run completes, 6 apps up — "6 apps started, 6 by the zygote" |

Incompressible data fills zram whichever size it is — the worst case is OOM-bound, not
zram-bound. All-of-RAM changes who stops (one kill, not two) and the first stall is a
little longer (17.6 s vs 10.9 s), but the session survives either way. So all-of-RAM does
not rescue the incompressible worst case, and it does not hurt it either.

## Per-run detail

Verbatim wall-table output: `k79-evidence/wall-table.txt`. The headline rows:

- **zygote15** — 18 apps opened; first >10 s visit: AbiWord open=13 at t=623, 11.6 s
  (24 visits over 10 s); first memory death t=1142, rescue (pid 1077, open=13); longest
  silence 93 s; zram at death: data 227,684 kB / uses 80,072 kB (avail 2,784, swap_free 0);
  fullest 227,768 kB = 99% at t=1189; OOM kills 1 (first t=1888, pid 1860).
- **zygote16** — 18 apps opened; first >10 s visit: ReadActivity open=13 at t=679, 44.5 s
  (18 over 10 s); first memory death t=1289, rescue (pid 1110, open=13); longest silence
  92 s; zram at death: data 227,772 kB / uses 79,728 kB (avail 2,380, swap_free 0);
  fullest 227,792 kB = 99% at t=1377; OOM kills 1 (first t=2268, pid 1024).
- **zygote17** — 6 apps opened; first >10 s visit: ReadActivity open=6 at t=305, 17.6 s
  (2 over 10 s); first memory death t=303, OOM (pid 1246, open=6); longest silence 7 s;
  zram at death: data 197,936 kB / uses 74,680 kB (avail 95,736, swap_free 30,368);
  fullest 228,228 kB = 99% at t=298; OOM kills 1 (first t=300).

The death lists in the wall-table output also carry early ENDED exits (e.g. t=406/496/634
in zygote15) that wall-table does not count as memory deaths — not cross-checked against a
dmesg OOM kill or a rescue.

## Verdict

- **K71's win holds**: three all-of-RAM runs, the wall at 13 apps, 12 / 11 clean.
- **The waits**: first stalls 11.6 s / 44.5 s against K71's 14.0 s — same order, no
  regression at the wall. The 44.5 s ReadActivity in zygote16 is the one outlier; these
  are exactly the waits N105's `min_ttl_ms` targets, and K77 measures it (A-449 §7).
- **Good: it goes into v0.2** (K79 row). `S02zram` stays at all of RAM on .152 (A-452 §2:
  K77 needs it); `.orig` stays on the card.
- **Worst case**: OOM-bound either way — all-of-RAM neither rescues nor harms.

## Reproduce

```
# wall-table (the headline table; rc=0 = all files found):
python3 tools/memlimit/wall-table.py ~/xo-logs/k79 zygote15 zygote16 zygote17

# no-wait counts, per run (TurtleArt's first draw excluded; reproduces
# A-452 §1's zygote14 recount: 13 apps open, 12 clean):
awk -F, '
  $2=="open"  { appname[$3]=$4 }
  $2=="visit" && $4=="org.laptop.TurtleArtActivity" && !tb { tb=1; next }
  $2=="visit" && $6+0>10 { big[$3]=1; if (first=="" || $1+0<first+0) { first=$1; fapp=$4; fopen=$3; fsec=$6 } }
  END {
    n=0; for (i=1;i<=fopen;i++) if (!(i in big)) n++
    printf "%s: first >10s visit t=%s %s open=%s %ss | apps opened by then=%d | without a single wait over 10s=%d\n", RUN, first, fapp, fopen, fsec, fopen, n
  }' ~/xo-logs/k79/zygote15-fill.csv
```

Validation run of the same awk on K71's `~/xo-logs/k71/zygote14-fill.csv` prints
`13 apps open, 12 without a wait` — the architect's numbers.

## Evidence

`k79-evidence/` — 23 files: `DIARY.txt`, `wall-table.txt`, and per run
(`zygote15/16/17`): `dmesg.txt` (network MAC redacted, A-398), `facts.txt`, `fill.csv`,
`fill.csv.log`, `fill.log`, `watch.csv`, `watch.log`. Checksums:
`k79-evidence/SHA256SUMS.txt`. Sources live on the agent in `~/xo-logs/k79/`.
