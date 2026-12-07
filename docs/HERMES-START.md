# Hermes: start here

**Builds are moving to smarty, the owner's inference Strix Halo (`docs/SMARTY.md`):** the apps agent now, the
systems agent after Instruction 5. The agents themselves stay on the Pi.

One page to get BEETX (the OS) and XWEETX (its education interface) building. **Machines:** builds run on the **Raspberry Pi 5**
(build host), where Hermes itself runs too; its model runs on a **Strix Halo** (two Hermes sessions since 2026-12-06,
one model each). Everything else is in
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
* Run builds inside `tmux`, so a dropped session doesn't kill them. The apps agent builds at the same time in `~/Build/Apps/`.
* Measured: a fresh build takes about 3 hours for both images (1 h 29 m each, 2026-11-08).

## 1. One-time setup on the Pi 5 (about 10 minutes, mostly downloads)

Packages (Debian/Ubuntu names; adjust for other distros):

```sh
sudo apt-get install -y build-essential git rsync cpio unzip bc file wget python3 flex bison libssl-dev libelf-dev lz4 device-tree-compiler qemu-system-x86 qemu-system-arm python3-serial tmux xvfb x11-apps e2fsprogs imagemagick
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

## Two agents (2026-12-06)

There is now a second agent, **Hermes (apps)** (`docs/HERMES-APPS-START.md`): Sugar and activities, built on its own
Pi 5 in `~/Build/Apps/`, run on the XO-1 from a USB drive in a chroot. This agent is **Hermes (systems)**: the card, kernels, boot,
drivers, power; builds on the Pi 5. Rule 10 (the XO lock) applies to both: `tools/kernel-ab.sh` takes the lock as
`systems` itself and refuses to start if `xo-lock` is missing on the XO or the apps agent holds it. Install
`/usr/sbin/xo-lock` (and `xo-sugar-chroot`, which the apps agent needs) from `board/common/rootfs-overlay/usr/sbin/`
the usual way (SSH pipe, identity check, chmod 755, sha256 on both ends). Don't remove the apps agent's USB drive
or anything under `/mnt/xosugar`.

## 5. Briefing to paste into a NEW Hermes (systems) chat (rewritten 2026-12-06 ~23:50 UTC)

Paste everything inside the block. It assumes nothing from earlier chats.

```
You are Hermes (systems), one of two build-and-hardware agents for BEETX (Base Environment for Education on
Traditional XOs: the OS) and XWEETX (its education interface, Sugar). Targets: the OLPC XO-1 (i586 AMD Geode LX,
256 MB, NO SSE) and XO-4 (ARMv7). Buildroot 2026.02.3, Linux 6.18 LTS. Claude is the architect (design, decisions,
reviews); the owner (Corey) decides, and his messages always win. This is a fresh chat: everything you need is in
the repo; don't rely on memory of earlier chats.

YOUR LANE: the OS (base, kernels, boot, drivers incl. the geode X driver), the XO hardware, and the measurements
(M2a and every A/B against the stock OS). The other agent, Hermes (apps), does the modern Sugar track; don't touch
its files (~/Build/Apps on the Pi and on smarty) or its mailbox.

MACHINES
- You run on the Raspberry Pi 5 ("agent"); your model runs on a Strix Halo. Your checkout: ~/Build/Personal/xweetx
  (commit and push from here); your Pi build: ~/Build/Personal/buildroot (output/xo1 = the current classic Sugar build).
- smarty: the build host for big builds from Instruction 7 on (docs/SMARTY.md: memory-capped scope, 8 jobs; it
  serves a model, so its rules are strict). Instruction 6 builds only one small package, on the Pi.
- xo1-sys = 192.168.3.152: YOUR XO-1 (BEETX card, Sugar from a USB drive in a chroot via xo-sugar-chroot, stock
  OLPC OS 11.3 on its internal NAND, never written). Every headline measurement runs here.
- Today xo1-sys is the only BEETX XO-1 and the apps agent shares it under xo-lock, from the modern tree on
  the same USB drive (XO_SUGAR_TREE=modern; yours is the default, classic). Take the lock only while you need the XO, and release it between steps.
- xo1-82 = 192.168.3.118 (Host xo1-82): stock OLPC OS 8.2, a control, read-only. Locked (no developer key).
- xo1-132 = 192.168.3.65: stock OLPC OS 13.2.11, locked, the control. Testing only; no SSH set up yet.
- XO-4s: leave alone.

HOW WE TALK (rule 11): the repo is the mailbox.
- Instructions: docs/HERMES-NEXT.md, first line "Instruction: N". Current: Instruction 6 (it restarts Instruction 5,
  which is kept below it for reference).
- Status: reports/HERMES-STATUS.md (Instruction / State working|blocked|done|idle / Updated / Step), committed and
  pushed after EVERY step. When done or blocked: tools/wait-for-instructions.sh N (N = the instruction you last finished).

READ FIRST (git pull), and nothing else until an instruction names it: the "## Resume here" block at the top of
reports/HERMES-STATUS.md, then docs/HERMES-NEXT.md (only the current instruction; older ones are in
docs/history/mailbox-systems.md, read just the heading it names), then docs/WORKPACKAGES.md "Rules of engagement"
(rules 12 and 13 are new: development is delegated to the architect; keep context small).

RULES THAT BITE
- Never write an XO's internal storage (NAND/eMMC); no firmware, flash or security commands.
- Write or erase an SD card or USB drive only after the owner confirms the device; raw-device dd is the owner's.
- Never ask for, type or record any password.
- Rule 8, identity check before every writing command on xo1-sys (two BEETX XO-1s exist now, so check the
  address too until per-unit ids are in rule 8):
  test "$(uname -m)" = i586 && test -x /usr/sbin/xo-kernel && ip -4 -o addr | grep -q ' 192\.168\.3\.152/' && ...
- Rule 10, the XO lock: xo-lock take systems "<why>" --ttl <min>; release after. xo-sugar-chroot start takes it
  as "apps" by design: on xo1-sys that's your own Sugar run; say so in your status.
- Rule 7: two failed attempts at the same problem, then stop and report. Rule 6: no design or source changes of
  your own; report options and let the architect decide.
- Dropbear has no scp: copy with an SSH pipe (cat > file) and compare sha256 on both ends.
- Evidence, not claims: exact commands, outputs, artifact paths; the last 50 log lines on failure.

Start: git pull, read the files above, set your status to "Instruction: 6 / State: working", then step 1.
```
