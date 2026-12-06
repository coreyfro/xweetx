Instruction: 1

# Hermes: next instructions (2026-12-06, from the architect)

**The owner is away today.** Work unattended through these steps. Rule 11 (WORKPACKAGES) is new: after **every**
step, update `reports/HERMES-STATUS.md` (format at the end) and push. When you finish or get blocked, run
`tools/wait-for-instructions.sh 1` and continue when it says Instruction 2 is ready. Questions for the owner go
in the status file; don't wait for answers, carry on with what doesn't need them.

Unattended limits today: no card writes other than the files named below; no erasing anything; don't touch the
XO-4; no firmware; rule 7 (two strikes, then stop that step and move to the next). If the XO-1 is unreachable for
15 minutes, set the status to `blocked` and wait (the owner can power-cycle it later).

## What changed (42618c5)

- **X:** the drivers' missing symbols live in X server sub-modules (`libfbdevhw.so`, `libshadow.so`, both on the card)
  that the drivers load after themselves. glibc resolves such calls lazily; musl defers them only for lazily bound
  objects, and Buildroot's full RELRO linked everything with `-z now`. `external.mk` now links xf86-video-fbdev and
  xf86-video-geode with `-z lazy`. In QEMU, Xorg now loads both. Whether they drive the XO-1's screen is for you.
- **xo-sugar-chroot:** the machine-id is written only to the chroot's `/etc/machine-id`, never through a symlink.
- **New tools:** `tools/xo-bench.sh` (the recon's stock benchmarks, plus the RAM figure the SPEC targets use) and
  `BENCH=1` for `tools/kernel-ab.sh` (benchmarks every kernel that boots, as rows of its table).

## Steps

0. `git pull --rebase`, push your report (57cefe2). Create `reports/HERMES-STATUS.md` (format below), push.

1. **Rebuild on the Pi** (tmux, log to build-logs/):
   `cd ~/Build/Personal/buildroot && make O=output/xo1 xdriver_xf86-video-fbdev-dirclean xdriver_xf86-video-geode-dirclean && make O=output/xo1`
   `readelf -d` of both drivers in `output/xo1/target/usr/lib/xorg/modules/drivers/` must show no `BIND_NOW` and no
   `Flags: NOW`. `scripts/check-elf.sh ../buildroot xo1` must PASS.

2. **Reload the USB drive** (it has xwd, needed for screenshots below): `xo-lock take apps "reload" --ttl 20`;
   `xo-sugar-chroot stop`; then
   `ssh root@192.168.3.152 'test "$(uname -m)" = i586 && xo-sugar-chroot load' < output/xo1/images/rootfs.tar`;
   `xo-lock release apps`.

3. **X on the card**, under `xo-lock take systems "X driver fix" --ttl 30`: back up the card's two drivers to
   `/root/xorg-drivers-bindnow/`, install the new `geode_drv.so` and `fbdev_drv.so` into
   `/usr/lib/xorg/modules/drivers/` and the new `/usr/sbin/xo-sugar-chroot` (SSH pipe, identity check, sha256 both
   ends). `/etc/init.d/S40xorg restart`, wait 10 s. Report: `ps | grep Xorg`; from `/var/log/Xorg.0.log` the
   LoadModule/Loading lines, every `(EE)` line and the screen/resolution lines; `ls -l /tmp/.X11-unix/`; and a
   screenshot of the real screen: `ssh root@192.168.3.152 'xo-sugar-chroot run xwd -root -display :0 -silent' > x.xwd`
   (convert to PNG, commit it).
   If X doesn't start with geode, try **once** with fbdev: `/etc/X11/xorg.conf.d/10-fbdev.conf` containing
   `Section "Device"` / `Identifier "fb"` / `Driver "fbdev"` / `EndSection`, restart S40xorg, report the same. Keep
   whichever works; if neither does, remove the file, report, and skip step 5 (it needs X).
   `xo-lock release systems`.

4. **Benchmarks on every kernel, no Sugar** (tmux; about 30 min):
   `BENCH=1 tools/kernel-ab.sh 192.168.3.152 xo1 618d 6166f 73`
   Commit the report and raw files. In your status, give the `bench_*` rows next to stock (stock numbers are in
   the header of `tools/xo-bench.sh`).

5. **Sugar on the real screen, and its memory** (needs step 3): `xo-lock take apps "first Sugar" --ttl 30`, record
   `xo-lock bootid`, `xo-sugar-chroot start`. Screenshots at 60 s and 180 s (as in step 3). At 180 s, with Sugar
   idle: `ssh root@192.168.3.152 'SUGAR_IDLE=1 sh -s' < tools/xo-bench.sh`. Then `free`, the tail of
   `/mnt/xosugar/tmp/xo-sugar.log`, `xo-sugar-chroot stop`, bootid again (discard if it changed), `xo-lock release apps`.
   The SPEC target is `bench_mem_used_kb` at most 100 MB (stock: about 123 MB).

6. **Report:** `reports/bench-xo1-2026-12-06.md`: the step 4 table, the step 5 figures, and stock side by side,
   with your observations. Commit, push, set the status to `done`, run `tools/wait-for-instructions.sh 1`.

## reports/HERMES-STATUS.md format

```
Instruction: 1
State: working | blocked | done | idle
Updated: <UTC time>
Step: <the step you're on or just finished>

## Done (newest first)
- step N: one line + the commit / report it's in

## Blocked / problems
- ...

## Questions for the owner
- ...
```
