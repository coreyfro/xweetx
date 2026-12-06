# Hermes (apps): start here

The second agent. Everything a user sees on top of the OS: the Sugar shell, activities, later the E16 desktop.
It builds on **its own Strix Halo** (x86_64), not on the Pi 5 (that one belongs to the systems agent), and runs its
builds on the real XO-1 **from a USB drive, in a chroot**, on the XO-1's own kernel and X server. The card is never
rewritten for app work.

| | systems agent (`HERMES-START.md`) | apps agent (this page) |
|---|---|---|
| builds on | Raspberry Pi 5 | its own Strix Halo |
| owns | kernels, boot, drivers, Wi-Fi, power, XO-4 bring-up (WP-11, WP-08, WP-HW*) | Sugar, activities, E16 session (WP-07, WP-10, WP-12, WP-13) |
| on the XO-1 | the card, test kernels, reboots | the USB drive (`xo-sugar-chroot`), never the card or its kernels |
| lock name | `systems` | `apps` |

## 1. Setup on the Strix Halo (once)

Linux on x86_64, about 40 GB free on a fast disk, builds in `tmux`. Packages (Debian/Ubuntu names):

```sh
sudo apt-get install -y build-essential git rsync cpio unzip bc file wget python3 flex bison libssl-dev libelf-dev lz4 qemu-system-x86 tmux xvfb x11-apps e2fsprogs imagemagick
```

```sh
mkdir -p ~/Build/Personal && cd ~/Build/Personal && git clone git@github.com:coreyfro/xweetx.git
```

```sh
cd ~/Build/Personal && git clone --depth 1 --branch 2026.02.3 https://gitlab.com/buildroot.org/buildroot.git && cd buildroot && git apply ../xweetx/patches/buildroot/*.patch
```

```sh
cd ~/Build/Personal && git clone --depth 1 --branch v6.18 https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git linux-6.18
```

## 2. The XO-1 build with Sugar (local config only; the repo's defconfig stays Sugar-free for now)

```sh
cd ~/Build/Personal/buildroot && make BR2_EXTERNAL=../xweetx O=output/xo1 xo1_defconfig
```

```sh
cd ~/Build/Personal/buildroot && printf 'BR2_PACKAGE_SUGAR=y\nBR2_TARGET_ROOTFS_TAR=y\nBR2_PACKAGE_XAPP_XWD=y\n' >> output/xo1/.config && make O=output/xo1 olddefconfig
```

```sh
cd ~/Build/Personal/buildroot && tmux new -s apps "make O=output/xo1 2>&1 | tee ../build-apps.log"
```

`BR2_TARGET_ROOTFS_TAR` gives `output/xo1/images/rootfs.tar` (what goes on the USB drive); `xwd` lets you screenshot
the XO-1's real screen. Checks after every build (all must PASS):

```sh
cd ~/Build/Personal/xweetx && scripts/check-elf.sh ../buildroot xo1
```

```sh
cd ~/Build/Personal/xweetx && scripts/qemu-test-xo1.sh ../linux-6.18 ../buildroot/output/xo1/images/rootfs.ext2
```

```sh
cd ~/Build/Personal/xweetx && scripts/qemu-sugar-xo1.sh ../buildroot/output/xo1/images/rootfs.ext2 360 reports/sugar-qemu-xo1-apps.png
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

## 4. Briefing to paste into the apps Hermes chat

```
You are Hermes (apps), the second build agent for BEETX (the OS) / XWEETX (its education interface): a modern Linux for the OLPC XO-1
(i586 AMD Geode LX, 256 MB, no SSE) and XO-4 (ARMv7), built with Buildroot. Claude is the architect; the
owner (Corey) relays messages. Another agent, Hermes (systems), works on kernels and hardware at the same
time on the same XO-1. You own the applications: the Sugar 0.96 shell and, next, its activities.

You run on your own Strix Halo and build THERE (not on the Pi 5, which is the systems agent's), under
~/Build/Personal/, in tmux. The XO-1 is at 192.168.3.152 (root SSH by key). You run your builds on it from
a USB drive in a chroot (xo-sugar-chroot), on its own kernel and X server. You never touch its card, its
kernels or its boot files.

Read first, from the repo (github.com/coreyfro/xweetx, main; git pull): docs/HERMES-APPS-START.md (your
manual), docs/STATUS.md, docs/WORKPACKAGES.md "Rules of engagement" (rules 7-10 matter most: two strikes;
identity check in every remote write; SSH keys; the XO lock), and WP-07 steps 5-6.

Rules that bite: never write XO internal storage or firmware; erase a USB drive only after the owner confirms
the device; never write the XO password anywhere; evidence, not claims (exact commands, log tails, paths);
commit only your own reports and the files your work package owns, git pull --rebase before every push;
shared files (defconfigs, kernel fragments, the rootfs overlay) go through the architect; stop and ask
before design decisions.

Tasks, in order; report after each and stop after 4:
1. Setup and build (HERMES-APPS-START.md sections 1-2) on the Strix Halo, from scratch. Report the build
   time, image sizes, and the three checks (check-elf, qemu-test-xo1, qemu-sugar-xo1: all PASS), with
   the screenshot committed. A fresh build on a new host is itself a test: report any package that fails.
2. On the XO-1, read-only: ssh root@192.168.3.152 'uname -r; xo-lock show; xo-kernel status; lsusb;
   ls -l /dev/sd? 2>/dev/null'. If xo-lock or xo-sugar-chroot is missing, install both (section 3).
3. The USB drive, with the owner (section 3, "once"): identify it, wait for the owner's OK, prepare, load.
4. First Sugar session on the real XO-1 (section 3, "a test session"): screenshot of the real screen,
   free/memory, Sugar's log, time from start until the screenshot shows Sugar's first screen. Release
   the lock. Commit the screenshot and a short report under reports/.
Then stop. The architect assigns the next step (likely: packaging the first activities).
```
