# Build report 2026-11-09: kernel audit fixes rebuild (XO-1, XO-4, SD image)

Trigger: architect's kernel audit against the real XOs landed as
`36ca40f`/`855af87` (pulled to `855af87`). Changes: XO-4 fixed regulators
(the boot-breaker from WP-HW1), atkbd/psmouse-Sentelic, GPIO keys/LEDs, real
DTS values from the recon; pegasus + 3 common cheap USB-Ethernet adapter
drivers for both XOs (the XO-1's adapter is a SMC2208).

## Procedure

1. `git pull --rebase origin main` → `855af87`
2. `make BR2_EXTERNAL=... O=output/xo1 linux-reconfigure` and the same for xo4
   (logs: `build-logs/xo1-reconfigure.log`, `build-logs/xo4-reconfigure.log`,
   host `~/Build/Personal/build-logs/`) — reconfigure rebuilt and installed
   both kernels:
   - `output/xo1/images/bzImage` — 2026-11-09 08:15 UTC, 5,280,256 B
   - `output/xo4/images/zImage.mmp3-olpc-xo-4` — 2026-11-09 09:12 UTC, 6,854,372 B
3. Archived `progress.txt` → `progress-2026-11-09a.txt` (resume-safe logic in
   `build-both.sh` skips boards with an `OK` line; both boards had to rebuild).
4. `scripts/build-both.sh` in tmux (`xobuild`).

## Kernel config verification (audit fixes present)

From `output/<board>/build/linux-6.18.60/.config`:

| option | xo1 | xo4 |
|---|---|---|
| `CONFIG_USB_PEGASUS=y` | yes | yes |
| `CONFIG_USB_RTL8150=y` | yes | yes |
| `CONFIG_USB_NET_SMSC95XX=y` | yes | yes |
| `CONFIG_USB_NET_DM9601=y` | yes | yes |
| `CONFIG_KEYBOARD_ATKBD=y` | yes | yes |
| `CONFIG_MOUSE_PS2=y` | yes | yes |
| `CONFIG_MOUSE_PS2_SYNAPTICS=y` | yes | yes |
| `CONFIG_REGULATOR_FIXED_VOLTAGE=y` | no (correct — no fixed regs in XO-1 DTS) | yes |

## Build result

`progress.txt` (2026-11-09):

```
09:22:04Z START xo1
10:08:37Z OK xo1        (46 m)
10:08:37Z cleaned output/xo1/build
10:08:37Z START xo4
10:57:21Z OK xo4        (49 m)
10:57:35Z cleaned output/xo4/build
10:57:36Z OK sdimage
10:57:36Z DONE
```

**PASS** — no failures.

## Checks (per work package)

`scripts/check-elf.sh ../buildroot both`:

```
xo1: scanned 364 ELF files; SSE problems: 0; half-float imports: 0
xo4: scanned 359 ELF files; newer-than-ARMv7: 0
PASS
```

`scripts/qemu-test-xo1.sh ../linux-6.18 ../buildroot/output/xo1/images/rootfs.ext2`:

```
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

`scripts/qemu-test-xo4.sh ../linux-6.18 ../buildroot/output/xo4/images/rootfs.ext2`:

```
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

(One benign kconfig warning from the QEMU xo4 test kernel:
`arch/arm/configs/mmp2_defconfig:57:warning: override: reassigning to symbol EXT4_FS` —
pre-existing, unrelated to the board kernel.)

## Artifacts

- `~/Build/Personal/buildroot/output/xo1/images/{bzImage,rootfs.ext2,modules-6.18.60-olpcmodern.tgz}`
- `~/Build/Personal/buildroot/output/xo4/images/{zImage.mmp3-olpc-xo-4,rootfs.ext2,modules-6.18.60-olpcmodern.tgz}`
- **`~/Build/Personal/buildroot/output/sdimage/olpc-modern-sd.img` — 3,628,072,960 B,
  2026-11-09 10:57 UTC — the M0/M1 flash source (regenerated with the kernel fixes).**
