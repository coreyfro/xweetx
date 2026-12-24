# D17 — O12 card-session runbook (execution-only per A-85)

Date: 2026-12-16 (cron-0930). Task: workshop/TASKS.md D17 / architect note A-85.
Deliverable: `tools/o12-session/` — one script per check, each printing
PASS/FAIL with its evidence path, run in A-85's priority order with the
identity check first, so the card session itself is execution only.

## Prerequisite (owner task, not ours)

**O12**: the owner writes the N17 card (`c1ddc867…`) from smarty
`output/sdimage-v02chat-c1ddc867/` **with `sshkeys.pub` copied onto its XOBOOT
partition** (agent key `SHA256:8eFlRAXFUkJXc8lbH38I4oqiGaQDJhAmRn4LLxqcJHo`).
Card probed 09:30 PST this run: still `Permission denied (publickey,password)`
→ O12 pending; nothing on the card lane can run until then (A-69/A-81/A-83).

## What was built

```
tools/o12-session/
  README.md                    runbook + pitfalls + mechanics
  run-session.sh               Pi-side orchestrator (lock, sync, steps, pull, decode)
  robot-ap-up.sh / robot-ap-down.sh   Pi-side throwaway AP (A-14 revert armed first)
  steps/00-identity.sh         Rule 8 + N17 markers (FAIL-CLOSED, A-81)
  steps/01-k14a-terminal.sh    K14(a): launch, command, close, Journal resume
  steps/02-k14b-keydialog.sh   K14(b) first half: self-close ~110 s + clean failure
  steps/02v-join-verify.sh     K14(b) second half: keyed join connects + hygiene
  steps/03-k14c-double-resume.sh  K14(c): double resume, no NoneType, one instance
  steps/04-k15-read-retest.sh  K15 re-test: real PDF, mime pre-check, render proof
  steps/05-k16-timed-launches.sh  K16: nine timed human-style launches -> CSV
  steps/06-d1-cprofile.sh      D1's pending cProfile confirm/refute half (A-49)
  py/                          session_env, find_node, click_xy, win_count,
                               journal_add, journal_confirm, make_pdf,
                               k16_launch_one, cprofile_import
```

Order enforced by `run-session.sh` (A-85): **identity first**, then K14 a/b/c,
K15 Read re-test, K16, D1 cProfile. Step 00 failing stops the session and the
card lane (one status line for the owner); other steps record honest FAILs and
continue — a FAIL is evidence, not an error to work around mid-session.

## Dry-run evidence (what A-85 asks to do "today", on the Pi)

1. **Syntax**: all 11 shell scripts pass `dash -n` (POSIX sh — the card has no
   bash); all 9 Python helpers pass `python3 -m py_compile`. The `gi`/`sugar3`
   imports inside the UI helpers are card-only by design, like every existing
   card tool (`xo-xtest.py` precedent).
2. **Marker strings verified against the build SOURCES** (the image is built
   from these): `SECRETS_TIMEOUT` ×4 in
   `patches/global/sugar3/0007-Close-the-key-dialog-when-nobody-answers-it-in-time.patch`;
   `is still starting` ×2 in `.../0008-Don-t-crash-resuming-an-activity-that-is-still-starting.patch`;
   `read_file` ×3 in `package/sugar-activity-terminal/0002-terminal-use-ConfigParser-read_file-instead-of-readfp.patch`
   (N14 build, re-verified in the N15/N17 postcheck sets per workshop/V01-NOTES.md);
   shared-mime-info at `board/common/sugar-v02chat.fragment` lines 206-207 (A-82).
   The card-side rootfs could NOT be inspected from smarty (no debugfs/7z/
   passwordless sudo on that host) — the runtime step 00 does that verification
   fail-closed on the booted card, which is where it belongs.
3. **Review bugs caught and fixed before commit** (recorded so the next reader
   knows they were seen): the Atspi `HIT` line is `HIT x y w h name`, so click
   centers are `$2+$4/2, $3+$5/2` — five call sites initially used the wrong
   fields; two bashisms in the runner (`${@:2}`, `PIPESTATUS` — dash has
   neither; the latter also masked step exit codes behind `tee`).
4. **NOT dry-runnable off-card, by nature**: X/Atspi UI geometry (view icon
   positions, dialog widget names), NM Key-Dialog timing, framebuffer content.
   Every script is written to fail LOUD with evidence on a wrong guess (Atspi
   census + fb captures at each stage) rather than silently pass. A first
   session may need one evidence-guided needle adjustment; that is recorded in
   the session report, not hidden.

## How the session runs (once O12 lands)

```sh
cd ~/Build/Personal/xweetx
tools/o12-session/run-session.sh          # all steps
tools/o12-session/run-session.sh 00 01    # or a subset
```

The runner: probes SSH → takes `xo-lock` as `cron-o12` (ttl 45) → syncs tools
to `/root/o12-tools/` over SSH pipes with sha256 both ends (dropbear has no
scp) → runs each step via `ssh root@192.168.3.152 'sh -s' < step` → tees every
output to `workshop/reports/o12-evidence-<stamp>/` → pulls `/root/o12-ev/` back as a
tar → decodes fb `.raw` captures (XRGB8888, stride 4800 — `tools/fb2png.py`,
never RGB565 per A-61) → releases the lock → prints the RESULT summary.

**K14(b) secret handling (A-26/A-19)**: `robot-ap-up.sh` arms the 15-minute
systemd revert FIRST, generates a throwaway psk into `/root/.o12-robotap-psk`
(Pi only, mode 600), brings up wlan0 `robot-ap` (autoconnect no, ipv4 shared
10.42.0.1/24), confirms the eth0 uplink, disarms the revert. The card-side
step captures NM's SecretAgent traffic to a 600-mode log — metadata-only
readout (counts/value-presence, never values), then overwrite+delete. The psk
reaches the open dialog through SSH **stdin** into `xo-xtest.py type -` —
never argv on the card, never echoed, never logged. `robot-ap-down.sh` deletes
the connection and shreds the psk whatever happens in between; robot-ap is
down between runs (A-14).

## Session report conventions

Evidence lands in `workshop/reports/o12-evidence-<stamp>/` (per-step logs, card pull,
decoded PNGs); the session narrative + verdicts go in a
`workshop/reports/o12-session-<date>.md` committed with it. The K15 render verdict
itself (page rendered vs K15's orphaned "Read failed to start." screen) is the
architect's read of `k15rt-01-render.png`; the K16 answer is the elapsed
column of `k16-results.csv` compared against the harness-era 10-25 s figures.
