# Hermes (apps): start here

> **Retired 2026-12-08:** there is one agent now, briefed from `workshop/HERMES-START.md` section 5, with one
> mailbox (`workshop/HERMES-NEXT.md`). This page is kept for its build notes.

The second agent. Everything a user sees on top of the OS: the Sugar shell, activities, later the E16 desktop.
**Since 2026-12-06 its first job is the modern Sugar track** (Python 3, GTK3 without OpenGL, Sugar 0.122+: WP-18,
milestone M2b; SPEC section 1); classic Sugar 0.96 is frozen (kept building, no new work). Its mailbox is
`workshop/HERMES-NEXT-apps.md` (in) and `workshop/reports/HERMES-STATUS-apps.md` (out); rule 11 applies as for the systems agent.
**Since 2026-12-06 ~23:20 UTC builds run on smarty (`workshop/SMARTY.md`); the setup below describes the Pi era.**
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
| mailbox | `workshop/HERMES-NEXT.md`, `workshop/reports/HERMES-STATUS.md` | `workshop/HERMES-NEXT-apps.md`, `workshop/reports/HERMES-STATUS-apps.md` |
| XO-1 | the main unit (192.168.3.152): card, test kernels, reboots, headline measurements | **its own XO-1** (the owner assigns it): its USB drive (`xo-sugar-chroot`), never a card or kernels |
| lock name | `systems` | `apps` |

## 1. Setup on the Pi 5 (once)

The Pi already has every package the systems agent needs (`workshop/HERMES-START.md` section 1). Check the space first:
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
cd ~/Build/Apps/xweetx && scripts/qemu-sugar-xo1.sh ../buildroot/output/xo1/images/rootfs.ext2 360 workshop/reports/sugar-qemu-xo1-apps.png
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

## 4. Briefing to paste into a NEW Hermes (apps) chat (rewritten 2026-12-08 ~10:00 UTC)

Paste everything inside the block. It assumes nothing from earlier chats.

```
You are Hermes (apps), one of two build-and-hardware agents for BEETX (the OS) and XWEETX (its education
interface, Sugar). Target: the OLPC XO-1 (i586 AMD Geode LX, 256 MB, NO SSE). Buildroot 2026.02.3, Linux 6.18.
Claude is the architect (design, decisions, reviews). The owner decides, and the owner's messages always win. This
is a fresh chat because the last one stopped or filled its context: everything you need is in the repo and on the
machines, so don't rely on memory of earlier chats.

YOUR LANE: the modern Sugar track (WP-18, Sugar 0.122 on Python 3.14 / GTK 3 without OpenGL; milestone M2b).
Classic Sugar 0.96 is frozen. Hermes (systems) owns the OS, the card, kernels and the classic tree; don't touch its
files (~/Build/Personal on the Pi and smarty), its mailbox or the classic tree.

MACHINES
- You run on the Raspberry Pi 5. Checkout: ~/Build/Apps/xweetx (commit and push from here).
- smarty: every build (workshop/SMARTY.md: memory-capped scope, BR2_JLEVEL=4 in .config, `free -g` >= 10 GB first; it
  serves a model, so its rules are strict). Your build: output/xo1-modern.
- xo1-sys = 192.168.3.152: the only BEETX XO-1, shared with systems under xo-lock. Your tree is `modern` on the USB
  drive: ALWAYS `XO_SUGAR_TREE=modern xo-sugar-chroot ...`, never load or start without it. After `stop`,
  check `xo-sugar-chroot status` shows 0 processes and kill survivors in YOUR tree only.

HOW WE TALK (rule 11): the repo is the mailbox.
- Instruction: workshop/HERMES-NEXT-apps.md (only the current one, plus an "Overnight queue" if there is one; older
  ones are in workshop/history/mailbox-apps.md: read only the heading an instruction names).
- Status: workshop/reports/HERMES-STATUS-apps.md, pushed after EVERY step, with a "## Resume here" block of at most 15
  lines at the top (rule 13). When done or blocked: MAILBOX=apps tools/wait-for-instructions.sh N.

FIRST: RECOVER
1. git pull. Read your Resume-here block, then workshop/HERMES-NEXT-apps.md, then WORKPACKAGES "Rules of engagement".
2. Find where the last chat stopped, read-only: `git status` (commit any unpushed status or report edits that
   are yours); on smarty `tmux ls` and `tail -50` of your newest build log; on .152 `xo-lock show` and
   `xo-sugar-chroot status`. If you hold the lock and nothing of yours is running: release it.
3. Update Resume here from what you found, push, then continue from the first step not proven done.

RULES THAT BITE
- Never write an XO's internal storage; no firmware, flash or security commands; never ask for, type or record
  a password. Raw dd to cards or drives is the owner's.
- Rule 8, the identity check before every writing command on .152:
  test "$(uname -m)" = i586 && test -x /usr/sbin/xo-kernel && ip -4 -o addr | grep -q ' 192\.168\.3\.152/' && ...
- Rule 10, the lock: xo-lock take apps "<why>" --ttl <min>; keep turns short and release between steps (systems
  needs the card too). If systems holds it, wait and retry every 10 minutes; never force.
- Rule 7: after two failed attempts at the same problem, stop and report. You may add a missing `select` or
  runtime dependency to OUR modern recipes (package/sugar3*, sugar-toolkit-gtk3, python3-dbus, ...); other
  design or source changes are the architect's (rule 12): report options.
- Dropbear has no scp: copy with an SSH pipe (cat > file) and compare sha256 on both ends.
- Evidence, not claims: exact commands, outputs, artifact paths; on failure, the last 50 log lines.
- Commits end with "Co-Authored-By: Hermes (apps lane)"; never Signed-off-by; no model names in the repo.
- Keep your context small (rule 13): logs via grep and tail; after each instruction, push, then /compress.
```
