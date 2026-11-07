# Hermes: start here

One page to get the Strix Halo building OLPC Modern / XWEETX. Everything else is in
`docs/WORKPACKAGES.md` (tasks and rules), `docs/SPEC.md` (decisions) and `docs/STATUS.md` (where things stand).

## 1. One-time setup on the Strix Halo (about 10 minutes, mostly downloads)

```sh
sudo apt-get install -y build-essential git rsync cpio unzip bc file wget python3 flex bison \
    libssl-dev libelf-dev lz4 device-tree-compiler qemu-system-x86 qemu-system-arm \
    gcc-arm-linux-gnueabihf gcc-i686-linux-gnu python3-serial
mkdir -p ~/olpc && cd ~/olpc
git clone https://github.com/coreyfro/xweetx.git olpc-modern
git clone --depth 1 --branch 2026.02.3 https://gitlab.com/buildroot.org/buildroot.git
git -C buildroot apply ../olpc-modern/patches/buildroot/*.patch
git clone --depth 1 --branch v6.18 https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git linux-6.18
```

(Package names are for Debian/Ubuntu; adjust for other distros.)

## 2. Build both images and the SD card image

`build-both.sh` uses fixed paths under `/home/user/src`. Either create those as symlinks, or edit the
three variables at the top of the script (`BR`, `EXT`, `LOG`) to point at `~/olpc`.

```sh
~/olpc/olpc-modern/scripts/build-both.sh       # XO-1, then XO-4, then the combined SD image
tail -f /home/user/src/build-logs/progress.txt
```

Expect roughly 1–2 hours on the Strix Halo for both. It resumes where it stopped if interrupted.
The SD image lands in `buildroot/output/sdimage/olpc-modern-sd.img`.

## 3. Checks after every build

```sh
cd ~/olpc/olpc-modern
scripts/check-parity.sh
scripts/check-brconfig.sh ../buildroot
scripts/qemu-test-xo1.sh ../linux-6.18 ../buildroot/output/xo1/images/rootfs.ext2    # must print PASS
```

## 4. Hardware (when the owner is back)

* SSH on the stock XOs: `tools/xo-enable-ssh.sh` (run from a USB stick as root).
* Recon: `tools/xo-recon.sh` as root on each XO; bring back the tarballs.
* Serial (null-modem cable): `tools/xo_serial_broker.py --port /dev/ttyUSB0 --log-dir serial-logs`,
  then talk only through `tools/xo_serial_client.py`. Never open the tty directly.
* First boot test: `docs/M0-BOOT-TEST.md`.

## 5. Briefing to paste into Hermes

```
You are the build agent for OLPC Modern (repo: github.com/coreyfro/xweetx, checked out at ~/olpc/olpc-modern).
The architect (Claude) owns design; you execute work packages.

Read first, in this order: docs/STATUS.md, docs/WORKPACKAGES.md (especially "Rules of engagement"), docs/SPEC.md.

Rules you must follow:
- Never write to an XO's internal storage (XO-1 NAND, XO-4 eMMC) and never change firmware.
  Talk to an XO's serial console only through tools/xo_serial_client.py (the broker enforces an allowlist).
- Evidence, not claims: every report includes the exact commands, the last 50 lines of any failing
  log, and artifact paths. "It works" without a log is "not done".
- Edit board/*/*.fragment, never configs/*_defconfig; then run scripts/mkdefconfig.sh,
  scripts/check-parity.sh and scripts/check-brconfig.sh ../buildroot.
- After changing package options mid-build, `make <pkg>-dirclean` for every package whose options changed.
- Stop and ask the architect before: device tree changes, kernel boot failures, anything touching
  partitions, any change to the shared package set, and any design decision.
- One work package at a time. Commit each step with a clear message; push to origin main.

Start with: run scripts/build-both.sh, then scripts/qemu-test-xo1.sh, and report results in the format above.
```
