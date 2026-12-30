# N93 — the pretend finger on the virtual XO-4 (A-399, feeds D125)

**Date:** 2026-12-30, ~01:31–02:07 PST · **Status: CORE PROVEN** (finger works for
every tap type); one detail open (see "Open").

The question D125 asks: can `tools/xo4-lab/finger` — a uinput device that looks to X
and Sugar like the XO-4's own zForce touchscreen — stand in for the real touchscreen
on the bench machine? Answer from this run: **yes.** Every tap produced the expected
Sugar response, vision-confirmed from the host's screenshots.

## The 2026-12-29/30 runs were hollow — three causes, all fixed

1. **Journal rollback.** Raw `debugfs` injection into a *dirty-journal* ext4 is rolled
   back by journal replay on boot, so the `inittab` hook never ran. → Fix: each session
   now gets a **fresh reflink clone** of the cleanly-shut-down `n90-two.img` (clean
   journal, wizard done, no N93 residue) as its base, so the injection survives.
2. **`/usr/bin/finger` was never in the image.** The session scripts call it; it was
   absent (`debugfs: File not found by ext2_lookup`), so the taps could not run. →
   Fix: the harness injects `finger` to `/usr/bin/finger` and **verifies all three**
   (finger, `/root/n93-run.sh`, the inittab hook) are in the image *before* booting —
   it fails loudly rather than produce another hollow session.
3. **No DISPLAY for the guest instrumentation.** The `inittab` script runs as root with
   a bare environment, so `xinput` reported "Unable to connect to X server" and the Xorg
   log path was wrong. → Partially fixed (`xinput -display :0`, multi-path Xorg search,
   an X-independent `/proc/bus/input/devices` dump); see "Open".

The harness is `~/n90-vm-test/n93-fix.sh` on smarty (backups `n93-fix.sh.bak`,
`n93-fix.sh.orig`): per-session clean clone → inject + verify → brightness-aware v3
Home gate (from `n90round.sh`) → host screenshots → guest `sync; sleep 5` before the
hard quit → artifact dump. Guest scripts end with `sync` so journaled artifacts are
durable; a hard quit afterwards is safe (recovery restores them).

## Results — four sessions, all taps ran, all vision-confirmed

| Sess | Tap | Screen reached | Size / mean | Verdict |
|------|-----|----------------|-------------|---------|
| A | Calculate icon (600,265), **100 ms** | **Calculate** activity | 45395 B / 146.6 | opened ✓ |
| B | Calculate icon, **400 ms** | **Calculate** activity | 45395 B / 146.6 | opened ✓ |
| C | Calculate icon, **1000 ms** | **Frame view + Calculate context menu** ("Calculate / Calculate Activity / Start new") | 30146 B / 234.6 | menu ✓ (task expected "its menu") |
| D | 20 s hold → device recognized (`finger device id=` in log); Frame top-row (600,35); calc **no-lift** (600,265); Write (445,340) | hold: device seen; frame tap: **Frame view + Calculate menu** (30146 B, sha `392f51af…` — identical to C's, same static screen); Write tap: **Write** activity (blank page + caret + formatting toolbar) | 12170 B / 233.9 | all responded ✓ |

Every guest script logged `DONE` + `artifacts synced` (harness fix confirmed: the hook
ran to completion in all four sessions). Tap duration changes the outcome exactly as
Sugar intends: **short taps (100/400 ms) open the activity; a long tap (1000 ms) opens
its context menu.** The `--no-lift` tap (the suspected real-device failure mode) did
not break the sequence — Sugar kept working and the next tap opened Write.

Key frames (sha256, first 16): A-s35 (Calculate) `95b6fde85b402cf8`,
C-s35 = D-s39 (Frame+menu) `392f51af814715b6`, D-s48 (Write) `9ce4578eb9a0901f`.
Full frame sets: `smarty:~/xo4vm/run/n93{A,B,C,D}-s*.png`; artifacts:
`smarty:~/n90-vm-test/n93-out-{A,B,C,D}/`.

## D125 context from the serial log

`~/xo4vm/run/n90.ser` shows **"could not open touchscreen" ×20** — the virtual XO-4
has no real zForce touchscreen for the input stack to open, which is precisely why the
pretend finger is needed. The finger's uinput device ("pretend zForce touchscreen")
fills that gap and Sugar drives it.

## Open (one detail, not the core)

**"libinput or evdev?"** — which X input driver handles the device — is not yet
answered: `xinput -display :0` still cannot connect (X auth/display unknown to the root
inittab script), Xorg logs to the console rather than a file in this image, and the
`/proc/bus/input/devices` dump ran but was not in the harness's extraction list (now
fixed: `n93-input-devices.txt` added to the pull list). The kernel-level handler is
evdev by construction (uinput → evdev); X almost certainly uses libinput (the modern
default), and the device functionally works — but the confirming Xorg/xinput line was
not captured this run. Next pass: run the device dump *during* the finger's 3 s
discovery window (or session D's 20 s hold), and resolve X's DISPLAY/XAUTHORITY (or run
`xinput` as Sugar's user) to capture the driver line.

## What this unlocks

D125 has a working test instrument: the pretend finger reproduces the touchscreen on
the virtual XO-4 and (per the 12-29 bench note) the real-device failure mode
(`--no-lift`). The bench XO-4 (K57 owns it until 07:00) can be tested with it once the
owner's hands are done. N91 (crash-dump kernel) is unaffected and remains next per
A-403 §3.
