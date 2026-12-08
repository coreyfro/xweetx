# Hermes status

## Resume here

- **Instruction 13 step 1 DONE + M2A STAND-DOWN (2026-12-08 ~00:15 UTC).**
  **600 answer: `image: 644; cause: pre-existing on this card (older image) — not the current image, not my bisect.`**
  Evidence: `rootfs.tar` (2026-12-06 21:28) ships `./etc/passwd`+`./etc/group` at 644, shadow at 600 (correct);
  my instr-11 bisect only used `cp`/`>>` on `/etc/passwd` — both verified to preserve the destination's mode
  (test: cp from a 600 src onto a 644 dst stays 644), so the bisect cannot have set 600. The card predates the
  644 image; a fresh flash yields 644.
  **M2a: stood down per owner (Option 1)** — apps' M2a is the real one (runs 1+2 pushed consistent, run 3 was
  apps' at hand-off; card was under apps' lock with MC5+avahi+salut up). I did not touch the lock or the card.
  **Side finding (feeds Instruction 14.2):** `configs/xo1_defconfig:40` sets `BR2_ROOTFS_USERS_TABLES` but the
  built `output/xo1/.config` has it `""` — the Pi's classic build does not follow the defconfig; full drift
  report in progress.
- **Instruction 12 DONE (2026-12-07 ~21:12 UTC). SALUT IS CONNECTED — IM path works end to end.**
  Report: `reports/instr12-salut-connected-2026-12-07.md`; evidence `reports/mc-salut-connected-2026-12-07.log`
  (last avahi error line 441 @21:00:40 pre-fix; `on_connection_ready: connection is ready` line 523 @21:04:45);
  screenshot `reports/sugar-salut-connected-2026-12-07.png`. **C.2 met:** connection name
  `org.freedesktop.Telepathy.Connection.salut.local_xmpp.c7fd34d2` on session bus, telepathy-salut pid 1696
  steady >6 min, ContactList subscribe+publish handled by Client.Sugar, zero invalidations post-fix.
  Account ConnectionStatus reads 0 = Salut link-local has no peer on the link yet (expected; need a 2nd
  Salut peer for a Neighborhood ring). **TRUE ROOT CAUSE found beyond instr-11:** host `/etc/passwd` was
  mode **600**; the dbus daemon (runs as user `dbus` via `<user>dbus</user>`) cannot read a 600 passwd, so
  it silently drops ALL non-root/non-dbus connections. ab4ef28 appends `olpc` but does NOT chmod — I applied
  `chmod 644 /etc/passwd /etc/group` + dbus restart → olpc connects, Salut up. **Architect action items:**
  (1) confirm current images ship host passwd at 644 (this card's was 600); (2) add `chmod 644` to ab4ef28
  after the olpc append so the fix is self-contained on pre-fix cards. Machine: passwd 644 + olpc present,
  dbus healthy, Sugar RUNNING (9 procs), **lock held by apps** (left as-is), salut 1696 connected.
- **Instruction 11 bisect DONE (2026-12-07 ~20:40 UTC). ROOT CAUSE FOUND — report filed:**
  `reports/instr11-system-bus-2026-12-07.md`. **The system bus refuses any uid with no HOST
  /etc/passwd entry.** olpc(1000) exists only in the chroot; the BEETX host rootfs has no olpc (and
  no avahi) account. telepathy-salut runs as olpc -> EXTERNAL auth can't resolve uid 1000 -> connection
  dropped -> AVAHI_ERR_DBUS_ERROR -> Salut NetworkError. Chroot is innocent (root-in-chroot works;
  every host-passwd uid works on host AND chroot; only uid 1000 fails). **Proposed fix (NOT applied,
  awaiting architect): add olpc(1000)+avahi system accounts to the BEETX host rootfs.** CAVEAT: dbus
  caches uid->name — verify any fix after a dbus restart/reboot, not just by re-adding to passwd.
  Machine state: host passwd/group reverted clean; dbus restarted during bisect (pid 19096, runtime
  change, resets on reboot, root bus healthy); lock taken+released (free); NO image change made.
- **Instruction 9 steps 1-2 DONE (2026-12-07 ~17:10 UTC). Hypothesis OVERTURNED — report filed:**
  `reports/instr9-mc-connect-2026-12-07.md` + evidence log `reports/mc-debug-2026-12-07.log` (665 lines).
- **Finding:** MC5 *does* autoconnect salut/local_xmpp/account0 (Enabled=true, Valid=true,
  ConnectAutomatically=true, no password; ValidAccounts=[account0], InvalidAccounts=[]). The connection
  dies at `Calling Connect()` -> "Unable to initialize the avahi client: Failed to create avahi client:
  An unexpected D-Bus error occurred" (AVAHI_ERR_DBUS_ERROR=-22) -> NetworkError -> backoff retries
  3/9/27/81/243/729/1800s, forever. Root cause pinned: **olpc cannot register on the SYSTEM D-Bus**
  (dbus-send --system as olpc: "Failed to register on connection ... Did not receive a reply", even with
  explicit --bus path; root works on the same socket; olpc's SESSION bus works fine). avahi-daemon itself
  is healthy (org.freedesktop.Avahi on system bus, policy allows anyone, socket 777). Profile untouched.
- **WAITING ON ARCHITECT** for the fix direction (Rule 12): why olpc's system-bus registration fails
  despite `<allow user="*"/>` + EXTERNAL auth. Candidates in the report (strace the handshake, dbus-daemon
  log level, image D-Bus config). Do NOT start fixing unilaterally.
- **Step 3 (M2a, 3 cold boots) deliberately NOT started yet** — flagged to owner alongside the finding;
  protocol notes below still apply (BASELINE.md §3; confirm reboot path first; required procs MC5+avahi;
  Salut connection will read "no" per boot = known open item, not a fail).
- Machine state after step 1: Sugar STOPPED (`xo-sugar-chroot stop`, 0 processes), lock FREE, classic tree
  still mounted. Diagnostic edits live in the tree and reset on next `load`: AccountManager.service Exec
  wrapped -> /tmp/mc5-debug (backup .orig), plus /tmp/mc.log, /tmp/mc-stderr.log, /tmp/mcquery.sh.
- Instruction 10 step 1 was DONE earlier (orphans had self-exited; status showed 0 processes).
- Step 4 (WP-17 recon) DONE -> reports/wp17-recon-2026-12-07.md + tools/scan-3dnow-draft.sh (4c79914).

## Instruction 9 prep notes (desk, done while locked out)

- STEP 1 wrapper target: the MC daemon is launched by **AccountManager.service**
  (`Exec=/usr/libexec/mission-control-5`), NOT MissionControl5.service (that one only runs
  `mc-wait-for-name --activate …` -> StartServiceByName, and D-Bus activation gives the spawned service a
  CLEAN env, so env vars set there never reach the daemon). So the wrapper goes on AccountManager.service —
  the same "wrap the Exec that launches the daemon" shape as Salut's file. MC honors MC_DEBUG
  (mcd-debug.c:133) and MC_LOGFILE (:166, tp_debug_divert_messages). /bin/sh = busybox in the tree; the
  chroot /tmp is a real dir (not tmpfs), so /tmp/mc.log persists at /mnt/xosugar/tmp/mc.log on the card.
  Planned edit: `Exec=/bin/sh -c 'MC_DEBUG=all MC_LOGFILE=/tmp/mc.log G_MESSAGES_DEBUG=all exec
  /usr/libexec/mission-control-5'`. The architect named MissionControl5.service; I will flag the
  AccountManager nuance in the step-2 report (tree-only diagnostic edit; next `load` resets it).
- STEP 3: M2a protocol = docs/BASELINE.md §3; tools/xo-bench.sh exists. Cold boot = power-on / Esc /
  `boot sd:\boot\olpc.fth` (history line 187) — may need the owner, OR a remote `reboot` if .152's firmware
  auto-boots the card. Confirm the reboot path before rebooting (a failed reboot strands the XO). Record
  Salut "connection: yes/no" per boot; required procs = MC5 + avahi only.

## Instruction 8 — evidence (superseded by Instruction 9)

- Archived in reports/status-archive/systems-2026-12-07.md. Recovery: git pull clean (f9cf93a); step-1 checks
  re-verified (patch applied, build exit 0, tar sha d0c53672…, check-elf PASS 467 ELF/0 SSE). C.2 FAIL
  diagnosed (telepathy-glib run.c DIE_TIME 5000) in reports/instr8-c2-salut-die-timer-2026-12-07.md.