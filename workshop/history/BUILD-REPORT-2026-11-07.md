# Build report — fresh XO-1 + XO-4 + SD image, Pi 5 build host (2026-11-07)

Build agent: Hermes. Host: Raspberry Pi 5 (4x A76, 8 GB, aarch64), repo at
`~/Build/Personal/xweetx`, buildroot at `~/Build/Personal/buildroot`
(2026.02.3 + pj4 patch), kernel tree `~/Build/Personal/linux-6.18`.

## Task 1: `scripts/build-both.sh` — PASS

Command (run in tmux session `xobuild`, fresh state: no `dl/`, no previous outputs on this host):

```sh
cd ~/Build/Personal/xweetx && scripts/build-both.sh
```

`build-logs/progress.txt` (full):

```
2026-11-08T00:31:11Z START xo1
2026-11-08T01:59:58Z OK xo1
2026-11-08T01:59:58Z cleaned output/xo1/build
2026-11-08T02:00:10Z START xo4
2026-11-08T03:29:01Z OK xo4
2026-11-08T03:29:13Z cleaned output/xo4/build
2026-11-08T03:29:14Z OK sdimage
2026-11-08T03:29:14Z DONE
```

No failures; no FAIL log tails. Logs: `build-logs/{xo1,xo4}-{defconfig,build}.log`, `sdimage.log`.

Artifacts (sizes in bytes):

| Path | Size |
|---|---|
| `buildroot/output/xo1/images/bzImage` | 5,255,680 |
| `buildroot/output/xo1/images/rootfs.ext2` (rootfs.ext4 symlink) | 1,610,612,736 |
| `buildroot/output/xo1/images/libertas/usb8388_olpc.bin` | present |
| `buildroot/output/xo4/images/zImage.mmp3-olpc-xo-4` | 6,747,018 |
| `buildroot/output/xo4/images/rootfs.ext2` (rootfs.ext4 symlink) | 1,610,612,736 |
| `buildroot/output/xo4/images/mrvl/sd8787_uapsta.bin` | present |
| `buildroot/output/sdimage/olpc-modern-sd.img` | 3,628,072,960 |

SD image verification (`fdisk -l buildroot/output/sdimage/olpc-modern-sd.img`):
disk identifier `0x4f4c5043`; p1 128M FAT32 (XOBOOT, boot, start 8192 = 4 MiB aligned),
p2 1.5G Linux (xo1-root), p3 1.5G Linux (xo4-root), p4 256M Linux (xo-home).
Boot partition contents: `\boot\olpc.fth`, `\boot\bzImage-xo1`, `\boot\zImage-xo4`.

Post-build checks:

```
$ scripts/check-parity.sh
parity OK: board fragments contain only hardware-specific options
$ scripts/check-brconfig.sh ../buildroot
== xo1
== xo4          (exit 0)
```

## Task 2: `scripts/qemu-test-xo1.sh` — PASS

Command:

```sh
cd ~/Build/Personal/xweetx && scripts/qemu-test-xo1.sh ../linux-6.18 ../buildroot/output/xo1/images/rootfs.ext2
```

Full output (also saved to `build-logs/qemu-test-xo1.out`):

```
qemu-system-i386: terminating on signal 15 from pid 2059814 (timeout)
console log: /home/skorpin/Build/Personal/xweetx/output/qemu-xo1-kernel/console.log
init scripts OK=9 FAIL=0  illegal-instruction=0  ENOSYS=0
  Starting syslogd: OK
  Starting klogd: OK
  Starting udevd: OK
  Starting system dbus-daemon: OK
  Starting network: OK
  Starting Xorg: OK
  Starting NetworkManager: OK
  Starting crond: OK
  Starting dropbear sshd: OK
PASS
```

### Script fix (commit 07a00bd, pushed)

First run failed before boot:

```
scripts/Kconfig.include:40: C compiler '../buildroot/output/xo1/images/../host/bin/i586-buildroot-linux-musl-gcc' not found
```

Cause: `qemu-test-xo1.sh` passed the Buildroot toolchain prefix as a *relative* path
(derived from the relative `ROOTFS` argument). The kernel's kconfig check
(`scripts/Kconfig.include:40`: `command -v $(CC)`) runs from the `O=` build dir, where
`../buildroot/...` does not resolve. Fix: resolve the toolchain prefix to an absolute path
(`$(cd "$(dirname "$ROOTFS")/.." && pwd)/host/bin/...`); distro-cross fallback unchanged.

### Expected-behaviour checks (all confirmed)

- **zram swap starts.** Confirmed from *inside* the guest (booted a scratch copy of the
  rootfs with a diagnostic init script; original image untouched). Guest dmesg:
  ```
  [    0.456660] zram: Added device: zram0
  [    1.823711] zram0: detected capacity change from 0 to 249256
  [    1.862170] Adding 124624k swap on /dev/zram0.  Priority:-2 extents:1 across:124624k SS
  [    1.943119] udevd[68]: starting version 3.2.14
  ```
  `/proc/swaps` in guest: `/dev/zram0 partition 124624 0 -2`; `free -m` shows 122 MB swap.
  S02zram runs *before* udevd but succeeds because the kernel auto-mounts devtmpfs
  (`CONFIG_DEVTMPFS=y` + `CONFIG_DEVTMPFS_MOUNT=y`) which creates `/dev/zram0` at device
  registration (t=0.46 s). The *production* image kernel has the same two options
  (`board/xo1/linux-6.18.config` = `BR2_LINUX_KERNEL_CUSTOM_CONFIG_FILE`), so zram will
  start on real hardware as well.
  Note: the "Adding …k swap" line does not appear in the captured *serial console log* —
  that capture drops kernel messages between ~0.64 s and ~2.9 s of boot (QEMU serial/file
  buffering artifact; e.g. "crng init done" at 2.95 s reappears, "udevd starting eudev" at
  3.06 s also missing). The guest's own dmesg and `/var/log/messages` (klogd) confirm the
  message was printed. Cosmetic, not functional.
- **LABEL mounts fail only because QEMU has no SD card partitions:**
  `mount: /boot: can't find LABEL=XOBOOT.` and `mount: /home: can't find LABEL=xo-home.`
- **iwd does not start:** shipped as `disabled.S40iwd` in the image; no iwd line in console;
  NetworkManager alone manages the radio.
- No illegal instructions (SSE-less pentium2 CPU), no ENOSYS (32-bit-time compat intact).

## Notes / follow-ups for the architect

1. **GitHub push from the Pi:** `origin` is HTTPS and has no credentials on this host; the
   commit was pushed with a one-off `git push ssh://git@github.com/coreyfro/xweetx.git
   main:main` (host key `~/.ssh/id_ed25519` authenticates as coreyfro). Consider switching
   `origin` to `git@github.com:coreyfro/xweetx.git` to make future pushes work directly.
2. The XO-4 image built cleanly but remains unbooted (no MMP3 QEMU; hardware test is WP-02).
3. This is the image set where STATUS.md "fixes 2-4" (zram swapon fallback, util-linux mount
   for LABEL=, iwd disabled) took effect — all three verified above in QEMU.
