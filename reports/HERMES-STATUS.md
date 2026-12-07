# Hermes status

## Resume here

- Instruction: 9. Steps 1-2 = MC5 debug-log diagnosis (why MC never requests a Salut connection); 3 = M2a
  3 cold boots (required procs MC5+avahi; Salut "connection: yes/no" per boot) + D geode trial + E report;
  4 = WP-17 desk work (DONE). Options A/B/D declined; C direction, evidence first.
- STEP 4 DONE -> reports/wp17-recon-2026-12-07.md + tools/scan-3dnow-draft.sh (committed 4c79914).
- 15:12UTC: apps RELEASED the lock but left 3 ORPHANED modern-tree procs (avahi-daemon, dbus-launch…sugar,
  dbus-daemon; NO sugar shell / MC5) from their stalled Part 4. They block `xo-sugar-chroot start` (classic)
  — line 145 refuses while any drive proc runs. Both lock-waiters exited (saw the lock free).
- NOT interfering (modern = apps' lane): will not kill their procs or reboot .152 without owner OK.
  Reported to owner with options: clear orphans (`XO_SUGAR_TREE=modern xo-sugar-chroot stop`) / apps cleans /
  reboot / wait. Apps' own Signal escalation about this "XO session conflict" never sent (signal-cli DOWN on
  the Pi; owner must re-register), and their TUI clarify timed out — owner may be unaware.
- Next: owner decides how to clear the orphans; then steps 1-2 (MC diagnosis; wrapper plan in prep notes
  below), then step 3 (M2a). Step-1 prep is complete and ready to execute the moment .152 is clean.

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