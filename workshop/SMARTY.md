# smarty: the build host (from 2026-12-06)

**Why:** the Raspberry Pi 5 (**agent**: 4 cores, 7 GB RAM) runs Hermes, and running the builds too made it the
bottleneck. **smarty** is the owner's Strix Halo dedicated to inference (it runs one agent's model); its CPU cores
and disk sit idle. So the builds move there. The owner's laptop (**luthic**, the other model) is the owner's own machine:
agents never touch it.

| Machine | What runs there |
|---|---|
| **Pi 5** (`agent`) | Hermes, its git checkout (where it commits), the bench: serial to the XOs, SSH to the XOs. Hermes acts through smarty |
| **smarty** | inference (owner's, untouchable) and **every Buildroot build**, in tmux, reached with `ssh smarty` from the Pi |
| **luthic** | the other model, and the owner's desktop. Not for agents |

## Rules on smarty

1. **Inference comes first.** Never stop, restart, reconfigure or update the model server, its files, GPU settings
   or drivers; never `sudo` (packages are installed by the owner).
   **The models in use are in `~/models-deactivated/`**; the name only hides them from a benchmark tool. Delete nothing there.
   **Memory is the tight resource** (setup report, 2026-12-06: 61 GB, the model server holds ~50 GB, ~11 GB free).
   If a build ran the machine out of memory, the kernel's OOM killer would pick the **largest process: the model
   server**. So every build runs inside its own memory-capped scope, where running out only kills the build:
   `systemd-run --user --scope -p MemoryMax=4G -p MemorySwapMax=0 nice -n 19 make ...` with **`BR2_JLEVEL=4` set
   in the output directory's `.config`** (`sed -i 's/^BR2_JLEVEL=.*/BR2_JLEVEL=4/' output/<dir>/.config && make O=output/<dir> olddefconfig`).
   **Not as an environment variable:** `BR2_JLEVEL` is a config option, and Buildroot ignores it in the environment;
   with the default 0 every package builds at `-j33` on smarty, and GCC's own build blew the 4 GB cap twice (Hermes
   apps found and fixed this, 2026-12-07). Buildroot never passed that limit to ninja (meson packages ran 34 jobs and
   harfbuzz hit the cap); our `external.mk` now adds `-j$(PARALLEL_JOBS)` to `NINJA_OPTS`, so it covers meson too
   (check: `make O=output/<dir> printvars VARS=NINJA_OPTS` shows `-j4`). 4 jobs, not 8: GCC's generator steps need ~1 GB each. If a compile is
   still killed inside the scope (`Killed`, exit 137, `Result: oom-kill`), stop and report; never raise `MemoryMax`
   without the owner. Check `free -g` first: under
   10 GB available, don't start; ask the owner.
2. **Folders:** `~/Build/dl` (one download cache for both; Buildroot locks each package's download),
   `~/Build/Personal/` (`xweetx/`, `buildroot/` with `output/xo1-classic`, `build-logs/`), `~/Build/Apps/` (the modern tree, `output/xo1-modern`: the
   same three). Each agent touches only its own folder and `dl/`.
3. **Never edit on smarty.** The Pi checkout is the source of truth (you commit there). Before every build, mirror it:
   `rsync -a --delete ~/Build/<Personal|Apps>/xweetx/ smarty:Build/<Personal|Apps>/xweetx/`. smarty needs no GitHub
   access.
4. **Builds in tmux on smarty**, so a dropped SSH session doesn't kill them, e.g.
   `ssh smarty "tmux new -d -s apps-modern 'cd ~/Build/Apps/buildroot && BR2_DL_DIR=\$HOME/Build/dl systemd-run --user --scope -p MemoryMax=4G -p MemorySwapMax=0 nice -n 19 make O=output/xo1-modern 2>&1 | tee ../build-logs/<name>.log'"`
   (with `BR2_JLEVEL=4` already in that `.config`, rule 1; `BR2_DL_DIR` does work from the environment);
   check with `ssh smarty tmux ls` and `ssh smarty tail -n 30 Build/Apps/build-logs/<name>.log`.
5. **Checks run on smarty** (`ssh smarty 'cd ~/Build/Apps/xweetx && XO1_OUT=output/xo1-modern scripts/check-elf.sh ../buildroot xo1'`).
6. **Artifacts to an XO stream through the Pi**, nothing stored twice:
   `ssh smarty cat Build/Apps/buildroot/output/xo1-modern/images/rootfs.tar | ssh root@<xo> '<identity check> && xo-sugar-chroot load'`.
   Card images: `rsync` to the Pi's `~/Build/<lane>/sdimage/` (the card reader is on the Pi; the owner runs `dd`).
7. Evidence still lands in the repo from the Pi (logs: copy the tail you cite into the report).
- **Big scratch folders go on the disk, not in `/tmp`** (12-28): `/tmp` on smarty is memory. Image dumps and comparisons go under
  `~/scratch/<task>/`; for `tools/release/n57-gate.sh` set `XW_GATE_TMP`. Remove your own scratch folder in the run that closes the task,
  after copying the result lists into the report's evidence.

## Dedicated mode (owner, 2026-12-08)

The owner can free smarty for builds by moving inference to luthic. **Only the owner starts or stops it**; agents
never stop the model server, and still never touch luthic (an agent whose model is served from luthic only talks
to it through the endpoint the owner configured).

While smarty has no model server: `DEDICATED=1 tools/build.sh ...` builds at 12 jobs in a 24 GB scope, and refuses
to start under 30 GB available, so if the model server is back (it holds ~50 GB) the build doesn't start. Two
dedicated builds fit side by side (2 x 24 GB in ~58 GB). Everything else in rule 1 stays: the scope, nice 19, stop
and report on an OOM kill inside the scope. A build already running in shared mode keeps its 4 GB scope: let it
finish rather than kill it mid-package.

## One-time setup (done once, by a separate Hermes tab; result in `workshop/reports/smarty-setup-<date>.md`)

- Facts: `ssh smarty 'uname -a; nproc; free -g; df -h ~; head -3 /etc/os-release; uptime'`.
- Tools: `ssh smarty 'for t in make gcc g++ git rsync cpio unzip bc file wget python3 perl tmux patch flock which; do command -v $t >/dev/null || echo MISSING $t; done'`.
  Missing ones go to the owner as one `sudo apt-get install -y ...` line (Debian/Ubuntu names as in
  `docs/BUILDING.md`), plus `qemu-user` only if `qemu-i386` is wanted outside Buildroot's own.
- Seed the download cache once from the Pi: `ssh smarty mkdir -p Build/dl && rsync -a ~/Build/Personal/dl/ smarty:Build/dl/`
  (read-only on the Pi side).
- Each lane: `ssh smarty 'mkdir -p ~/Build/<lane>/build-logs && cd ~/Build/<lane> && git clone --depth 1 --branch 2026.02.3 https://gitlab.com/buildroot.org/buildroot.git'`,
  mirror the repo (rule 3), then `ssh smarty '~/Build/<lane>/xweetx/tools/apply-buildroot-patches.sh ~/Build/<lane>/buildroot'`
  (idempotent: skips what is applied, applies what is missing, refuses a drifted tree; the build
  tools run it themselves before every build — A-53 item 1).
