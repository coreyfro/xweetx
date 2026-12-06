# XWEETX

**XWEETX** (X11 Window Environment for Education on Traditional XOs, say "Zweetz") is a modern, Sugar-compatible
environment that keeps the OLPC XO-1 and XO-4 useful: Sugar 0.96 and its activities today, a native compiled Sugar
later (`docs/SPEC.md` section 8). One SD card boots both laptops; their own storage is never touched.

*XWEETX come from BEETX:* under the hood, **BEETX** (Boot Environment for Education on Traditional XOs) is the
Buildroot-based Linux this repository builds for the XOs. It's the developers' layer; kids and teachers only ever
see XWEETX.

A modern, performance-first Linux for the OLPC **XO-1** (i586 Geode) and **XO-4 Touch**
(ARMv7 MMP3): mainline 6.18 LTS kernel, musl + BusyBox userspace built with Buildroot,
Sugar 0.96.3 as the main interface, E16 as an alternative, and an NX thin client for
Raspberry Pi 5 robots. One SD card boots both machines.

* `docs/HERMES-START.md`: **start here** to get the build agent running
* `docs/SPEC.md`: architecture decisions, gaps, risks
* `docs/WORKPACKAGES.md`: tasks and acceptance criteria for the build agent
* `docs/M0-BOOT-TEST.md`: first hardware test (dual-boot script)

## Layout

```
board/common/packages.fragment   SHARED software selection (both XOs)
board/common/linux-common.fragment  shared kernel policy
board/xo1/, board/xo4/           hardware-only differences (+ XO-4 device tree)
board/common/rootfs-overlay/     zram, NetworkManager defaults
board/common/genimage-sd.cfg     4-partition dual-arch SD layout
boot/olpc.fth                    Open Firmware script: picks XO-1 or XO-4 path
configs/                         GENERATED defconfigs (scripts/mkdefconfig.sh)
patches/buildroot/               local Buildroot patches
scripts/                         generators and checkers (see below)
tools/                           recon + SSH helpers that run on stock XO OS
```

## Checks (run before every commit)

```sh
scripts/mkdefconfig.sh                      # regenerate configs/*_defconfig
scripts/check-parity.sh                     # board fragments = hardware only
scripts/check-brconfig.sh ../buildroot      # no option silently dropped
scripts/check-kconfig.sh ../linux x86 allnoconfig board/xo1/linux-base.fragment board/common/linux-common.fragment board/xo1/linux.fragment
scripts/check-kconfig.sh ../linux arm mmp2_defconfig board/common/linux-common.fragment board/xo4/linux.fragment
```

## Licence

GPL-2.0-or-later (see `COPYING`), the same licence as Sugar.
