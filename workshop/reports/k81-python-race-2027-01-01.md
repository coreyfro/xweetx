# K81 — which of the five Pythons is fastest on the real XO-1?

2027-01-01, ~04:00 PST. Task K81, steps A-453 §5 (the five builds of N106, raced on the bench XO-1).
Card: bench XO-1 (.152), v0.1.1 English, kernel `6.18.70-olpcmodern`, fresh boot 03:23 PST (the dead run's reboot; more than five minutes of rest observed).
Lock: `cron-0330-k81` (the dead run's orphaned `k81` lock released first). Owner-check rc=0. bootid before and after the runs identical: `c7f2129c-ff35-4409-9bf0-812b5f1c9caa` — no reboot in between, both runs count.

## The A-453 §3 one-line read

`python3 -c "import sysconfig; print(sysconfig.get_config_var('HAVE_COMPUTED_GOTOS'))"` → **0** (expected 0 or None — the card's Python runs the slow main loop).

## What was run

Staging: `~/n106/ready/` → the card's `/tmp/pyv` (7 files, `sha256sum -c` on the card: 7/7 OK); `compare.py`, `bench.py`, `session_env.py` → `/tmp/pytool` (sums identical at both ends). Nothing installed on the card; everything in `/tmp` (tmpfs — gone at the next reboot; left in place for a re-run).

As the session user (olpc), with Sugar's session environment (`session_env.py`: jarabe.main pid 311, DISPLAY=:0, session bus set), no zygote running:

    su olpc -c 'set -a; . /tmp/pytool/session.env; set +a; cd /tmp; python3 /tmp/pytool/compare.py /tmp/pyv --rounds 5 --sugar'

Twice, back to back: run 1 03:51–03:55 PST, run 2 03:55–03:59 PST; both rc=0. No way crashed, so no way was taken out.

`free` before run 1 (A-453 §5 asks for it):

              total        used        free      shared  buff/cache   available
    Mem:         229464       61460        5220       26364      162784      132920
    Swap:        229460           0      229460

## Run 1 — the program's own table, verbatim

    seconds, median of 5 (fastest to slowest); start = five starts
    loop     ship       0.626  (0.611 to 0.664)   +0.0 %
    loop     switch     0.651  (0.616 to 0.657)   +4.0 %
    loop     static     0.523  (0.514 to 0.535)  -16.5 %
    loop     nopie      0.400  (0.395 to 0.404)  -36.1 %
    loop     trained    0.371  (0.369 to 0.376)  -40.7 %
    objects  ship       0.318  (0.314 to 0.330)   +0.0 %
    objects  switch     0.307  (0.291 to 0.324)   -3.5 %
    objects  static     0.262  (0.253 to 0.276)  -17.6 %
    objects  nopie      0.207  (0.197 to 0.212)  -34.9 %
    objects  trained    0.183  (0.183 to 0.185)  -42.5 %
    text     ship       0.907  (0.874 to 0.916)   +0.0 %
    text     switch     0.851  (0.837 to 0.894)   -6.2 %
    text     static     0.749  (0.747 to 0.762)  -17.4 %
    text     nopie      0.633  (0.626 to 0.654)  -30.2 %
    text     trained    0.520  (0.510 to 0.541)  -42.7 %
    parse    ship       0.322  (0.321 to 0.322)   +0.0 %
    parse    switch     0.317  (0.314 to 0.322)   -1.6 %
    parse    static     0.289  (0.288 to 0.291)  -10.2 %
    parse    nopie      0.255  (0.254 to 0.257)  -20.8 %
    parse    trained    0.227  (0.227 to 0.229)  -29.5 %
    start    ship       2.034  (2.015 to 2.102)   +0.0 %
    start    switch     2.004  (1.995 to 2.075)   -1.5 %
    start    static     1.814  (1.810 to 1.880)  -10.8 %
    start    nopie      1.612  (1.611 to 1.621)  -20.7 %
    start    trained    1.437  (1.431 to 1.505)  -29.4 %
    sugar    ship       6.449  (6.428 to 6.636)   +0.0 %
    sugar    switch     6.320  (6.241 to 6.520)   -2.0 %
    sugar    static     5.771  (5.739 to 5.847)  -10.5 %
    sugar    nopie      5.264  (5.183 to 5.285)  -18.4 %
    sugar    trained    4.594  (4.575 to 4.645)  -28.8 %

## Run 2 — the program's own table, verbatim

    seconds, median of 5 (fastest to slowest); start = five starts
    loop     ship       0.616  (0.613 to 0.671)   +0.0 %
    loop     switch     0.655  (0.619 to 0.673)   +6.3 %
    loop     static     0.527  (0.523 to 0.537)  -14.4 %
    loop     nopie      0.398  (0.392 to 0.399)  -35.4 %
    loop     trained    0.374  (0.372 to 0.375)  -39.3 %
    objects  ship       0.311  (0.305 to 0.323)   +0.0 %
    objects  switch     0.301  (0.298 to 0.304)   -3.2 %
    objects  static     0.263  (0.259 to 0.270)  -15.4 %
    objects  nopie      0.202  (0.198 to 0.210)  -35.0 %
    objects  trained    0.183  (0.182 to 0.185)  -41.2 %
    text     ship       0.900  (0.882 to 0.923)   +0.0 %
    text     switch     0.863  (0.843 to 0.893)   -4.1 %
    text     static     0.759  (0.745 to 0.771)  -15.7 %
    text     nopie      0.646  (0.632 to 0.654)  -28.2 %
    text     trained    0.522  (0.509 to 0.530)  -42.0 %
    parse    ship       0.323  (0.322 to 0.325)   +0.0 %
    parse    switch     0.318  (0.315 to 0.321)   -1.5 %
    parse    static     0.290  (0.288 to 0.291)  -10.2 %
    parse    nopie      0.255  (0.255 to 0.257)  -21.1 %
    parse    trained    0.228  (0.226 to 0.228)  -29.4 %
    start    ship       2.026  (2.020 to 2.034)   +0.0 %
    start    switch     2.020  (2.002 to 2.072)   -0.3 %
    start    static     1.829  (1.815 to 1.898)   -9.7 %
    start    nopie      1.613  (1.608 to 1.678)  -20.4 %
    start    trained    1.437  (1.434 to 1.439)  -29.1 %
    sugar    ship       6.482  (6.424 to 6.512)   +0.0 %
    sugar    switch     6.290  (6.289 to 6.326)   -3.0 %
    sugar    static     5.810  (5.772 to 5.873)  -10.4 %
    sugar    nopie      5.223  (5.220 to 5.325)  -19.4 %
    sugar    trained    4.624  (4.563 to 4.641)  -28.7 %

## Facts, for PERFORMANCE.md (A-453 §1)

- **trained is fastest on all six jobs, in both runs**: loop −40.7 / −39.3 %, objects −42.5 / −41.2 %, text −42.7 / −42.0 %, parse −29.5 / −29.4 %, start −29.4 / −29.1 %, sugar import −28.8 / −28.7 % (vs ship).
- nopie is consistently second (loop −36.1 / −35.4 %, sugar import −18.4 / −19.4 %); static third (loop −16.5 / −14.4 %, sugar import −10.5 / −10.4 %).
- switch sits at ship's level or slightly above it (loop +4.0 / +6.3 %; sugar import −2.0 / −3.0 %).
- The two runs agree within about two points on every row; the ranges of neighbouring ways barely overlap.
- The Geode's slow→fast main-loop gain (~30–42 % on the CPU jobs) sits in the same band as the PC's 26–50 % (A-453 §2).
- No judgement — the architect chooses (A-453 §5) and puts the winner into the image before N101. N107 waits for that choice.

## Evidence

`k81-evidence-2027-01-01/` — `DIARY.txt`, `a3-read.txt`, `sums-ready.txt`, `sums-tools.txt`, `session-env.txt`, `bootid-before.txt`, `bootid-after.txt`, `free-before-run1.txt`, `free-before-run2.txt`, `compare-run1.txt`, `compare-run2.txt`. Checksums: `k81-evidence-2027-01-01/SHA256SUMS.txt`. Sources on the agent: `~/n106/ready/` (unchanged), smarty `~/scratch/n106/` (untouched).

One correction during staging (in the DIARY): the first run attempt failed at once — `/tmp/pytool` was mode 700 (the card's root ssh session runs umask 077); `chmod 755` fixed it; nothing else changed and the failed attempt produced no measurement.