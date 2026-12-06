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

## Package install: BLOCKED — needs the owner's sudo

`ssh smarty 'sudo -n true'` → `sudo: interactive authentication is required`. Per the setup
rules I did not attempt any other install path. The owner should run exactly:

```sh
sudo apt-get install -y --no-install-recommends unzip flex bison device-tree-compiler qemu-system-x86 qemu-system-arm e2fsprogs imagemagick
```

(BUILDING.md's package line minus what is already installed; tmux is already present.)

**Nothing was installed by me.**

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

## Smoke test (Personal lane) — FAILED on the missing `unzip`

```
ssh smarty 'cd ~/Build/Personal/buildroot && make BR2_EXTERNAL=../xweetx O=/tmp/smoke xo1_defconfig \
  && BR2_DL_DIR=$HOME/Build/dl make O=/tmp/smoke source'
```

- `xo1_defconfig`: **succeeded** — "configuration written to /tmp/smoke/.config"
  (BR2_i386=y, BR2_x86_geode=y, BR2_TOOLCHAIN_BUILDROOT_MUSL=y).
- `make source`: **failed** at the host dependency check:
  `You must install 'unzip' on your build machine` → `SMOKE_EXIT=2`.

This is the expected outcome given the missing packages above; it confirms the dependency
check works and that the only blocker for the smoke test is `unzip` (plus the other BUILDING.md
packages for real builds). Once the owner installs the one-liner, re-run the smoke test; it
should then pass (the seeded cache covers the sources; anything missing would download).

`rm -rf /tmp/smoke` on smarty: done. Nothing left running on smarty
(`pgrep` clean; no tmux sessions created).

## Remaining before builds can start

1. Owner runs the `sudo apt-get install` one-liner above.
2. Re-run the Personal-lane smoke test (command above) and confirm exit 0, then `rm -rf /tmp/smoke`.

smarty: blocked: host packages (unzip first) need the owner's sudo — see the one-liner above