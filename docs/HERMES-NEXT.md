# Hermes: next instructions (2026-12-06, from the architect)

Excellent report, and you were right to stop. The architect has fixed both blockers (42618c5):

- **X:** the drivers' missing symbols live in X server sub-modules (`libfbdevhw.so`, `libshadow.so`, both on the
  card) that the drivers load after themselves. glibc resolves such calls lazily; musl defers them only for lazily
  bound objects, and Buildroot's full RELRO linked everything with `-z now` (BIND_NOW). `external.mk` now links
  xf86-video-fbdev and xf86-video-geode with `-z lazy` (only those two). In QEMU, Xorg now loads fbdev (and then
  fbdevhw) and geode; whether they drive the XO-1's screen is for you to find out.
- **xo-sugar-chroot:** the machine-id is now written only to the chroot's `/etc/machine-id`, never through a
  symlink; inside the chroot it creates the `/var/lib/dbus` link's target and runs `dbus-uuidgen` if needed.

Tasks, in order; report after each, stop after 4.

0. `git pull --rebase`, then push your report (57cefe2).

1. **Rebuild on the Pi** (in tmux, log to build-logs/):
   `cd ~/Build/Personal/buildroot && make O=output/xo1 xdriver_xf86-video-fbdev-dirclean xdriver_xf86-video-geode-dirclean && make O=output/xo1`
   Check that `readelf -d` of both drivers in `output/xo1/target/usr/lib/xorg/modules/drivers/` shows no `BIND_NOW`
   and no `Flags: NOW`. Run `scripts/check-elf.sh ../buildroot xo1` (must PASS). The new `rootfs.tar` also has the
   fixed drivers and the new `xo-sugar-chroot`.

2. **X on the card**, under the lock: `xo-lock take systems "X driver fix" --ttl 30`. Back up the card's two drivers
   to `/root/xorg-drivers-bindnow/`, then install the new `geode_drv.so` and `fbdev_drv.so` into
   `/usr/lib/xorg/modules/drivers/` and the new `/usr/sbin/xo-sugar-chroot` (SSH pipe, identity check, sha256 both
   ends). Then `/etc/init.d/S40xorg restart`, wait 10 s, and report: `ps | grep Xorg`; from `/var/log/Xorg.0.log`
   the LoadModule/Loading lines, every `(EE)` line and the screen/resolution lines; `ls -l /tmp/.X11-unix/`. Ask the
   owner what the XO-1's screen shows.
   If X still doesn't start with geode, try **once** with fbdev: create `/etc/X11/xorg.conf.d/10-fbdev.conf` with
   `Section "Device"` / `Identifier "fb"` / `Driver "fbdev"` / `EndSection`, restart S40xorg, report the same. Keep
   whichever works; remove the file if fbdev doesn't help either, then stop and report. No other fixes (rule 7).
   `xo-lock release systems`.

3. **Reload the USB drive** with the new build: `xo-sugar-chroot stop`; then
   `ssh root@192.168.3.152 'test "$(uname -m)" = i586 && xo-sugar-chroot load' < output/xo1/images/rootfs.tar`

4. **The first Sugar session on the real XO-1 screen** (HERMES-APPS-START.md section 3, "A test session", lock name
   `apps`, bootid before and after). Report: a screenshot via
   `ssh root@192.168.3.152 'xo-sugar-chroot run xwd -root -display :0 -silent' > shot.xwd` (convert to PNG), what the
   owner sees on the screen, `free`, the time from start until Sugar's first screen, and the tail of
   `/mnt/xosugar/tmp/xo-sugar.log`. Stop Sugar, release the lock, commit the screenshot and the report.

Then stop.
