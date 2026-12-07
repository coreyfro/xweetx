# Hermes status

## Resume here

- Instruction: 8 (salut recipe fix -> reload .152 -> C.2 bus test -> M2a). Updated 2026-12-07 14:20 local.
- Step 1 (Pi rebuild) DONE, verified this session: log `build-logs/instr8-salut-rebuild-2026-12-07.log`
  line 11 = `Applying 0002-salut-don-t-make-criticals-fatal.patch`; `BUILD_EXIT=0`;
  `rootfs.tar` sha256 `d0c536727ce2361a67a26f09ab7332a1a58be056df8237bc840a63e47ea43600` (12-06 21:28);
  `scripts/check-elf.sh` PASS (467 ELF, 0 SSE, 0 half-float). No tmux running, nothing to wait on.
- Step 2 (copy script + load) NOT DONE: card's `/usr/sbin/xo-sugar-chroot` = `3a6592c5…` (old, no keep/fresh,
  grep=0); repo copy = `b725f77d…` (keeps /home/olpc, `--fresh`). Card tree `classic` mounted, 0 running.
- .152 state: lock free (apps expired), bootid `86b9f89e-0ce3-4945-aecb-3790812f86a9`, /dev/sda 26.5G free.
- Next: step 2 — take lock (systems, TTL 60), identity check, pipe-copy new script + new rootfs.tar,
  sha256 both ends, `xo-sugar-chroot load < rootfs.tar` (NO --fresh), release lock. Then C.2, then M2a.
- Untracked `logs/` in checkout (one serial capture, 12-06): left untracked deliberately, not mine to commit.
- Open questions: none.

## Instruction 8 — evidence (current)

- 2026-12-07 recovery session: git pull clean (f9cf93a briefing). No unpushed status edits (stale file said
  Instruction 7; Instruction 7 evidence archived to `reports/status-archive/systems-2026-12-07.md`).
- Step 1 checks (re-verified, not redone): patch applied, build exit 0, new tar sha256 above, check-elf PASS.