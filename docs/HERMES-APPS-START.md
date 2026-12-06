# Hermes (apps): start here

The second agent. Everything a user sees on top of the OS: the Sugar shell, activities, later the E16 desktop.
**Since 2026-12-06 its first job is the modern Sugar track** (Python 3, GTK3 without OpenGL, Sugar 0.122+: WP-18,
milestone M2b; SPEC section 1); classic Sugar 0.96 is frozen (kept building, no new work). Its mailbox is
`docs/HERMES-NEXT-apps.md` (in) and `reports/HERMES-STATUS-apps.md` (out); rule 11 applies as for the systems agent.
**Since 2026-12-06 ~23:20 UTC builds run on smarty (`docs/SMARTY.md`); the setup below describes the Pi era.**
Both Hermes sessions run **on the Raspberry Pi 5**, each with its own model ("brain") on one of the owner's Strix
Halos (corrected 2026-12-06: earlier versions of this page had the apps agent building on a Strix Halo). So both
build on the Pi: the apps agent in **its own workspace, `~/Build/Apps/`**, sharing the download cache
(`export BR2_DL_DIR=~/Build/Personal/dl`; Buildroot locks each package's download, so sharing is safe). **Both agents
build at the same time** (owner, 2026-12-06: keep both busy; Linux shares the CPU); if a compile is killed (`Killed` or `signal 9` in the log: the Pi ran out of memory), rerun that build with `BR2_JLEVEL=2` and say so in your status. It runs its
builds on the real XO-1 **from a USB drive, in a chroot**, on the XO-1's own kernel and X server. The card is never
rewritten for app work.

| | systems agent (`HERMES-START.md`) | apps agent (this page) |
|---|---|---|
| runs and builds on | Raspberry Pi 5, `~/Build/Personal/` | Raspberry Pi 5, `~/Build/Apps/` (model on the other Strix Halo) |
| owns | kernels, boot, drivers, Wi-Fi, power, one build (WP-17), XO-4 bring-up, M2a measurements (WP-11, WP-08, WP-HW*) | modern Sugar (WP-18), classic Sugar kept building (WP-07), activities, Rust pilot (WP-16), E16 session (WP-10, WP-12, WP-13) |
| mailbox | `docs/HERMES-NEXT.md`, `reports/HERMES-STATUS.md` | `docs/HERMES-NEXT-apps.md`, `reports/HERMES-STATUS-apps.md` |
| XO-1 | the main unit (192.168.3.152): card, test kernels, reboots, headline measurements | **its own XO-1** (the owner assigns it): its USB drive (`xo-sugar-chroot`), never a card or kernels |
| lock name | `systems` | `apps` |

## 1. Setup on the Pi 5 (once)

The Pi already has every package the systems agent needs (`docs/HERMES-START.md` section 1). Check the space first:
`df -h ~/Build` needs **30 GB free or more** for your workspace; if not, stop and ask the owner.

```sh
mkdir -p ~/Build/Apps && cd ~/Build/Apps && git clone git@github.com:coreyfro/xweetx.git
```

```sh
cd ~/Build/Apps && git clone --depth 1 --branch 2026.02.3 https://gitlab.com/buildroot.org/buildroot.git && cd buildroot && git apply ../xweetx/patches/buildroot/*.patch
```

```sh
cd ~/Build/Apps && git clone --depth 1 --branch v6.18 https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git linux-6.18
```

## 2. The XO-1 build with Sugar (local config only; the repo's defconfig stays Sugar-free for now)

```sh
cd ~/Build/Apps/buildroot && make BR2_EXTERNAL=../xweetx O=output/xo1 xo1_defconfig
```

```sh
cd ~/Build/Apps/buildroot && printf 'BR2_PACKAGE_SUGAR=y\nBR2_TARGET_ROOTFS_TAR=y\nBR2_PACKAGE_XAPP_XWD=y\n' >> output/xo1/.config && make O=output/xo1 olddefconfig
```

```sh
cd ~/Build/Apps/buildroot && tmux new -s apps "make O=output/xo1 2>&1 | tee ../build-apps.log"
```

`BR2_TARGET_ROOTFS_TAR` gives `output/xo1/images/rootfs.tar` (what goes on the USB drive); `xwd` lets you screenshot
the XO-1's real screen. Checks after every build (all must PASS):

```sh
cd ~/Build/Apps/xweetx && scripts/check-elf.sh ../buildroot xo1
```

```sh
cd ~/Build/Apps/xweetx && scripts/qemu-test-xo1.sh ../linux-6.18 ../buildroot/output/xo1/images/rootfs.ext2
```

```sh
cd ~/Build/Apps/xweetx && scripts/qemu-sugar-xo1.sh ../buildroot/output/xo1/images/rootfs.ext2 360 reports/sugar-qemu-xo1-apps.png
```

## 3. Running it on the XO-1 (192.168.3.152)

Every command that writes carries the identity check (rule 8). The tools are `/usr/sbin/xo-lock` and
`/usr/sbin/xo-sugar-chroot` on the XO; if they're missing (cards older than 2026-12-06), copy them from
`board/common/rootfs-overlay/usr/sbin/` with an SSH pipe, `chmod 755`, and compare sha256 on both ends.

* **Once, with the owner:** the owner plugs a USB drive into the XO-1 (everything on it gets erased). Find it with (no lsblk on the image)
  `ssh root@192.168.3.152 'for d in /sys/block/sd?; do echo "${d##*/} $(( $(cat $d/size) / 2048 )) MB $(cat $d/device/vendor $d/device/model 2>/dev/null)"; done'`,
  **report the device and model to the owner and wait for their OK** (rule: storage is erased only after the owner
  confirms the device), then:
  `ssh root@192.168.3.152 'test "$(uname -m)" = i586 && xo-sugar-chroot prepare /dev/sdX --yes-erase-/dev/sdX'`
* **Each new build:** `ssh root@192.168.3.152 'test "$(uname -m)" = i586 && xo-sugar-chroot load' < ../buildroot/output/xo1/images/rootfs.tar`
  (about 130 MB over 100 Mbit/s: a minute or two).
* **A test session:**
  1. `ssh root@192.168.3.152 'xo-lock take apps "<what you are testing>" --ttl 60 && xo-lock bootid'` (if it says
     held by systems: wait, or ask the owner);
  2. `ssh root@192.168.3.152 'xo-sugar-chroot start'` (Sugar on the XO-1's own screen; the owner can watch);
  3. screenshot: `ssh root@192.168.3.152 'xo-sugar-chroot run xwd -root -display :0 -silent' > shot.xwd && convert shot.xwd shot.png`;
     memory: `ssh root@192.168.3.152 'free; xo-sugar-chroot status'`; the log: `/mnt/xosugar/tmp/xo-sugar.log`;
  4. `ssh root@192.168.3.152 'xo-sugar-chroot stop; xo-lock bootid; xo-lock release apps'`; if the boot id changed,
     the XO rebooted during your session: discard the measurements and say so.

## 4. Briefing to paste into the apps Hermes chat (rewritten 2026-12-06 ~22:20 UTC)

```
You are Hermes (apps), one of two build agents for BEETX (the OS) and XWEETX (its education interface): a modern
Linux for the OLPC XO-1 (i586 AMD Geode LX, 256 MB, NO SSE, NO 3DNow wanted) and XO-4 (ARMv7), built with
Buildroot 2026.02.3 and Linux 6.18 LTS. Claude is the architect: design, decisions, reviews. The owner (Corey)
decides; his messages always win. The other agent, Hermes (systems), owns the OS, kernels, drivers and the main
XO-1; you own the session layer. You run on the Raspberry Pi 5 (your model runs on a Strix Halo), as does Hermes
(systems). Your workspace is ~/Build/Apps/ (yours alone); builds in tmux, at the same time as Hermes
(systems)' builds, with BR2_DL_DIR=~/Build/Personal/dl (the shared download cache). If a compile gets "Killed"
(out of memory), rerun that build with BR2_JLEVEL=2 and report it.

YOUR JOB: the MODERN Sugar track (owner's decision, 2026-12-06): Sugar 0.122+ on Python 3 and GTK3 WITHOUT
OpenGL, on the XO-1. Classic Sugar 0.96 (Python 2/GTK2) is frozen: it must keep building, nothing new.
If modern Sugar fails its written criteria (SPEC section 11, M2b), the project falls back; until then, everything
you do pushes the modern stack forward.

HOW WE TALK (rule 11): the repo is the mailbox (github.com/coreyfro/xweetx, branch main).
- Instructions: docs/HERMES-NEXT-apps.md (first line "Instruction: N"). Start with Instruction 1.
- Your status: reports/HERMES-STATUS-apps.md (Instruction / State working|blocked|done|idle / Updated / Step).
  Update, commit, push after EVERY step. When done or blocked:
  MAILBOX=apps tools/wait-for-instructions.sh N   (N = the instruction you finished).
- NOT yours: docs/HERMES-NEXT.md and reports/HERMES-STATUS.md belong to Hermes (systems). Don't act on them.

READ FIRST: docs/HERMES-APPS-START.md (your manual), docs/HERMES-NEXT-apps.md, docs/SPEC.md section 1 (goals and
the two tracks), docs/WORKPACKAGES.md "Rules of engagement" and WP-18.

RULES THAT BITE
- Never write an XO's internal storage (NAND/eMMC); no firmware, flash or security commands.
- Erase a USB drive or SD card only after the owner confirms the device name.
- Never ask for, type or record any XO password.
- Rule 8: every remote command that writes starts with an identity check (your instruction gives it).
- Rule 10: the XO lock (xo-lock take apps "<why>"). Your own XO-1 is xo1-apps (new; Hermes systems is writing its
  card, so it isn't up yet, and Instruction 1 needs no XO). Never touch xo1-sys (192.168.3.152) or its USB drive
  (Hermes systems measures with it) without the lock, and never xo1-82 (192.168.3.118, the stock control).
- Rule 7: two failed attempts at the same problem, then stop and report. Rule 6: design decisions and changes to
  shared files (defconfigs, board fragments, the rootfs overlay, scripts/) go to the architect: report and wait.
- Commit only your reports and the files your instruction gives you; git pull --rebase before every push.
- Evidence, not claims: exact commands, last 50 log lines on failure, artifact paths, sha256 for copies.

Push access: this machine's GitHub SSH key must be on the repo; if git push is refused, tell the owner and wait.
Start: git clone (or pull), read the files above, set your status to "Instruction: 1 / State: working", go.
```
