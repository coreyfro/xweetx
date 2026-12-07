# Building and booting

This builds **BEETX** (the base OS) for both XOs, with or without the **XWEETX** session (Sugar), and writes
one SD card that boots either laptop. Everything is built from source with Buildroot: no Linux distribution
supports the XO-1's Geode CPU any more.

## What you need

- **A Linux build machine**, x86_64 or arm64, with about **40 GB** free on a fast disk. A Raspberry Pi 5 with an SSD
  works (about 1.5 hours per board); a desktop PC is much faster.
- **An XO-1 and/or XO-4 with a developer key** (unlocked firmware), so it will boot an unsigned kernel. OLPC's
  activation server, which issued developer keys, was shut down in September 2023. Instead, since October 2021 OLPC
  offers signed "persistent developer key" firmware that unlocks a laptop for good: see the OLPC wiki page
  *Persistent developer key firmware* (XO-1: `q2p01`, `bootfw0.zip`, installed from a USB drive with a charged
  battery and mains power). It rewrites the laptop's firmware; follow OLPC's page exactly. The XO-4
  finds the card by itself; the XO-1 needs one command at its firmware prompt (below).
- An SD card (4 GB or more). Its contents will be erased.

Packages (Debian/Ubuntu names):

```sh
sudo apt-get install -y build-essential git rsync cpio unzip bc file wget python3 flex bison libssl-dev libelf-dev lz4 device-tree-compiler qemu-system-x86 qemu-system-arm xvfb x11-apps e2fsprogs imagemagick tmux
```

## 1. Get the sources

Keep these side by side in one directory (the scripts find each other that way):

```sh
mkdir -p ~/xo && cd ~/xo && git clone https://github.com/coreyfro/xweetx.git
```

```sh
cd ~/xo && git clone --depth 1 --branch 2026.02.3 https://gitlab.com/buildroot.org/buildroot.git && cd buildroot && git apply ../xweetx/patches/buildroot/*.patch
```

Optional, for the QEMU tests (a test kernel is built from it):

```sh
cd ~/xo && git clone --depth 1 --branch v6.18 https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git linux-6.18
```

## 2. Build both images and the SD card image

```sh
cd ~/xo && tmux new -s build xweetx/scripts/build-both.sh
```

It builds the XO-1, then the XO-4, then the combined card image, and resumes where it stopped if interrupted.
Progress: `tail -f ~/xo/build-logs/progress.txt` (ends with `DONE`). The card image is
`buildroot/output/sdimage/olpc-modern-sd.img` (the file name predates the name BEETX), with its checksums next to it.

**With Sugar (the XWEETX session):** the default images are the base OS only while Sugar matures. There are two
Sugar layers on the same base (`docs/SPEC.md` section 1):

- **Modern** (the focus; Python 3, GTK3 without OpenGL): the package list is `board/common/sugar-modern.fragment`.
  Today it builds the stack under Sugar (Python 3, GObject introspection, PyGObject with cairo, GTK 3.24); Sugar
  0.122 itself comes next. Build it in its own output directory:

  ```sh
  cd ~/xo/buildroot && make BR2_EXTERNAL=../xweetx O=output/xo1-modern xo1_defconfig && cat ../xweetx/board/common/sugar-modern.fragment >> output/xo1-modern/.config && make O=output/xo1-modern olddefconfig && make O=output/xo1-modern
  ```

  It needs about 4 GB of memory per build at `BR2_JLEVEL=4`: on a machine with many cores and little free memory,
  set `BR2_JLEVEL` in the `.config` (Buildroot ignores it from the environment).
- **Classic** (frozen; Sugar 0.96.3, Python 2, GTK2): add it to the base build, after the first build:

  ```sh
  cd ~/xo/buildroot && echo BR2_PACKAGE_SUGAR=y >> output/xo1/.config && make O=output/xo1 olddefconfig && make O=output/xo1
  ```

## 3. Check what you built

Every binary for the XO-1 must avoid SSE (the Geode has none), every XO-4 binary must be ARMv7:

```sh
cd ~/xo/xweetx && scripts/check-elf.sh ../buildroot both
```

Boot the XO-1 image in QEMU (on a CPU model close to the Geode):

```sh
cd ~/xo/xweetx && scripts/qemu-test-xo1.sh ../linux-6.18 ../buildroot/output/xo1/images/rootfs.ext2
```

With Sugar in the image, check that it starts (it draws on an Xvfb on your machine and saves a screenshot):

```sh
cd ~/xo/xweetx && scripts/qemu-sugar-xo1.sh ../buildroot/output/xo1/images/rootfs.ext2
```

## 4. Write the card

**Double-check the device name** (`lsblk`): writing to the wrong disk destroys it.

```sh
sudo dd if=~/xo/buildroot/output/sdimage/olpc-modern-sd.img of=/dev/sdX bs=4M conv=fsync status=progress
```

Then verify the card against the build (read-only):

```sh
cd ~/xo/xweetx && sudo python3 scripts/check-bootmedia.py /dev/sdX --expect ../buildroot/output/sdimage/BOOTFILES.sha256
```

## 5. Boot

- **XO-4:** insert the card and power on. The screen shows `BEETX: XO-4 (ARM)`. (Bring-up is in progress: the XO-4
  doesn't reach Linux yet.)
- **XO-1:** insert the card *before* powering on. Power on, press **Esc** during the countdown, and at the `ok`
  prompt type `boot sd:\boot\olpc.fth`. The screen shows `BEETX: XO-1 (x86)`, then Linux.
  This changes nothing on the laptop: without the card, or without that command, it boots its own OS as always.
  Holding the **O** game key at power-on boots the safe release kernel if a test kernel misbehaves.

Log in over SSH: put your public key in the card's boot partition as `\sshkeys.pub` (it's installed for root at every
boot). Networking is through a USB Ethernet adapter for now: the Wi-Fi interface comes up, but connecting with it is
still being tested (WP-08).

More detail: `M0-BOOT-TEST.md` (how the boot script picks the right kernel), `SPEC.md` (why things are the way they
are), `WORKPACKAGES.md` (the work plan, written for the build agent).
