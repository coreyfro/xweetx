Instruction: 1
State: done
Updated: 2026-12-06 16:40 UTC
Step: 6 done — full report in reports/bench-xo1-2026-12-06.md; waiting for Instruction 2 (tools/wait-for-instructions.sh 1 running)

## Done (newest first)
- step 6: `reports/bench-xo1-2026-12-06.md` — step 4 table + step 5 figures + stock side by side + observations; screenshots `reports/sugar-idle-60s-2026-12-06.png`, `reports/sugar-idle-180s-2026-12-06.png` (first-run intro color-picker, stable; vision-verified)
- step 5: Sugar on the real screen, idle RAM measured — `bench_mem_used_kb=59652` (~58 MB) vs SPEC target <=100 MB: PASS, ~half of stock's ~123 MB; bootid 5035d24a-98fd-4e82-85ad-864cae65e074 before = after (no reboot, figures stand); load 0.10, sugar_procs=1, swap 0; log tail benign warnings only; stopped + lock released
- step 4: kernel-ab+BENCH — k618d/k6166f/k73 all BOOTED, smoke identical and passing, benched; kernels benchmark-identical within noise; awk gap is busybox awk (6x stock); python faster, hashes slower, dd 1.85x faster than stock; k73 sits ~18 MB lower in mem_used_kb post-boot. Report `reports/kernel-ab-xo1-20261206T1609Z.md` + raw dir (committed)
- step 3: X on the card — geode died on /dev/cpu/0/msr (drivers now LOAD: -z lazy fix works; CONFIG_X86_MSR unset); fbdev (one try, as instructed) WORKS, kept; bare-X screenshot `reports/xorg-fbdev-root-2026-12-06.png`; old drivers backed up on the card. Evidence: `reports/sugar-first-session-working-2026-12-06.md` (01c37e0)
- step 2: USB drive reloaded with the step-1 build; verified mounted
- step 1: rebuild verified — no BIND_NOW/FLAGS; check-elf.sh PASS; rootfs.tar with fixed drivers + new xo-sugar-chroot
- step 0: previous report pushed; status file created/pushed (71d9dc4, bb84bb4)

## Blocked / problems
- none

## Questions for the owner
- geode on the XO-1 needs CONFIG_X86_MSR=y (architect's call) or a driver build that tolerates the missing MSR
- xo-sugar-chroot: machine-id cp inherits umask 0077 -> 600 -> cosmetic libdbus warning; chmod 644 after the cp
- should the build ship a full awk (busybox awk is ~6x slower than stock's — the awk bench row measures it)
- this build ships no activities: after the first-run intro the home view would be empty
- k73 (7.3.4) shows ~18 MB lower mem_used_kb than the 6.18 kernels at the same post-boot point — worth a look (architect)
