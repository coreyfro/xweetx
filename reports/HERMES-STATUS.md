Instruction: 1
State: working
Updated: 2026-12-06 16:35 UTC
Step: 4 done and committed; step 5 (Sugar idle RAM vs SPEC target) starting

## Done (newest first)
- step 4: `BENCH=1 tools/kernel-ab.sh 192.168.3.152 xo1 618d 6166f 73` — all three BOOTED, smoke ok on all, bench run on each; machine back on active k618d. Report `reports/kernel-ab-xo1-20261206T1609Z.md` + raw `reports/kernel-ab-raw/xo1-20261206T1609Z/` (committed). bench rows next to stock below.
- step 3 (gap filled): bare-X screenshot of the real screen after the fbdev restart — `reports/xorg-fbdev-root-2026-12-06.png` (uniform black X root, valid image)
- step 3: X on the card — geode died on `Unable to open /dev/cpu/0/msr` (drivers now LOAD: -z lazy fix works; kernel has CONFIG_X86_MSR unset); fbdev attempt (once, as instructed) WORKS, kept. Old drivers on the card at /root/xorg-drivers-bindnow/. Evidence: `reports/sugar-first-session-working-2026-12-06.md` (01c37e0)
- step 2: USB drive reloaded with the step-1 build (verified mounted this session)
- step 1: rebuild verified — no BIND_NOW/FLAGS on either driver; check-elf.sh PASS; rootfs.tar regenerated with fixed drivers + new xo-sugar-chroot
- step 0: previous report pushed (01c37e0); this status file created and pushed (71d9dc4)

### Step 4 benchmarks vs stock (stock = tools/xo-bench.sh header, recon 2026-11-09 on stock OLPC 13.2)

| bench | stock | k618d (6.18.60) | k6166f (6.18.66) | k73 (7.3.4) |
|---|---|---|---|---|
| awk_loop_s | 8.84 | 52.83 | 53.11 | 52.95 |
| py_loop_s | 10.80 | 8.71 | 8.84 | 8.69 |
| py_start_x5_s | 1.87 | 1.10 | 1.09 | 1.08 |
| md5_64mb_s | 2.77 | 5.63 | 5.71 | 5.61 |
| sha1_64mb_s | 6.95 | 12.34 | 12.32 | 12.50 |
| sha256_64mb_s | 12.80 | 17.75 | 17.83 | 17.86 |
| dd_zero_mbps | 576 | 1066 | 1066 | 1066 |
| mem_used_kb (no Sugar, ~2 min post-boot) | — | 35708 | 36412 | 17176 |

Observations: (a) the awk gap is `/usr/bin/awk -> busybox` — busybox awk, ~6x slower than stock's awk; userspace package question, identical across kernels; (b) python loop and startup are FASTER than stock, hashes slower, dd ~1.85x faster; (c) k73 (7.3.4) sits ~18 MB lower in `mem_used_kb` at the same point after boot than the two 6.18 kernels — kernel memory-footprint observation worth a look; (d) smoke identical on all three (dcon, usb8xxx, touchpad, backlight, wifi, route, time sync; dmesg_errors=3 baseline = the usual usb8xxx wifi lines).

## Blocked / problems
- none

## Questions for the owner
- (carried over, answered by screenshot now) panel observation during fbdev X restart / Sugar session — xwd evidence committed instead; panel scan-out remains the one link not verifiable remotely
- geode on the XO-1 needs CONFIG_X86_MSR=y (architect's call) or a driver build that tolerates the missing MSR
- xo-sugar-chroot: machine-id cp inherits umask 0077 -> 600 -> cosmetic libdbus warning; chmod 644 after the cp
- should the build ship a full awk (busybox awk is 6x slower than stock's) — package-set decision
- this build ships no activities: after the first-run intro the home view would be empty
