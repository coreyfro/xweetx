# O12 card session runbook (D17)

The O12 card session **execution-only**, per architect note A-85 (2026-12-16):
identity check first, then K14 a/b/c, the K15 Read re-test, K16, and the D1
cProfile half — each check a script printing PASS/FAIL with its evidence path.

**Prerequisite (owner task O12):** the N17 card (`c1ddc867…`) written from
smarty `output/sdimage-v02chat-c1ddc867/` **with `sshkeys.pub` on its XOBOOT
partition** (agent key `SHA256:8eFlRAXFUkJXc8lbH38I4oqiGaQDJhAmRn4LLxqcJHo`).
Without the key there is no access — do not try to repair it (A-69); that is
an owner task line.

## Run it

```sh
cd ~/Build/Personal/xweetx
tools/o12-session/run-session.sh            # all steps, in order
tools/o12-session/run-session.sh 00 01      # or a subset
```

The runner takes the `xo-lock` (`cron-o12`, ttl 45), syncs the tools to the
card over SSH pipes with sha256 on both ends (dropbear has no scp), runs each
step with `ssh root@192.168.3.152 'sh -s' < step`, tees every output to
`workshop/reports/o12-evidence-<stamp>/`, pulls `/root/o12-ev/` back as a tar, decodes
the framebuffer `.raw` captures with `tools/fb2png.py`, and releases the lock.

**Fail-closed:** step 00 (identity) failing stops the session and the card lane
(A-81) — one status line for the owner, no improvisation. Other steps record
honest FAILs and continue; a FAIL is a result with evidence, not an error to
work around mid-session.

**Card rules in force throughout:** the lock is held by this session (holder
names it); the identity check is Rule 8 + the N17 markers; BusyBox on the card
has no bash/timeout/scp/stat — every script here is POSIX sh and runs through
`sh -s`; never an XO password in argv or a log; the robot-ap passphrase is
throwaway and never stored on the card (see below).

## Steps

| Step | Script (card side) | What it proves | PASS criterion |
|---|---|---|---|
| 00 | `steps/00-identity.sh` | Rule 8 + the card IS the N17 image | i586, `/usr/sbin/xo-kernel`, bench IP, `SECRETS_TIMEOUT` in `network.pyc` (0007), `is still starting` in `misc.pyc` (0008), `read_file` without `readfp` in Terminal's `terminal.py` (0002), `/usr/share/mime/mime.cache` present (N17). New bootid recorded as the card fact. Any miss → stop the lane |
| 01 | `steps/01-k14a-terminal.sh` | K14(a): Terminal launches, takes a command, survives close + Journal resume with terminalrc | window appears (xwaitwin, bundle contains Terminal); `touch /tmp/o12-k14a-marker` typed via XTEST creates the file; close (Stop button, `sl_stop.py` WM_DELETE fallback) removes the window; a new Journal object appears; double-click resume brings the window back |
| 02 | `steps/02-k14b-keydialog.sh` + `steps/02v-join-verify.sh` + `robot-ap-up.sh`/`robot-ap-down.sh` (Pi) | K14(b): Key Dialog self-close (~110 s, sugar3 0007) + clean join failure + second join works | dialog closes by itself at 90–160 s measured from dialog appearance; no device left associated after the abandoned join; second join connects (NM state + 10.42.0.x + ping 10.42.0.1); saved connection deleted, psk residue zero, `sa.log` metadata-only readout then shredded |
| 03 | `steps/03-k14c-double-resume.sh` | K14(c): double resume while the first is still starting | no `NoneType … activate` in the new shell.log lines (0008 holding); exactly ONE window afterwards |
| 04 | `steps/04-k15-read-retest.sh` | K15 Read re-test with a real PDF (A-79 recipe; N17's shared-mime-info fix) | Gio answers `application/pdf` (fail-closed pre-check); one deduped Journal entry from a locally built PDF; Read window appears; no `failed to start` / `Can not load document` / Traceback in Read's log; window alive at +60 s; `k15rt-01-render.raw` PNG is the visual proof for the architect |
| 05 | `steps/05-k16-timed-launches.sh` | K16: human-style launches, timed | one double-click launch per activity from the View (no Journal), click→window seconds in `k16-results.csv`; NOTFOUND/TIMEOUT rows are data, not crashes |
| 06 | `steps/06-d1-cprofile.sh` | D1's pending confirm/refute half (A-49) | 3 cProfile runs of `sugar3.graphics.toolbutton` import + 1 `-X importtime` cross-check complete (tmpfs-only, headless); the registration-vs-bytecode split is the agent's analysis of the evidence (split-hint lines included) |

## K14(b) mechanics (the only step with a Pi-side secret dance)

1. `robot-ap-up.sh` (Pi): arms the A-14 auto-revert FIRST (`systemd-run`,
   15 min: con down + del), generates a throwaway psk into `/root/.o12-robotap-psk`
   (600, Pi only), creates `robot-ap` on wlan0 (`autoconnect no`, ipv4 shared =
   10.42.0.1/24), brings it up, confirms the eth0 uplink, disarms the revert.
   The psk passes through nmcli's argv briefly — bench-only, root-only,
   throwaway; never in the repo, logs, or the card.
2. `02-k14b-keydialog.sh` (card): captures NM's SecretAgent traffic to
   `/root/o12-ev/sa.log` (600) — **it may carry the passphrase**: metadata-only
   readout (counts, value presence/length, never values), then overwrite+delete
   (A-26). Opens Neighborhood → robot-ap → Connect; measures the dialog's
   self-close; verifies the clean failure; deletes stale connections; reopens
   the second join and exits **42** at `WAIT-FOR-KEY` with the dialog open.
3. `run-session.sh` pipes the psk through SSH stdin into
   `xo-xtest.py type -` (never argv on the card, never echoed, never logged) +
   `key Return`.
4. `02v-join-verify.sh` (card): connection verified (state + IP + ping),
   sa.log metadata readout + shred, saved connection deleted, residue check.
5. `robot-ap-down.sh` (Pi): con down + del, psk file shredded, revert unit
   disarmed, final state shown. A-14: robot-ap is down between runs.

If step 02 fails before WAIT-FOR-KEY, the runner still runs 02v for hygiene
(shred any capture, clean connections) and tears robot-ap down whatever happens.

## Evidence conventions

- Card side: `/root/o12-ev/` (pulled back automatically).
- Pi side: `workshop/reports/o12-evidence-<stamp>/` — per-step `.log` (the PASS/FAIL
  stream), `card-evidence/` (the pull), decoded `.png` per `.raw` fb capture.
- Framebuffer format (A-61): X runs depth 24 → XRGB8888, stride 4800,
  4,320,000 bytes/frame; `tools/fb2png.py` decodes (do NOT decode as RGB565).
- Commit the evidence dir with the session report (`workshop/reports/o12-session-*.md`);
  psk material never enters the repo (there is none by design).

## What was dry-run on the Pi (A-85: "dry-run what you can … today")

- Every `.sh`: `sh -n` (syntax) — all POSIX-sh constructs only.
- Every `py/`: `python3 -m py_compile` (the `gi`/`sugar3` imports are
  card-only by design, like every existing card tool).
- Step 00's marker greps against the REAL build target tree on smarty (see
  `workshop/reports/d17-o12-card-runbook-2026-12-16.md`).
- NOT dry-runnable off-card, by nature: the X/Atspi UI paths (view icon
  positions, dialog widget names), NM dialog timing, and the framebuffer —
  these need the booted card. The scripts are written so a wrong guess fails
  LOUD with evidence (census + fb captures at every stage) instead of
  silently passing; a first session may need one evidence-guided adjustment
  (e.g. an Atspi needle), which is recorded in the session report, not hidden.

## Pitfalls carried from earlier sessions

- As root, Atspi sees an empty registry — every UI tool runs as `olpc` with
  the session's `DBUS_SESSION_BUS_ADDRESS` (`session_env.py` discovers it from
  the live session process).
- Journal rows and View icons open on a real DOUBLE-click; select+Return is
  focus-flaky (K10 lesson).
- `xwaitwin.py` waits for a NEW window (it baselines current ones) — use
  `win_count.py` for appeared/disappeared/how-many questions.
- The card's BusyBox has no bash/timeout/scp/stat; `sleep` takes integers only.
- Dropbear host keys regenerate across boots on this image — a changed host
  key is NOT an identity signal (status FYI 2026-12-16); identity rests on
  Rule 8 + the markers + the bootid. If SSH refuses on a changed key:
  `ssh-keygen -R 192.168.3.152` (known_hosts cleanup only — never auth changes).
- Stock controls (.118/.65): never touch their auth, ever (A-83).
