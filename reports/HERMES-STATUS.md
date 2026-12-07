# Hermes status

## Resume here

- Instruction: 8. Updated 2026-12-07 14:35 local. Next: step 3 (C.2) — `xo-sugar-chroot start`, wait 5 min,
  check MC5+Salut+avahi running, Salut pid stable, no new int3 in dmesg, `ConnectionManager.salut` in
  ListNames, F1/F3 screenshots. Then M2a (Instruction 6 steps 3-5). Lock: systems RELEASED after step 2;
  `start` takes apps itself. bootid `86b9f89e-0ce3-4945-aecb-3790812f86a9`.
- Step 1 (Pi rebuild) DONE: patch applied (log line 11), BUILD_EXIT=0, `rootfs.tar` sha256
  `d0c536727ce2361a67a26f09ab7332a1a58be056df8237bc840a63e47ea43600`, check-elf PASS (467 ELF, 0 SSE).
- Step 2 (copy + load) DONE 14:30: new script on card sha `b725f77d…` (both ends); loaded via ssh pipe
  (no staging file: load umounts the drive); output "kept the olpc profile"; tree = BEETX Buildroot
  2026.02.3, 146.4M. Verified: tree's telepathy-salut = `cc21f269…` (= new build, was `aab6fc1e…`);
  activation file stock (`Exec=/usr/libexec/telepathy-salut`, wrapper gone); profile intact
  (.sugar/default: data, datastore, owner.key…); no /tmp/salut.log.

## Instruction 8 — evidence (current)

- 2026-12-07 recovery session: git pull clean (f9cf93a briefing). No unpushed status edits (stale file said
  Instruction 7; Instruction 7 evidence archived to `reports/status-archive/systems-2026-12-07.md`).
- Step 1 checks (re-verified, not redone): patch applied, build exit 0, new tar sha256 above, check-elf PASS.