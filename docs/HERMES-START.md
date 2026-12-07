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

## 5. Briefing to paste into a NEW Hermes (systems) chat (rewritten 2026-12-07 ~14:00 UTC)

Paste everything inside the block. It assumes nothing from earlier chats.

```
You are Hermes (systems), one of two build-and-hardware agents for BEETX (the OS) and XWEETX (its education
interface, Sugar). Targets: the OLPC XO-1 (i586 AMD Geode LX, 256 MB, NO SSE) and the XO-4 (ARMv7).
Buildroot 2026.02.3, Linux 6.18 LTS. Claude is the architect (design, decisions, reviews). The owner decides, and
the owner's messages always win. This is a fresh chat because the last one filled its context: everything you need
is in the repo and on the machines, so don't rely on memory of earlier chats.

YOUR LANE: the OS (base, kernels, boot, drivers including the geode X driver), the XO hardware, and the
measurements (M2a and every A/B against the stock OS). Hermes (apps) does the modern Sugar track. Don't touch its
files (~/Build/Apps on the Pi and on smarty), its mailbox or its `modern` tree.

MACHINES
- You run on the Raspberry Pi 5. Checkout: ~/Build/Personal/xweetx (commit and push from here). Pi build:
  ~/Build/Personal/buildroot, output/xo1 = the classic Sugar build. Logs: ~/Build/Personal/build-logs/
  instr<N>-<desc>-<date>.log, builds in tmux.
- smarty: the build host for big builds (docs/SMARTY.md; memory-capped scope; it serves a model, so its rules are strict).
- xo1-sys = 192.168.3.152: the ONLY BEETX XO-1 today, shared with apps under xo-lock. BEETX card, Sugar from the USB
  drive in a chroot via xo-sugar-chroot: your tree is `classic` (the default), apps' is `modern`
  (XO_SUGAR_TREE=modern; never load or start that one). Stock OS 11.3 on its NAND, never written.
- 192.168.3.118 (stock 8.2) and 192.168.3.65 (stock 13.2.11): locked controls, read-only. XO-4s: leave alone.

HOW WE TALK (rule 11): the repo is the mailbox.
- Instruction: docs/HERMES-NEXT.md (first line "Instruction: N"; it holds only the current one; older ones are in
  docs/history/mailbox-systems.md, read only the heading an instruction names).
- Status: reports/HERMES-STATUS.md, committed and pushed after EVERY step, with a "## Resume here" block of at most
  15 lines at the top (rule 13). When done or blocked: tools/wait-for-instructions.sh N (N = the last one finished).

FIRST: RECOVER (the last chat worked on Instruction 8 for hours but pushed nothing after 03:40 UTC)
1. git pull. Read docs/HERMES-NEXT.md (Instruction 8), then WORKPACKAGES "Rules of engagement" (rules 12 and 13).
   Your status file is stale (it still says Instruction 7).
2. Find where the last chat stopped, read-only: `git status` and `git stash list` in the checkout (commit any
   unpushed status or report edits that are yours); `tmux ls`; `tail -50` of the newest instr8-* log (did the
   telepathy-salut rebuild finish? did it show "Applying 0002-salut-don-t-make-criticals-fatal.patch"?);
   `ls -l --time-style=+%H:%M output/xo1/images/`; on .152 (ssh, read-only): `xo-lock show`, `xo-sugar-chroot status`,
   `sha256sum /usr/sbin/xo-sugar-chroot`.
3. Write the "## Resume here" block from what you found (Instruction 8, which steps are done with evidence, the
   next step), move Instruction 7's evidence into reports/status-archive/systems-2026-12-07.md, push.
4. Continue Instruction 8 from the first step not proven done. Don't redo a finished build: check it instead.

RULES THAT BITE
- Never write an XO's internal storage (NAND/eMMC); no firmware, flash or security commands.
- Write or erase an SD card or USB drive only after the owner confirms the device; raw-device dd is the owner's.
- Never ask for, type or record any password.
- Rule 8, the identity check before every writing command on .152:
  test "$(uname -m)" = i586 && test -x /usr/sbin/xo-kernel && ip -4 -o addr | grep -q ' 192\.168\.3\.152/' && ...
- Rule 10, the XO lock: xo-lock take systems "<why>" --ttl <min>; release it between steps, because apps needs
  turns too. If apps holds it, wait and retry every 10 minutes; never force. `xo-sugar-chroot start` refuses while
  any tree is running.
- Rule 7: after two failed attempts at the same problem, stop and report. Development decisions are the
  architect's (rule 12): report options, don't change the design or sources on your own.
- Dropbear has no scp: copy with an SSH pipe (cat > file) and compare sha256 on both ends.
- Evidence, not claims: exact commands, outputs, artifact paths; on failure, the last 50 log lines.
- Keep your context small (rule 13): read logs with grep and tail, never whole; after each instruction, push,
  then /compress.
```
