# Hermes status

## Resume here

- Instruction: 8 — steps 1-2 DONE, step 3 (C.2) **FAILED with a full diagnosis; BLOCKED on architect**.
  Updated 2026-12-07 14:45 local. Full report: `reports/instr8-c2-salut-die-timer-2026-12-07.md`.
- C.2 verdict: patch works (int3 27→27, no crash loop) but Salut exits ~5 s after each activation:
  telepathy-glib 0.18.2 run.c DIE_TIME=5000 kills the CM when no connection exists; MC 5.12.3 only
  auto-connects on "transport connected" (mcd-master.c:131-166), which never fires in the chroot.
  SALUT_PERSIST=1 keeps it alive + name on the bus, but MC5 still creates no connection.
- Options A-D for the architect are in the report (run.c patch / SALUT_PERSIST activation file /
  MC5 transport / redefine C.2). M2a's three-process requirement fails on every boot until decided.
- .152 end state: Sugar stopped, lock FREE, 0 chroot processes, bootid unchanged `86b9f89e…`.
- Also flagged: .65 stock host key no longer matches known_hosts (did not accept blindly);
  F1 screenshot needs a human or another way to press F1; home-view PNG committed.
- Waiting: `tools/wait-for-instructions.sh 8` (background). Steps 4-5 (M2a, geode trial, report) on hold.

## Instruction 8 — evidence (current)

- 2026-12-07 recovery session: git pull clean (f9cf93a briefing). No unpushed status edits (stale file said
  Instruction 7; Instruction 7 evidence archived to `reports/status-archive/systems-2026-12-07.md`).
- Step 1 checks (re-verified, not redone): patch applied, build exit 0, new tar sha256 above, check-elf PASS.