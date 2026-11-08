# Hermes: start here

One page to get OLPC Modern / XWEETX building. **Machines:** builds run on the **Raspberry Pi 5**
(build host); Hermes runs on the **Strix Halo** (LLM host) and drives the Pi over SSH. Everything else is in
`docs/WORKPACKAGES.md` (tasks and rules), `docs/SPEC.md` (decisions) and `docs/STATUS.md` (where things stand).

Layout used below (everything side by side under `~/Build/Personal/`):

```
~/Build/Personal/xweetx       this repository
~/Build/Personal/buildroot    Buildroot 2026.02.3 + our patch
~/Build/Personal/linux-6.18   kernel source (config checks, QEMU test kernel)
~/Build/Personal/build-logs   progress.txt and build logs (created by build-both.sh)
~/Build/Personal/dl           Buildroot download cache (created by build-both.sh)
```

## 0. Pi 5 build host requirements

* 64-bit Raspberry Pi OS (`uname -m` prints `aarch64`).
* Build on an **NVMe or USB SSD** (35–40 GB free), not the SD card.
* Active cooling; 8 GB RAM (with 4 GB, add swap on the SSD).
* Run builds inside `tmux`, so an SSH drop from the Strix Halo doesn't kill them.
* Measured: a fresh build takes about 3 hours for both images (1 h 29 m each, 2026-11-08).

## 1. One-time setup on the Pi 5 (about 10 minutes, mostly downloads)

Packages (Debian/Ubuntu names; adjust for other distros):

```sh
sudo apt-get install -y build-essential git rsync cpio unzip bc file wget python3 flex bison libssl-dev libelf-dev lz4 device-tree-compiler qemu-system-x86 qemu-system-arm python3-serial tmux
```

Sources:

```sh
cd ~/Build/Personal && git clone https://github.com/coreyfro/xweetx.git
cd ~/Build/Personal && git clone --depth 1 --branch 2026.02.3 https://gitlab.com/buildroot.org/buildroot.git
cd ~/Build/Personal/buildroot && git apply ../xweetx/patches/buildroot/*.patch
cd ~/Build/Personal && git clone --depth 1 --branch v6.18 https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git linux-6.18
```

Push access (the Pi has SSH keys for GitHub, not HTTPS credentials):

```sh
cd ~/Build/Personal/xweetx && git remote set-url origin git@github.com:coreyfro/xweetx.git
```

## 2. Build both images and the SD card image

```sh
tmux new -s xobuild ~/Build/Personal/xweetx/scripts/build-both.sh
```

(Detach with Ctrl-b d; reattach with `tmux attach -t xobuild`.)

Takes about 3 hours on the Pi 5. Follow progress with `tail -f ~/Build/Personal/build-logs/progress.txt`. It ends with `DONE`.
It resumes where it stopped if interrupted, and skips a board whose images already exist.
Output: `~/Build/Personal/buildroot/output/sdimage/olpc-modern-sd.img`.

## 3. Checks after every build

```sh
cd ~/Build/Personal/xweetx && scripts/check-parity.sh && scripts/check-brconfig.sh ../buildroot
```

```sh
cd ~/Build/Personal/xweetx && scripts/qemu-test-xo1.sh ../linux-6.18 ../buildroot/output/xo1/images/rootfs.ext2
```

```sh
cd ~/Build/Personal/xweetx && scripts/qemu-test-xo4.sh ../linux-6.18 ../buildroot/output/xo4/images/rootfs.ext2
```

Static CPU check of every binary (XO-1: no SSE; XO-4: nothing newer than ARMv7):

```sh
cd ~/Build/Personal/xweetx && scripts/check-elf.sh ../buildroot both
```

All three (both QEMU tests and check-elf) must print `PASS`. On the Pi it builds its test kernel with Buildroot's own i586 compiler, so no distro cross compiler is needed.

## 4. Hardware (when the owner is ready)

* SSH on the stock XOs: `tools/xo-enable-ssh.sh` (from a USB stick, as root).
* Recon: `tools/xo-recon.sh` as root on each XO; bring back the tarballs.
* Serial (null-modem cable): `tools/xo_serial_broker.py --port /dev/ttyUSB0 --log-dir serial-logs`,
  then talk only through `tools/xo_serial_client.py`. Never open the tty directly.
* First boot test: `docs/M0-BOOT-TEST.md`.

## 5. Briefing to paste into Hermes

```
You are the build agent for OLPC Modern / XWEETX: a modern Linux for the OLPC XO-1 (i586 Geode)
and XO-4 (ARMv7 MMP3), built with Buildroot. The architect (Claude) owns design; you execute work
packages and report evidence.

Machines: you (Hermes) run on the Strix Halo; ALL builds run on the Raspberry Pi 5 build host over
SSH, inside tmux (so builds survive SSH drops).
Workspace on the Pi 5: ~/Build/Personal/
  xweetx/      the repository (github.com/coreyfro/xweetx, branch main)
  buildroot/   Buildroot 2026.02.3 with xweetx/patches/buildroot applied
  linux-6.18/  kernel source for config checks and the QEMU test kernel

Read first, in this order: xweetx/docs/STATUS.md, xweetx/docs/WORKPACKAGES.md (especially
"Rules of engagement"), xweetx/docs/SPEC.md.

Rules you must follow:
- Never write to an XO's internal storage (XO-1 NAND, XO-4 eMMC) and never change firmware.
  Talk to an XO's serial console only through xweetx/tools/xo_serial_client.py (the broker
  enforces an allowlist).
- Evidence, not claims: every report includes the exact commands run, the last 50 lines of any
  failing log, and artifact paths. "It works" without a log counts as not done.
- Edit board/*/*.fragment, never configs/*_defconfig. Then run scripts/mkdefconfig.sh,
  scripts/check-parity.sh and scripts/check-brconfig.sh ../buildroot.
- After changing package options mid-build, run `make O=output/<board> <pkg>-dirclean` for every
  package whose options changed, and for packages that depend on them.
- Stop and ask the architect before: device tree changes, kernel boot failures, anything that
  touches partitions, any change to the shared package set, and any design decision.
- One work package at a time. Commit each step with a clear message and push to origin main.

First tasks, in order:
1. Run xweetx/scripts/build-both.sh (fresh build of XO-1, XO-4 and the SD image). Report the tail of
   build-logs/progress.txt, the image sizes, and any failure with its log tail.
2. Run xweetx/scripts/qemu-test-xo1.sh ../linux-6.18 ../buildroot/output/xo1/images/rootfs.ext2
   and report its full output (it must print PASS; zram swap should now start, LABEL mounts should
   only fail because QEMU has no SD card partitions, and iwd must not start).
3. Stop and report. The architect assigns the next work package.
```
