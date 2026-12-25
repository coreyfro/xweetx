# N20 — v0.1 clean-room rebuild: result GREEN, release reproducible from the repo alone

**Run:** 2026-12-16 ~11:30 PST (cron-1130) · **Verdict: N20 done.** The repo at mirror HEAD
`50d1d0b` rebuilds the v0.1 candidate with a functionally identical payload to `c1ddc867`.
Every difference found is explained below; none touches the functional payload.

## What N20 was for (A-87)

Prove the release builds from the repository alone: a FRESH (clean-room) v02chat build — output
tree wiped, fresh toolchain, no state from N17's tree — then compare the result against the
preserved `c1ddc867` baseline by package list + rootfs file list + sizes (not bit-identity),
explain every difference, run the no-keys check, and preserve only if it differs.

## Build facts

| | |
|---|---|
| Launched | 2026-12-16 10:53:39 PST, smarty tmux `n20`, `FRESH=1 DEDICATED=1` (`-j12`, MemoryMax 24 G scope, 59 GB avail at launch) |
| Source | Pi checkout mirrored to smarty, mirror HEAD `50d1d0b` (guard: ancestor-of-HEAD checked at launch; the three commits after it — `31fb7fb`, `c63c98a`, `737d4ec` — are status/docs only; `git diff 50d1d0b..HEAD -- configs/ board/ scripts/ tools/ patches/` is empty, so the build inputs equal current HEAD's) |
| Finished | `build.sh exit 0` 11:36:17 PST (42 min 38 s); inline postcheck rc=0 11:36:21 |
| Log | smarty `~/Build/Apps/build-logs/n20-v02chat-20261216.log` (~35.8 MB) |
| Baseline | `c1ddc867` snapshotted PRE-wipe → smarty `~/Build/Apps/build-logs/evidence-n20-baseline-c1ddc867/` (target-files 7599 entries, packages 448, config.built, symlinks, rootfs tar, image shas) |
| New candidate | `beetx-v02chat-xo1.img` sha256 `04c494ba9a26e897dc86aee0b1833d2fc477c688cfe1620a355dc96331e074f0` (sha8 `04c494ba`), **2,017,460,224 B — byte-identical size to `c1ddc867`** |
| Preserved | smarty `output/sdimage-v02chat-04c494ba/` (+ `SHA256SUMS`, `sha256sum -c` re-run OK in-dir) — preserved because the manifest differs (see below); the unsuffixed dir stays untouched |
| Image parts | `rootfs.tar` `182a7808…`, `rootfs.ext2` `bfd3701f…` (baseline rootfs.tar `3ed9fceb…`; bit-identity never required for this row) |

## Build-time verification (all from the log)

* check-elf: `xo1: scanned 568 ELF files; SSE problems: 0; half-float imports: 0; 3DNow! instructions: 0` — same count as N17.
* import probe: OK · chat-stack probe: OK (`telepathy/gabble-0`) · ssl probe: OK (OpenSSL 3.6.2).
* kernel config check ok (`linux-6.18.66/.config`): MSR, IOPL/IOPERM, DEVMEM, STRICT_DEVMEM on; IO_STRICT off.
* N10 no-keys: `PASS: check-no-keys: ALL PASS` before genimage (a violation aborts the image).
* Postcheck: packages 448 vs 448 (diff 0 lines) · symlinks 1058 vs 1058 (diff 0 lines) ·
  rootfs 7599 → 7598 files, **added=0, removed=1, size-changed=27** · SHA256SUMS OK.

## Every difference, explained

### 1. Config (normalized diff: exactly one added line)

`# BR2_PACKAGE_SUGAR_TOOLKIT_GTK3_CYTHON is not set`

A Kconfig symbol that entered the tree with the compiled-Sugar (v02cy) work **after** N17's
`.config` was generated; its only consumer-side reference is
`board/common/sugar-v02cy.fragment` L19 (`=y`). v02chat does not select it — the line IS the
proof it is unset. Inert: the package list is identical and the payload identical (below).
Everything else in the normalized config is unchanged since N17.

### 2. Rootfs: removed=1 — `tmp/n17test.pdf` (69 B)

Leftover from N17's manual Read test, shipped inside the `c1ddc867` image. Not present in the
clean rebuild. The clean image is strictly cleaner; this is the only path-set difference in the
entire rootfs (added=0).

### 3. Rootfs: size-changed=27 — all `.files-list*` install-snapshot bookkeeping

All 27 are `.files-list.before` / `.files-list-host.before` / `.files-list-staging.before`
under the nine activity dirs (Calculate, Chat, Maze, Memorize, Paint, Read, Terminal,
TurtleBlocks, Write) — point-in-time rollback snapshots of the install tree that
sugar-toolkit-gtk3 writes into each activity dir at install time. Their contents
(`mtime:inode:mode:size,path` lines) are inherently build-dependent: timestamps, inodes and the
exact set of files landed in the target tree at capture moment all vary between builds.

The deltas are byte-identical across all nine activities (+73 B / +7,367 B / +76,171 B) and
trace to ONE staging-state difference: the **shared-mime-info** package's 877 files
(`usr/bin/update-mime-database`, `usr/share/locale/*/LC_MESSAGES/shared-mime-info.mo`, spec
data) had landed in the target tree before all nine activity snapshots were captured in the new
build, whereas in N17's build they landed after — a parallel `-j12` install-ordering difference.
Verified two ways on smarty (path-set comparison of the extracted baseline snapshot vs the new
one): `only-new = 877` (every path shared-mime-info), `only-base = 0`.

**These are NOT final-rootfs differences.** Both rootfses ship shared-mime-info identically in
the end (39 mime-named files each; the whole-file join shows 0 added paths). The delta lives
purely inside the shipped bookkeeping snapshots.

### 4. The size arithmetic closes exactly

9 × (73 + 7,367 + 76,171) B = **+752,499 B** (snapshot growth)
− 69 B (`tmp/n17test.pdf` removed)
= **+752,430 B** = observed total change (336,842,501 → 337,594,931 B). No unexplained bytes.

## Verdict

N20's purpose is met: **v0.1 reproduces from the repository alone.** The clean rebuild's
functional payload (packages, symlinks, every binary/library/activity/config path) equals
`c1ddc867`'s; the only deltas are build-order metadata inside activity rollback snapshots and
the removal of one 69-byte test leftover.

## Flagged for the architect (decision is R1's — rows untouched)

`04c494ba` is *strictly cleaner* than `c1ddc867` (no test leftover; otherwise equivalent, same
byte size). Whether the release subject — and the O12 card-write line + `workshop/RELEASE-v0.1.md`,
which both name `c1ddc867` — stays or switches to `04c494ba` is the architect's call (same
category as D20's R1 flag about `adeb4552…`). Nothing was repointed: O12, R1 and
RELEASE-v0.1.md untouched.

## Evidence paths

* smarty `~/Build/Apps/build-logs/evidence-n20-20261216-113617/`: `config.diff`,
  `packages.diff` (0 B), `target-added.txt` (0 B), `target-removed.txt`,
  `target-size-changed.txt`, `target-files-new.txt`, `symlinks-new.txt`,
  `image-shas-new.txt`, `packages-new.txt`.
* smarty `~/Build/Apps/build-logs/evidence-n20-baseline-c1ddc867/`: pre-wipe baseline
  (target-files, packages, config.built, symlinks, rootfs tar, image shas).
* Preserved image: smarty `output/sdimage-v02chat-04c494ba/` (+ SHA256SUMS).

## Cleanup + side notes

* tmux `n20` killed after completion (rule 7); smarty idle afterwards (verified by PID — a
  first `pgrep` read said "still running", which was the pgrep self-match-on-the-ssh-wrapper
  pitfall, not the build).
* TASKS board: N20 status value `in-progress` (set last run) is not a valid board value —
  corrected to `doing`, then `done` with this report as evidence.
* Card probed once this run: .152 up (ping OK) but SSH auth still refused → O12 remains the
  one unblock (A-69: owner-task line only; auth untouched).