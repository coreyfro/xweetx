# smarty build host: setup report (2026-12-06)

One-time setup of **smarty** as the Buildroot build host for both agents, per `docs/SMARTY.md`.
Done by a separate Hermes session; this is the evidence file.

## Facts (before and after)

`ssh smarty 'uname -a; head -3 /etc/os-release; nproc; free -g; df -h ~; uptime'`

| Fact | Value |
|---|---|
| OS | PikaOS 4 (Debian-based) |
| Kernel | Linux smarty 7.2.11-pikaos #101pika1 SMP PREEMPT_DYNAMIC x86_64 |
| Cores | 32 |
| RAM | 61 GB total, ~50 GB used by the inference server, **11 GB available** (before and after my work — unchanged) |
| Disk (/home) | 953 GB, 630 GB used, **320 GB free** (> 80 GB needed for both lanes) |
| Uptime | 2 days 8 h, load 0.29 → 0.18 after my work |

Note: SMARTY.md rule 1 says don't *start builds* with under 16 GB available; currently 11 GB
available because the model server uses ~50 GB. Setup did not change that; the agents should
check `free -g` before builds as the rule says. I did not touch the inference server, its
files, GPU drivers, or settings, and there were no reboots.

## Tool check

`ssh smarty 'for t in make gcc g++ git rsync cpio unzip bc file wget python3 perl tmux patch flock which flex bison ...; do command -v $t >/dev/null || echo MISSING $t; done'`

Present: make, gcc, g++, git, rsync, cpio, bc, file, wget, python3, perl, tmux, patch, flock,
which, flex-no (see below), bison-no, lz4, libssl-dev, libelf-dev, libncurses, tar, xz, bzip2,
gzip, sed, cmp, find, xargs, awk, Xvfb.

**Missing (Debian/Ubuntu names):** `unzip`, `flex`, `bison`, `device-tree-compiler`,
`qemu-system-x86`, `qemu-system-arm`, `e2fsprogs`, `imagemagick`.

Buildroot's own base dependency check (`support/dependencies/dependencies.sh`, the list
`perl tar wget cpio unzip rsync bc cmp find xargs awk` + dl tools) fails on **unzip only** —
verified: every other entry in that list is present.

## Package install: DONE by the owner (2026-12-06)

`ssh smarty 'sudo -n true'` → `sudo: interactive authentication is required`, so per the setup
rules I installed nothing myself and handed the owner this exact line:

```sh
sudo apt-get install -y --no-install-recommends unzip flex bison device-tree-compiler qemu-system-x86 qemu-system-arm e2fsprogs imagemagick
```

Corey confirmed he ran it; verified on smarty afterwards: `unzip`, `flex`, `bison`, `dtc`,
`qemu-system-x86_64`, `qemu-system-arm`, `convert` (imagemagick) all present; e2fsprogs
1.47.4-1 installed (`mkfs.ext2` is in `/sbin`, outside the non-interactive SSH PATH; not in
Buildroot's base dependency list, and the defconfig builds its own host-e2fsprogs anyway).

## Folder layout on smarty (created)

```
~/Build/dl                  # one download cache for both lanes
~/Build/Personal/build-logs
~/Build/Apps/build-logs
```

## Download cache seeded from the Pi (read-only on the Pi side)

`rsync -a ~/Build/Personal/dl/ smarty:Build/dl/` → `du -sh` = **1.5G**, 152 entries on smarty
(Pi source: 1.5G). Verified.

## Per-lane setup (both Personal and Apps)

`~/Build/Apps/xweetx` exists on the Pi, so both lanes got their own mirror.

1. **Buildroot clone** (both lanes):
   `ssh smarty 'cd ~/Build/<lane> && git clone --depth 1 --branch 2026.02.3 https://gitlab.com/buildroot.org/buildroot.git'`
   → both at `679b9ead Makefile: Update for 2026.02.3`. Verified.
2. **Repo mirror** (both lanes):
   `rsync -a --delete ~/Build/<lane>/xweetx/ smarty:Build/<lane>/xweetx/` → both OK.
3. **Patches** (both lanes):
   `ssh smarty 'cd ~/Build/<lane>/buildroot && git apply ../xweetx/patches/buildroot/*.patch'`
   → both applied cleanly:
   `arch/Config.in.arm` (0001) and `package/python-gobject/python-gobject.mk` (0002). Verified.

## Smoke test (Personal lane) — PASSED after the package install

```
ssh smarty 'cd ~/Build/Personal/buildroot && make BR2_EXTERNAL=../xweetx O=/tmp/smoke xo1_defconfig \
  && BR2_DL_DIR=$HOME/Build/dl make O=/tmp/smoke source'
```

- First run (before the packages): `xo1_defconfig` succeeded ("configuration written to
  /tmp/smoke/.config", BR2_i386=y, BR2_x86_geode=y, BR2_TOOLCHAIN_BUILDROOT_MUSL=y), then
  `make source` failed the host dependency check: `You must install 'unzip' on your build
  machine` → `SMOKE_EXIT=2`.
- Second run (after the owner's install): **`SMOKE_EXIT=0`** — host dependency check passed,
  sources extracted and checksums verified against the seeded cache (e.g.
  `gtk+-2.24.33.tar.xz: OK (sha256: ac2ac757...)`, `Python-2.7.18.tar.xz: OK (md5: fd6cc8...)`).

`rm -rf /tmp/smoke` and my scratch logs on smarty: done. Nothing left running on smarty
(`pgrep` clean; no tmux sessions created). Memory unchanged (11 GB available — the model
server's ~50 GB untouched).

## Remaining before builds can start

Nothing. Both lanes are set up; the agents mirror their Pi checkout before every build
(SMARTY.md rule 3) and run `BR2_JLEVEL=16 nice -n 19` builds in tmux per rule 1 — remembering
the <16 GB-available check, since the model server currently leaves ~11 GB.

smarty: ready