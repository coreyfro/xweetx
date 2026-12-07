# Hermes status

## Resume here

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