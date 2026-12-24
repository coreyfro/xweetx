# N3 run report — next xo4v02 build GREEN: CANDIDATE sha fe19ad9d… (Instruction 44 board)

**Run — 2026-12-14 ~21:30-21:45 PST (cron-2130).** N3 per workshop/TASKS.md = the next xo4v02 build
(same delta set as N2: F2 turtleart GTK3 clipboard fix, python3 0014 lazy `_colorize`,
nmcli/nmtui cfad9a9); `output/sdimage-xo4` (40355d84…, the first-boot image) never touched.
Launched by cron-2030 at ~20:50 PST (tmux `n3-xo4v02` on smarty, `~/launch-n3-xo4v02.sh`,
FRESH=1 DEDICATED=1); this run verified completion, re-ran the post-build checks independently,
and closes the row.

## 1. Result

- **Image:** `~/Build/Apps/buildroot/output/sdimage-xo4v02/beetx-v02-xo4.img`
  (2,017,460,224 bytes on disk — same partition layout as the 06491f01 build),
  written 2026-12-14 21:21 PST (smarty fs times; log ends 21:21:49).
- **NEW sha256 (CANDIDATE): `fe19ad9dba4ca4b4fcc24d0a8f09097aeb0a6678b36c9f07fb92c394b4a57d00`**
  — `sha256sum -c SHA256SUMS` run INSIDE `output/sdimage-xo4v02/` this run: OK.
- Kernel build dir: `output/xo4-v02/build/linux-6.18.66`; post-image DTB step applied
  (`zImage.mmp3-olpc-xo-4: fixed: header end … DTB 16406 bytes now loaded`).
- Cosmetic: the mk-xo4-sdimage.sh summary line prints "(357M)" while the image is 1.9 GB on
  disk; the checksum is authoritative and matches. Not chased (tool cosmetic, rule 3).
- **CANDIDATE only.** The owner's XO-4 Sugar write line stays `06491f01…` (preserved at
  `output/sdimage-xo4v02-06491f01/`, N1) until this candidate gets its own smoke test.
  The XO-1 candidate (N2, `7b31ad27…`) and the 43701aae write line are unaffected.

## 2. What it carries (vs the 06491f01 build)

- F2: TurtleBlocks GTK3 clipboard fix (A-58/A-59).
- A-60: python3 `0014-traceback-import-_colorize-lazily.patch`.
- A-58 addendum (cfad9a9): `nmcli` + `nmtui` (BR2_PACKAGE_NETWORK_MANAGER_CLI+TUI in xo4_defconfig).
- FRESH=1 was guard-required: cfad9a9 postdates the 06491f01 build's recorded `.config.built`
  (config-drift guard exits 5 on incremental); a fresh build makes the A-60 dirclean set
  (turtleart + network-manager + python3) implicit (launch script header records this).

## 3. Checks (all green)

From the build log (`~/Build/Apps/build-logs/xo4v02-n3-candidate-20261215.log`, 263,982 lines):

- check-elf xo4 gate (in build-xo4.sh): `xo4: scanned 560 ELF files; newer-than-ARMv7: 0` -> **PASS**
- post-image script ran (DTB fix above); fragment survival check passed earlier in the log
  (CONFIG_ARM_APPENDED_DTB=y redefined by board/xo4/linux.fragment as intended).
- sdimage step completed: boot.vfat + xo-home.ext4 + xo4-root partitions, MBR written,
  SHA256SUMS + BOOTFILES.sha256 written; image self-contained (no resize step).
- Error grep over the whole log: only compiler warnings/deprecation noise (telepathy-salut/
  gibber deprecated-API warnings, autoconf probes) — no build failure, no exit-nonzero step.

Post-build gates — the launch script ran them into the tmux pane, and the pane is gone with
the session (SAME pitfall as N2): **re-run independently this run on smarty**:

- A-60 pyc marshal check on `output/xo4-v02/target/usr/lib/python3.14/traceback.pyc`:
  `marshal.loads(data[16:])`, `'_colorize' in code.co_names` -> **PASS** (no module-level
  reference; smarty Python 3.14).
- `nmcli` present at `target/usr/bin/nmcli`, `nmtui` at `target/usr/bin/nmtui` -> **PASS**.
- Note: xo4 has no import-probe equivalent (no qemu user-mode in the host tree; recorded gap,
  A-50 — stated by the build itself).

## 4. Preservation state re-verified this run (N1 still intact)

Run from INSIDE each preserved dir (pitfall: `sha256sum -c /abs/path/SHA256SUMS` from another
cwd produces spurious "could not be read"/"did NOT match" warnings — the listed files are
relative):

- `output/sdimage-xo4v02-06491f01/`: `beetx-v02-xo4.img` = `06491f01…4f1` -> **OK**
- `output/sdimage-v02chat-43701aae/`: `beetx-v02chat-xo1.img` = `43701aae…3087` -> **OK**
- `output/sdimage-xo4/` (first-boot image dir) exists, untouched.
- smarty disk: 70 GB free on /home after the build.

## 5. Follow-ups

- Mirror bundle-sync (deferred while the build ran) executes after this commit's push.
- N4 (P3's v02cy build step) stays blocked on D-c (Pi compile survey) per the board.
- This candidate needs a smoke test before the owner's XO-4 Sugar write line repoints at it
  (board: the XO-4 lane X-items sit behind O2/O3 owner writes; nothing Hermes-side is queued
  on this sha today).