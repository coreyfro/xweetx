# Hermes status

## Resume here

- Instruction: 9 (architect: die timer is right, stock does the same; real question = why MC5 never asks
  Salut for a connection). Steps 1-2 = MC debug-log diagnosis; 3 = M2a 3 cold boots (required procs =
  MC5+avahi only; record Salut "connection: yes/no" per boot) + D geode trial + E report; 4 = WP-17 desk
  work between XO turns. Options A/B/D declined; C direction, evidence first.
- 15:05 local: apps HOLDS the lock (their instr 9, expiring 43 min) -> doing step 4 (WP-17 desk work)
  now, retrying the lock every 10 min. No xdotool in tree -> F1 screenshot skipped per instr 9.5.
- C.2 report + options committed (59b8a9e). .152: lock held by apps, Sugar stopped, bootid `86b9f89e…`.
- Next: WP-17 recon (flags/3DNow!/NEON patch note -> reports/wp17-recon-2026-12-07.md), then MC log when lock frees.

## Instruction 8 — evidence (current)

- 2026-12-07 recovery session: git pull clean (f9cf93a briefing). No unpushed status edits (stale file said
  Instruction 7; Instruction 7 evidence archived to `reports/status-archive/systems-2026-12-07.md`).
- Step 1 checks (re-verified, not redone): patch applied, build exit 0, new tar sha256 above, check-elf PASS.