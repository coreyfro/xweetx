Instruction: 3
State: working
Updated: 2026-12-06 17:40 UTC
Step: Instruction 2 DONE (report `reports/geode-and-home-view-2026-12-06.md`); Instruction 3 step 1 starting (rebuild sugar+sugar-toolkit with the owner-key fix)

## Done (newest first)
- instruction 2 step 5: report `reports/geode-and-home-view-2026-12-06.md` — step 2 (blocked -> architect answered: owner-key gate, fixed in 2308330), step 3 (geode on 6166m: MSR fixed, driver segfaults at the DCON check — evidence + hypothesis), step 4 table with the memory-breakdown rows; committed with this status
- instruction 2 step 4: `BENCH=1 kernel-ab 618d 6166m 73` — all BOOTED, smoke ok, back on 618d; report `reports/kernel-ab-xo1-20261206T1717Z.md` + raw committed. Note for the architect: the breakdown rows do NOT localise the ~18.5 MB k73 gap (anon identical, k73 slab higher, bzImage sizes near-identical) — see the report's observation 2
- instruction 2 steps 1+3: 6166m built+deployed (sha256-verified) + fixed xo-sugar-chroot copied; geode trial run + full restore (fbdev conf back, X up on fbdev, k618d active, lock free)
- instruction 2 step 2: blocked -> answered by Instruction 3 (first-run gate = owner key pair, DSA-only in 0.96, no ssh-keygen in image); my forensics (gconf location, missing owner.keys, intro/window.pyc strings) fed the answer
- instruction 1: done (8ca6168)

## Blocked / problems
- none open. (Geode segfault on the trial kernel is documented for the architect in the report; Instruction 3 does not ask me to patch the driver.)

## Next (Instruction 3)
1. `make O=output/xo1 sugar-toolkit-dirclean sugar-dirclean && make O=output/xo1` (tmux); verify both 0002 patches applied, dropbearkey in target, check-elf.sh PASS
2. reload the USB drive with the new rootfs.tar (lock apps)
3. clean first run: delete stale profile dirs on the drive, run `jarabe.intro.window.create_profile("XO-tester")` as olpc, verify owner.key* (expect ssh-ed25519), start + 120 s screenshot (home view expected) + 180 s SUGAR_IDLE bench, stop, release
4. DCON read-only check on the card (Sugar not running): ls dcon sysfs + backlight class, cat freeze, exact "Cannot unfreeze the DCON" line from shell.log — change nothing
5. report `reports/sugar-home-view-2026-12-06.md`, status done, `tools/wait-for-instructions.sh 3`

## Questions for the owner
- (carried) panel scan-out: what the physical XO-1 shows is still unverified remotely; the DCON freeze-node permission issue makes an owner eyeball check valuable if convenient
