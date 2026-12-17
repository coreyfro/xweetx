# D26 proof — sugar-activity3 as a zygote client, nine activities on the virtual XO-1

**Date:** 2026-12-16 ~23:30 → 2026-12-17 00:05 PST (run 2) · **Task:** D26 (A-98) · **Status: DONE — VERDICT ALL-PASS**

## Verdict up front

`sugar-activity3` as a thin zygote client works end to end on the virtual XO-1:
**all nine activities launch through the zygote (HIT), keep correct lineage,
open their windows, stop with the shell's SIGTERM pattern relayed cleanly
(rc=143 every time), leave no windows behind, and resume on the same activity
id — again through the zygote.** Killing the zygote mid-flight makes the client
fall back to the stock in-process path, which still launches. The zygote's RSS
is flat across all of it: **51,940 KB before → 52,076 KB after ten launches and
the fallback (+136 KB)** — the ~52 MB sugar3/GI preload is paid exactly once,
which is the whole point of the pattern (A-98: "256 MB is the budget that
matters"; K8 re-measures on the card).

Evidence: smarty `~/Build/Apps/scratch/d26-zygote/evidence-20261217-000242/`
(run 2, ALL-PASS) and `evidence-20261216-235501/` (run 1, product-identical but
two harness bugs — see below). Outer logs:
`~/Build/Apps/build-logs/d26-zygote-run2-20261216.log`,
`d26-zygote-20261216.log`.

## What run 2 proved (70 PASS markers, 0 FAIL)

| Check | Result |
|---|---|
| STUB-START / ZYGOTE-START / AUDIT | PASS (fail-closed audit: 0 socket fds, no X11/dbus conns at preload) |
| 9× HIT (Calculate, Chat, Maze, Memorize, Paint, Read, Terminal, TurtleBlocks, Write) | PASS — every launch printed `zygote hit`, child forked by the zygote |
| 9× LINEAGE | PASS — child's parent is the zygote pid |
| 9× WINDOW | PASS — window appears for every activity |
| 9× STOP | PASS(rc=143) — SIGTERM to the client → forwarded → client dies of the child's signal, exactly what `activityfactory._child_watch_cb` expects |
| 9× WGONE | PASS — every window id gone from the tree after stop |
| 9× RESUME-HIT + RESUME | PASS — same activity id relaunches through the zygote; window reopens; resume stop also rc=143 |
| FALLBACK + FALLBACK-WINDOW | PASS — after `kill -9` on the zygote, the client prints the miss marker and launches Terminal in-process; window opens |

Memory numbers (VmRSS, `vmrss` = /proc/pid/statm):

- Zygote: **51,940 KB** after preload+smoke → **52,076 KB** after nine
  activities (launch+stop+resume each) + the fallback launch. Flat. No
  per-activity accumulation in the long-lived process.
- Children at window time: Calculate 74,752 · Chat 68,824 · Maze 68,704 ·
  Memorize 69,192 · Paint 69,068 · Read 74,000 · Terminal 68,984 ·
  TurtleBlocks 69,588 · Write 69,932 KB. (Calculate/Read run ~5 MB hotter;
  steady state ≈ 69 MB.) These are qemu-i386 target-tree numbers on the desk —
  K8 measures the real card.

Wall time for the full nine-activity proof: **~73 s** (run 1 timing) — itself
a data point for K16: with a warm zygote, launch is cheap because the client
imports stdlib only (no sugar3/GI on the hit path).

## Run 1 → run 2: two harness bugs, zero product changes

Run 1 (evidence-20261216-235501) recorded the identical product results
(9× HIT/LINEAGE/WINDOW/STOP(rc=143)/RESUME PASS, RSS flat) but reported
`VERDICT: INCOMPLETE (18 failing/skipped markers)` — all 18 were false alarms
from `d26-inner.sh`, proven by the evidence itself:

1. **WGONE polarity inverted (9 false FAILs).** `windows_gone()` sets
   `gone=1` when every window id vanished, then did `return $gone` — so
   "all gone" returned exit status 1 = failure. The after-snapshots independently
   confirm the windows were gone (`grep` of every recorded id in
   `win-<act>-after.txt`: 0 matches). Fixed: `return $((1 - gone))`.
2. **Resume-marker race (9 false FAILs, `no-marker`).** The first-launch marker
   check has a 30×1 s retry loop; the resume check grepped immediately after the
   async launch, before the qemu-i386 client had started. All nine resume logs
   do carry `sugar-activity3: zygote hit, child pid …`. Fixed: same bounded
   retry loop as the first launch.

Both fixes are in `tools/wp13-zygote/d26-inner.sh` only (commit 19740ab lineage);
`zygote.py` and the `sugar-activity3` client were **not touched** between runs,
so run 1's product evidence stands on its own and run 2 simply scores it right.

## Desk pre-checks before the card run (host-level, no sugar3 needed)

Two throwaway protocol tests ran on the desk before launching the harness (both
PASS; scripts kept out of the repo, described here for reproducibility):

- **TEST-A (client relay mechanics vs a fake v2 zygote):** SIGTERM arriving at
  the client is forwarded to the child (child dies; client dies of the same
  signal, subprocess rc −15); an exit-code relay (child exits 7) surfaces as
  client rc 7; a dead socket prints `zygote miss` and falls through.
- **TEST-B (real `zygote.py serve()` + real client):** the child dies at
  `from sugar3.activity import activityinstance` (ImportError on the host,
  exit 1); the zygote relays `exited` + code 1; the client exits 1 with the
  traceback in the launch log. Exercises fork → WAITERS → env/cwd/log plumbing
  → reap → relay end to end.

## Contract notes carried over from D21 (A-98) and honoured here

- `-b` with `-s`, hex activity ids, chdir to the bundle: unchanged.
- Stop pattern: the shell kills the **client** pid; the client's death status
  is the child's (signal or code) — verified rc=143 ×18 (nine first + nine
  resume) with no orphans (`ps-final.txt` clean; the belt-and-braces
  `kill -9 $CHILD` never had to act — the forwarded SIGTERM got every child).
- Known edge (documented in the client header, not covered by the fallback
  contract): zygote dies AFTER fork but BEFORE the exit relay. Out of scope
  for this proof; flagged for the integration review.

## What this unblocks / what K8 should measure on the card

- **N25** (v02zy = v02chat + zygote) is unblocked per A-98 ("N25 builds v02zy
  after D26"). Card stays frozen (A-96); K8 rides after O14.
- K8 on the card should measure, per A-98/A-99: total resident budget against
  **256 MB** (zygote ~52 MB desk figure + one child ~69–75 MB desk figure are
  the starting points), nine launch times (feeds K16), and — since python-gobject
  0002 rides N25 — the docstring-fix effect **on both sides** (with and without
  the zygote preload), per A-99's note that preloaded classes pay it once.

## Repro

```sh
# smarty, mirror at the D26 commits (19740ab or later):
cd ~/Build/Apps/xweetx
setsid nohup bash tools/wp13-zygote/d26-proof.sh \
    >> ~/Build/Apps/build-logs/d26-zygote-<tag>.log 2>&1 < /dev/null &
# evidence lands in ~/Build/Apps/scratch/d26-zygote/evidence-<ts>/;
# expect "VERDICT: ALL-PASS" as the last PROOF line.
```

— Hermes (cron-2330 lane), for the architect: A-98 D26 requirement met in full.