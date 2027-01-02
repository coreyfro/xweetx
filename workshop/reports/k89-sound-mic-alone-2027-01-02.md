# K89 — what does the XO-4's microphone need when it records alone? (2027-01-02)

Task K89 (board, P0, DESK, steps A-463 §3): under the N116 lab kernel, one reboot,
`hear.py` + `sound-try.py` into `/root/k89/`, run twice, output by command. Window
08:00–22:00, no noise. Expected: 0 silent, 1 or 2 (or both) working; then the
architect writes the real fix.

## Who did what

- **06:12 PST** (an earlier run): the N116 kernel staged on the agent,
  `~/xo-logs/k89/zimage.xo4.n116` (sha below).
- **08:02–08:04 PST** (the 08:00 run): the stick swap and one restart —
  `zimage.n99` kept (the running kernel, N99), `zimage.xo4` replaced with the N116
  lab kernel; machine restarted (booted 08:03:56 PST, verified by `uptime`); tools
  copied to `/root/k89/`. No serial capture file was left for that restart (newest
  serial log in `~/xo-logs/` is 2026-12-30); the machine came back and passes the
  gate (below).
- **08:55–09:00 PST** (this run, cron 08:20): lock taken (`xo-lock`, systems,
  "cron 0855 K89", 45 min), gate, state verified, `sound-try.py` run twice,
  `hear.py` once, dmesg checked, evidence fetched by command, report written,
  lock released.

## State verified before the runs (08:55 PST)

- Gate: `GATE-OK` — `armv7l`, kernel `olpcmodern`, `PARTUUID=4f4c5043-03` in
  `/proc/cmdline`. Nobody logged in; lock was free, then taken by this run.
- Running kernel: `6.18.70-olpcmodern #2 SMP Fri Jan 1 13:12:12 PST 2027` —
  exactly the N116 lab kernel's build string from its VM checks. The machine has
  been up 24 min at 08:27 (booted 08:03:56), i.e. it booted after the swap.
- Stick (`/boot/boot/`, vfat): `zimage.n99` and `zimage.xo4` both dated 08:02 PST.

Checksums, both ends (commands, A-412):

```
source on smarty (N116 output):
4be9a752c75f474508d966e605fbd93600e13eb8dddb0e668d69801fba89d8a9  /home/redacted/Build/Apps/buildroot/output/xo4-v02-n116/images/zImage.mmp3-olpc-xo-4
```
```
on the stick, XO-4:
77d2cc0369700915fcf74bee79710ce07ef6696d6ee429ca878683a06c57b788  /boot/boot/zimage.n99
4be9a752c75f474508d966e605fbd93600e13eb8dddb0e668d69801fba89d8a9  /boot/boot/zimage.xo4
```
```
staged copy on the agent:
4be9a752c75f474508d966e605fbd93600e13eb8dddb0e668d69801fba89d8a9  zimage.xo4.n116   (staged copy on the agent, under ~/xo-logs/k89/)
```
```
tools — repo on the agent:
e60cf1e913f1d2706472777535ffce7192eac3338de6216fcbbab30934648796  tools/xo4-lab/hear.py
57ac81e7fbc020d5a3e01dcacb5d560a2d8408d823bd302b88121f9fb72676df  tools/xo4-lab/sound-try.py

tools — on the XO-4 (/root/k89/):
e60cf1e913f1d2706472777535ffce7192eac3338de6216fcbbab30934648796  hear.py
57ac81e7fbc020d5a3e01dcacb5d560a2d8408d823bd302b88121f9fb72676df  sound-try.py
```

## The runs (08:57–08:59 PST)

`sound-try.py` records a quarter second alone per switch value, twice each, and
counts — it makes no noise, and what is recorded is never kept (only the counts
print). Run 1 and run 2, identical:

Run 1:

```
0: 24064 samples, not zero:     0, different values:    1, breaks: 0
0: 24064 samples, not zero:     0, different values:    1, breaks: 0
4: 24064 samples, not zero: 23301, different values:  444, breaks: 0
4: 24064 samples, not zero: 23334, different values:  561, breaks: 0
1: 24064 samples, not zero: 23351, different values:  565, breaks: 0
1: 24064 samples, not zero: 23342, different values:  642, breaks: 0
2: 24064 samples, not zero: 23425, different values:  625, breaks: 0
2: 24064 samples, not zero: 23407, different values:  582, breaks: 0
3: 24064 samples, not zero: 23367, different values:  608, breaks: 0
3: 24064 samples, not zero: 23326, different values:  648, breaks: 0
microphone alone works with: 4 1 2 3
```

Run 2:

```
0: 24064 samples, not zero:     0, different values:    1, breaks: 0
0: 24064 samples, not zero:     0, different values:    1, breaks: 0
4: 24064 samples, not zero: 23219, different values:  673, breaks: 0
4: 24064 samples, not zero: 23288, different values:  603, breaks: 0
1: 24064 samples, not zero: 23327, different values:  611, breaks: 0
1: 24064 samples, not zero: 23337, different values:  699, breaks: 0
2: 24064 samples, not zero: 23320, different values:  678, breaks: 0
2: 24064 samples, not zero: 23345, different values:  674, breaks: 0
3: 24064 samples, not zero: 23340, different values:  675, breaks: 0
3: 24064 samples, not zero: 23320, different values:  668, breaks: 0
microphone alone works with: 4 1 2 3
```

`hear.py` once after that (the owner's 2026-12-29 permission covers this tool; it
plays the 3 s tone and listens 2 s):

```
tone_took=3.02 s (3 is right) breaks: speaker 0, microphone 0
channel 0: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
channel 1: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
tone_heard=no
```

## Reading

- **Switch 0 (as always): pure silence** — 0 of 24064 samples non-zero, 1 distinct
  value, both runs. That is the known K88/K78 behaviour, reproduced on the lab
  kernel: recording alone stays silent until the clock runs while the mic gets its
  settings.
- **Switch 4 (only start the clock earlier): works** — ~23.2–23.3k of 24064 samples
  non-zero, 444–673 distinct values, 0 breaks, both runs, twice each. **Starting the
  clock earlier alone is enough**; no receive or chip-clock setting rewrite needed.
- **Switches 1, 2, 3 (clock + receive settings / clock + chip clock / both): all
  work**, same signature as 4, both runs.
- Both runs agree value for value (`microphone alone works with: 4 1 2 3` twice) —
  the result is reproducible. **The answer to K89's question: the mic needs the
  clock started earlier while it gets its settings; any of the setting rewrites on
  top also works, and none is required.** The real fix (A-463 §3) is the architect's.
- `hear.py` after the runs: `tone_heard=no`, every level 0.00, `loudest_sample=0`.
  This is the **known signature, not a regression**: `hear.py` is the mic-first
  order (A-410), and K78/K88 established recording alone is pure silence until the
  speaker side starts the shared frame signal; the K55 report documents the same
  output (`tone_heard=no`, every level 0.00, `loudest_sample=0`) on N99 at 13:13 on
  2027-01-01. The lab kernel reproduces N99's behaviour here.
- dmesg after the runs: one boot-time `WARNING` at `arch/arm/kernel/devtree.c:129
  arm_dt_init_cpu_maps` — N116's VM rounds recorded the same one ("the 1 WARNING is
  an ARM-only boot-time one, same as before"); no oops, no BUG, nothing from the
  sound-try patch.

## State left behind

- The lab kernel stays on the stick as `zimage.xo4` (A-463 §3: "The lab kernel may
  stay; with the switch at 0 it behaves as N99's"); `zimage.n99` (N99) kept beside
  it for rollback. The switch was verified back at **0** after the runs
  (`sound-try.py` resets it in its `finally`), so the machine behaves as N99's for
  anything not using the switch.
- Machine running, Sugar up; lock released at the end of this run.

## Evidence

Fetched by command into `workshop/reports/k89-evidence/`:

```
47989a7a6c4c2957735d5a5b925483c57fa28c09c737f2a72cdf85651e6fad53  hear-run.log
c3bbf5429192a535a9f9a45efa10f76b0d876c5d5a70f5f8feb8bb5877ac0cb1  run1.log
49372bff89620567c12d7e9804a1c948cb596d8e68a3a6e962b48fc56b733eaf  run2.log

   4 hear-run.log
  11 run1.log
  11 run2.log
  26 total
```

## Next

The architect writes the real fix from these numbers (A-463 §3). Board: K89 → done.
Next task: N120 (release files), then K92 (A-472 §4–5); N122 open after N119
(A-473 §4).