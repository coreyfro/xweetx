# Hermes status

## Resume here

- Instruction: 9 (architect: die timer is right, stock does the same; real question = why MC5 never asks
  Salut for a connection). Steps 1-2 = MC debug-log diagnosis; 3 = M2a 3 cold boots (required procs =
  MC5+avahi only; record Salut "connection: yes/no" per boot) + D geode trial + E report; 4 = WP-17 desk
  work between XO turns. Options A/B/D declined; C direction, evidence first.
- STEP 4 (WP-17 recon) DONE -> reports/wp17-recon-2026-12-07.md + tools/scan-3dnow-draft.sh (committed).
  Findings: xo1 uses BR2_x86_geode -> -march=geode -mtune=pentium (3DNow+MMX on, SSE off = matches the
  Geode LX). Literal i586+tune=geode would DISABLE 3DNow+MMX (worse; rejected). 3DNow scan: 0/467 ELFs
  (detector validated). NEON: patch select BR2_ARM_CPU_HAS_NEON != BR2_ARM_FPU_NEON; reversing the select
  alone leaves -mfpu=neon (mismatch); 23 packages gated. Nothing changed (recon only).
- 15:2x local: apps STILL HOLDS the lock (expiring ~33 min) -> steps 1-3 blocked; retrying lock ~every 10 min.
- Next when lock frees: instr 9 steps 1-2 = MC5 debug-log diagnosis (why MC5 never requests a Salut
  connection), then step 3 M2a 3 cold boots. .152 Sugar stopped, bootid `86b9f89e…`, lock held by apps.

## Instruction 8 — evidence (current)

- 2026-12-07 recovery session: git pull clean (f9cf93a briefing). No unpushed status edits (stale file said
  Instruction 7; Instruction 7 evidence archived to `reports/status-archive/systems-2026-12-07.md`).
- Step 1 checks (re-verified, not redone): patch applied, build exit 0, new tar sha256 above, check-elf PASS.