# Building and booting

This builds **BEETX** (the base OS) with the **XWEETX** session (modern Sugar) for the XO-1, the way the v0.1 release
image was built. Everything is built from source with Buildroot: no Linux distribution supports the XO-1's Geode CPU
any more. **Most people don't need this:** the ready-made v0.1 image is on the
[Releases page](https://github.com/coreyfro/xweetx/releases). The XO-4 build is v0.2 work and not covered here.

## What you need

- **A Linux build machine**, x86_64 or arm64, with about **40 GB** free on a fast disk and a few hours (v0.1 was
  built on a 16-core x86_64 workstation; a Raspberry Pi 5 with an SSD also works, slowly).
- **An XO-1 with a developer key** (unlocked firmware), so it will boot an unsigned kernel. OLPC's
  activation server, which issued developer keys, was shut down in September 2023. Instead, since October 2021 OLPC
  offers signed "persistent developer key" firmware that unlocks a laptop for good: see the OLPC wiki page
  [*Persistent developer key firmware*](https://wiki.laptop.org/go/Persistent_developer_key_firmware) (XO-1: `q2p01`, `bootfw0.zip`, installed from a USB drive with a charged
  battery and mains power). It rewrites the laptop's firmware; follow OLPC's page exactly.
  Never on the prototypes B1 and B2: OLPC's wiki says some versions brick them, and `q2d16` is the last one known to work on a B2.
- An SD card of 4 GB or more (some "2 GB" cards are slightly too small). Its contents will be erased.

Packages (Debian/Ubuntu names):

```sh
sudo apt-get install -y build-essential git rsync cpio unzip bc file wget python3 flex bison libssl-dev libelf-dev lz4 xz-utils device-tree-compiler qemu-system-x86 xvfb bubblewrap x11-apps e2fsprogs imagemagick tmux
```

## 1. Get the sources

Keep these side by side in one directory (the scripts find each other that way):

```sh
mkdir -p ~/xo && cd ~/xo && git clone https://github.com/coreyfro/xweetx.git
```

```sh
cd ~/xo && git clone --depth 1 --branch 2026.02.3 https://gitlab.com/buildroot.org/buildroot.git && cd buildroot && git apply ../xweetx/patches/buildroot/*.patch
```

The second kernel (7.4, the one the O key boots) is built from kernel.org's source:

```sh
cd ~/xo && wget https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.4.tar.xz && tar xf linux-7.4.tar.xz
```

Optional, for the QEMU tests (a test kernel is built from it):

```sh
cd ~/xo && git clone --depth 1 --branch v6.18 https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git linux-6.18
```

## 2. Build the v0.1 image

The v0.1 image is the build flavour called **`v02chat`** (the names are history: it began as the v0.2 preview with
Chat and became v0.1). Its parts: `configs/xo1_defconfig` (Linux **6.18.70**, the default kernel) plus
`board/common/sugar-v02chat.fragment` (modern Sugar 0.122, nine activities, 16-bit colour, sound at boot).

1. **Build the system** with `tools/build.sh`, never by editing `.config` by hand (a hand-edited `.config` once
   shipped an image without our kernel patches). It checks that every fragment line survived, checks every binary
   for SSE (the Geode has none), and runs import probes. `FRESH=1` starts from an empty output directory;
   `DEDICATED=1` uses the whole machine instead of a 4 GB memory cap.

   ```sh
   cd ~/xo/xweetx && FRESH=1 tools/build.sh v02chat ../buildroot
   ```

   On a fresh tree it stops with "now build the 7.4 kernel, step 2". That's expected: carry on with step 2, then
   step 3 makes the card image.

2. **Build the 7.4 kernel** with the same toolchain, so its modules match the system:

   ```sh
   cd ~/xo/xweetx && ALT_KERNEL_HOST_DIR=../buildroot/output/xo1-v02chat/host scripts/build-alt-kernel.sh xo1 ../linux-7.4 74 ../buildroot
   ```

3. **Make the card image** (both kernels, the system, and an empty `/home` that grows to fill the card on first
   boot). `tools/build.sh` runs this step itself at the end of step 1 when the 7.4 kernel is already built; it
   refuses to make a one-kernel card.

   ```sh
   cd ~/xo/xweetx && scripts/mk-v02-sdimage.sh ../buildroot ../buildroot/output/xo1-v02chat v02chat
   ```

   The image is `buildroot/output/sdimage-v02chat/beetx-v02chat-xo1.img`, with its `SHA256SUMS`. The release file is
   that image compressed: `xz -9 -k beetx-v02chat-xo1.img`.

The v0.1 release was built from commit `b6c2c18` of this repository; the release's `xweetx-v0.1-source.tar` holds
that tree plus every package's source, and the release adds the 7.4 kernel's and Buildroot's own archives. These
steps were followed from scratch on 2026-12-24 and gave a matching system; that rebuild hasn't been booted. The scripts
that made the release files are in `tools/release/`. (Commit ids changed on 2026-12-24, 12-30 and 12-31, when private
data was removed from the history: an email address, addresses of devices at home, a serial number, a login name. File and folder names,
the source archive and `LICENSES.txt` on the card still show this commit's earlier ids, `46b3107` and `1b5cb11`. The files
the system is built from are the same.)

Other flavours exist for experiments (`tools/build.sh` lists them); `classic` builds the frozen Sugar 0.96 yardstick.

## 3. Check what you built

`tools/build.sh` already runs these; to run them yourself:

- **No SSE anywhere** (the Geode has none; 3DNow! is allowed and only listed):

  ```sh
  cd ~/xo/xweetx && XO1_OUT=output/xo1-v02chat scripts/check-elf.sh ../buildroot xo1
  ```

- **No keys in the image:** `scripts/mk-v02-sdimage.sh` runs `tools/check-no-keys.sh` before it writes the image,
  and stops if any key file is found.
- **Boot it on a virtual XO-1** (QEMU with a Pentium-class CPU and 256 MB, like the real machine; it boots a
  throwaway copy of the system and never changes the image): `tools/vxo.sh start`, then `tools/vxo.sh shot` for a
  screenshot and `tools/vxo.sh ssh` to log in. Its header lists the settings.

## 4. Write the card

**Double-check the device name** (`lsblk` before and after plugging the card in): writing to the wrong disk
destroys it.

```sh
sudo dd if=~/xo/buildroot/output/sdimage-v02chat/beetx-v02chat-xo1.img of=/dev/sdX bs=4M conv=fsync status=progress
```

From the release file instead: `xz -dc xweetx-v0.1-xo1-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress`.

## 5. Boot

- **XO-1:** insert the card *before* powering on. If it doesn't start from the card by itself, power on, press
  **Esc** during the countdown, and at the `ok` prompt type `boot sd:\boot\olpc.fth`. The screen shows
  `BEETX: XO-1 (x86)`, then Linux, then Sugar's first-boot screen (a name and a colour).
  This changes nothing on the laptop: without the card, or without that command, it boots its own OS as always.
- **The second kernel:** hold the **O** game key at power-on to boot Linux 7.4 instead of 6.18. `xo-kernel status`
  in Terminal shows which is active; `xo-kernel use 618` or `use 74`, then reboot, switches the default.

Logging in over SSH: put your public key in the card's boot partition as `sshkeys.pub`, at its top level (it's
installed for root at every boot). The image itself never carries a key. The root password is `olpc`, published on
purpose so a card is never unreachable; change it on any XO a child uses. Networking: Wi-Fi joins from Sugar's
Neighborhood view (F1); USB Ethernet adapters work too.

More detail: `M0-BOOT-TEST.md` (how the boot script picks the right kernel) and `SPEC.md` (why things are the way
they are).
