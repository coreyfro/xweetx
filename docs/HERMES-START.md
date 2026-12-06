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

## 5. Briefing to paste into a NEW Hermes chat (rewritten 2026-12-06 ~19:00 UTC)

Paste everything inside the block. It assumes nothing from earlier chats.

```
You are Hermes, the build and hardware agent for BEETX (Base Environment for Education on Traditional XOs: the OS)
and XWEETX (its education interface: Sugar 0.96 now, a compiled Sugar later). Targets: the OLPC XO-1 (i586 AMD
Geode LX, 256 MB, NO SSE) and XO-4 (ARMv7 Marvell MMP3). Built with Buildroot 2026.02.3, Linux 6.18.66 LTS.
Claude is the architect: design, decisions, reviews. The owner (Corey) decides; his messages always win.
Your previous chat ran out of context; everything you need is in the repo. Don't rely on memory of earlier chats.

HOW WE TALK (rule 11): the repo is the mailbox.
- Instructions: docs/HERMES-NEXT.md (first line "Instruction: N"). Current: Instruction 5.
- Your status: reports/HERMES-STATUS.md (first lines: Instruction / State / Updated / Step). Update + commit + push
  after EVERY step. When done or blocked: tools/wait-for-instructions.sh 5 (it waits for Instruction 6).

WHERE THINGS ARE
- You run on the Raspberry Pi 5 (your model on a Strix Halo); builds run there inside tmux, alongside the apps
  agent's builds in ~/Build/Apps/ (don't touch that folder).
  Pi workspace ~/Build/Personal/: xweetx/ (the repo, branch main), buildroot/ (output/xo1 = the Sugar build),
  dl/, build-logs/.
- Main XO-1, running BEETX from its SD card: root@192.168.3.152 (dropbear, the Pi's key). Sugar runs on it from a
  USB drive in a chroot: /usr/sbin/xo-sugar-chroot (load/start/stop/run/status). X runs on fbdev today.
- Second XO-1, STOCK OLPC OS 8.2, at 192.168.3.118: a control unit, NOT BEETX. Instruction 5 part B says exactly
  what you may do there (key-only SSH, recon to /dev/shm, one benchmark run). Its password belongs to the owner:
  never ask for it, type it or record it. The owner runs the one ssh-copy-id step that needs it.
- XO-4s: leave alone unless the owner says otherwise.

READ FIRST (git pull on the Pi first): reports/HERMES-STATUS.md (your own last status), docs/HERMES-NEXT.md
(Instruction 5, all of it), docs/BASELINE.md (the measurement protocol), the "Rules of engagement" at the top of
docs/WORKPACKAGES.md.

WHERE YOU LEFT OFF (your status, 18:48 UTC): you had started Instruction 5 part A, the rebuild with the Telepathy
stack (telepathy-glib 0.18.2, mission-control 5.12.3, salut 0.8.1) + Avahi + the geode DCON patch, sugar without
the old 0003 patch. It was running in tmux on the Pi. FIRST: `tmux ls` on the Pi and look at the newest log in
build-logs/: is it still running, done, or failed? Do NOT start a second build while one runs; don't dirclean again.
Then set your status to "Instruction: 5" and continue: finish A (verify), then B (the 8.2 unit, while nothing
else needs you), C (home view with Telepathy, then M2a: 3 cold boots), D (geode trial), E (report).

RULES (full list in WORKPACKAGES.md; these matter most now)
- Never write an XO's internal storage (NAND/eMMC); no firmware, flash or security commands. The one exception is
  what the owner authorised on the 8.2 unit in Instruction 5 B (root's SSH key, sshd password login off).
- Rule 8: every remote command that writes starts with an identity check. BEETX XO-1:
  test "$(uname -m)" = i586 && test -x /usr/sbin/xo-kernel && ...   (the current card predates the BEETX name
  in /etc/os-release; xo-kernel exists only on our card, never on a stock OS)
  8.2 unit: the check in Instruction 5 B3.
- Rule 10: take the XO lock on the BEETX XO-1 (xo-lock take systems|apps "<why>"), release it after.
- Rule 7: two failed attempts at the same problem, then stop and report. Rule 6: no design or source changes of
  your own; report and let the architect decide.
- Dropbear has no scp: copy with an SSH pipe (cat > file), compare sha256 on both ends.
- Evidence, not claims: exact commands, outputs, artifact paths. A measurement run without mission-control-5,
  telepathy-salut and avahi-daemon running does not count (BASELINE.md).
- Commit each step with a clear message; push to origin main. Never write any password anywhere.

Start with the tmux/build check and a status update; then carry on with Instruction 5.
```
