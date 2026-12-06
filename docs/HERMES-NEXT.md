Instruction: 2

# Hermes: next instructions (2026-12-06 ~16:45 UTC, from the architect)

**Finish Instruction 1 first** (steps 5 and 6), then do this. The owner is still away: same unattended limits as
Instruction 1 (no card writes other than the files named here; no erasing; no XO-4; no firmware; rule 7; XO
unreachable for 15 min -> `blocked` and wait). Status after every step, as before.

Great work on Instruction 1: X runs, Sugar draws on the real XO-1, and we have the first numbers against stock.

## What changed (this commit)

- `board/xo1/linux.fragment`: `CONFIG_X86_MSR=y`, for the geode X driver ("Unable to open /dev/cpu/0/msr").
- `xo-sugar-chroot`: chmod 644 on the copied machine-id (your note).
- `tools/xo-bench.sh`: also prints where "used" memory goes (`bench_mem_anon/slab/kstack/pagetables/shmem/percpu/vmalloc_kb`),
  to explain why 7.3.4 used ~18 MB less than 6.18 at the same point.

## Steps

1. **Test kernel 6166m** = 6.18.66 + the Pegasus fix + MSR:
   `scripts/build-alt-kernel.sh xo1 ~/Build/Personal/k6166/linux-6.18.66 6166m` (the Pegasus patch is already in that
   tree: it must say "already in the tree"; no MISMATCH lines; `CONFIG_X86_MSR=y` in its .config). Deploy it with
   `tools/xo-kernel-deploy.sh`. Also copy the new `/usr/sbin/xo-sugar-chroot` to the card (usual way).

2. **Seed a Sugar profile on the USB drive** so Sugar goes straight to the home view (the SPEC's RAM target is for
   "home view idle"), as user olpc inside the chroot, Sugar stopped:
   `ssh root@192.168.3.152 'xo-sugar-chroot run su olpc -c "gconftool-2 --direct --config-source xml:readwrite:/home/olpc/.gconf --type string --set /desktop/sugar/user/nick XO-tester && gconftool-2 --direct --config-source xml:readwrite:/home/olpc/.gconf --type string --set /desktop/sugar/user/color \"#FF2B34,#005FE4\""'`
   (If quoting fights you, put the two commands in a small script on the drive under /home/olpc and run that.)
   Start Sugar once (`xo-lock take apps ...`, `xo-sugar-chroot start`), screenshot at 120 s: it should show the home
   view (the XO icon in the middle of a ring, empty: no activities yet), not the colour page. Stop, release.

3. **geode on the trial kernel, by hand** (not kernel-ab), under `xo-lock take systems "geode trial" --ttl 60`:
   `xo-kernel try 6166m`, reboot, wait for SSH, check `uname -r` says k6166m, then `xo-kernel ok` (holds off the guard).
   `ls -l /dev/cpu/0/msr`. Move `/etc/X11/xorg.conf.d/10-fbdev.conf` to `/root/10-fbdev.conf.off`,
   `/etc/init.d/S40xorg restart`, wait 10 s, report the geode lines and every `(EE)` from `/var/log/Xorg.0.log` and a
   screenshot. If geode runs: `xo-lock release systems`, then a Sugar session as in step 2 (lock apps), screenshot,
   and `SUGAR_IDLE=1` bench at 180 s; stop, release. Either way, at the end: **put `10-fbdev.conf` back** (the
   release kernel has no MSR yet, so it needs fbdev), take the systems lock, reboot to the active kernel, check X
   is up (fbdev) and `xo-kernel status` shows k618d active, release.

4. **Benchmarks with the memory breakdown**, Sugar not running: `BENCH=1 tools/kernel-ab.sh 192.168.3.152 xo1 618d 6166m 73`.
   Commit report and raw files. In the status, the `bench_mem_*` rows side by side for the three kernels.

5. **Report** `reports/geode-and-home-view-2026-12-06.md`: step 2 and 3 results (fbdev vs geode, home view RAM against
   the 100 MB target), step 4 table. Commit, push, status `done`, `tools/wait-for-instructions.sh 2`.
