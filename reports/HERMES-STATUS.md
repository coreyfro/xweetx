# Hermes status

## Resume here

- Instruction: 9. Steps 1-2 = MC5 debug-log diagnosis (why MC never requests a Salut connection); 3 = M2a
  3 cold boots (required procs MC5+avahi; Salut "connection: yes/no" per boot) + D geode trial + E report;
  4 = WP-17 desk work (DONE). Options A/B/D declined; C direction, evidence first.
- STEP 4 DONE -> reports/wp17-recon-2026-12-07.md + tools/scan-3dnow-draft.sh (committed 4c79914).
- INSTR 10 STEP 1 DONE (16:06 UTC): owner authorised clearing the modern-tree orphans (apps' Part 4 start
  stalled on a missing python module — fixed af955b8, apps rebuilding). Took lock (systems, TTL 45), rule-8
  identity check OK, ran `XO_SUGAR_TREE=modern xo-sugar-chroot stop`. The 3 orphans (avahi-daemon 14866,
  dbus-launch 14874, dbus-daemon 14875) had ALREADY self-exited by lock time — status shows **0 processes**
  (criterion met; stop exit 1 = nothing to stop). No reboot.
- NOW: Instruction 9 step 1 = MC diagnosis via the AccountManager.service wrapper (MC_DEBUG=1
  MC_LOGFILE=/tmp/mc.log); prep complete (see notes below). Then step 2 report, step 3 M2a (3 cold boots).
  Release the lock between steps.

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