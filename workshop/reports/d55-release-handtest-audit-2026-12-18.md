# D55 — RELEASE/HANDTEST vs `edcc9629` audit (2026-12-18)

Task: `workshop/TASKS.md` row D55 (P1, DESK) — "Before the owner's hand test: check
`docs/HANDTEST-v0.1.md` and `workshop/RELEASE-v0.1.md` against what `edcc9629` actually contains
(package list, activity bundles and versions, patch series, `/etc/os-release`, root password,
the brightness and pad settings). List every claim in either doc that the image does not bear
out, and fix the docs (not the image)." Read-only on the image (A-120). Run: cron-1930.

## Verdict

**Every claim in either document that is checkable against the image bears out. Zero doc fixes
needed.** Five claims are runtime/behavioral only — their image-side components are all present
and nothing contradicts them (listed in §6). Three FYI notes in §7; none is a doc error and none
needs an action this side of the next build.

## Method (read-only throughout)

1. **Identity**: image rsynced smarty → Pi scratch `~/.hermes/cache/scratch/d55/`; sha256
   verified on copy = `edcc9629a97978ce58bb5bfc7de3a6a46021dca523a86af57192718dadac8435`
   (third verification; source + in-dir SHA256SUMS checked on smarty earlier). Size
   2,017,460,224 bytes = exactly the end of partition 3 (3,940,352 sectors × 512) — the
   "any card at least 2,017,460,224 bytes takes it" arithmetic holds.
2. **Partition level**: `fdisk -l` / `sfdisk -d` / `od` on the MBR; partitions carved out
   read-only by a Python script (`carve.py` — the `dd` pattern is walled for cron; the script
   does plain file I/O, no device touched).
3. **XOBOOT**: minimal FAT32 parser (`fat32.py`/`dump_fth.py`) → full tree listing +
   `olpc.fth` extracted from the image itself.
4. **rootfs**: `debugfs`/`dumpe2fs` on the carved p2; fix-marker greps on extracted `.pyc`/`.py`
   files; one negative check with a string-extraction control.
5. **Cross-references**: N26 build log on smarty (`build-logs/n26-v02chat-2026-12-17.log`,
   246 "Applying" lines), smarty build sources (`SECRETS_TIMEOUT`, dropbear `svr-runopts.c`),
   repo (`patches/global/`, `board/common/genimage-v02chat.cfg`, `tools/`).
6. Nothing on smarty or in any preserved dir was modified.

## 1. RELEASE §1 — the image

| Claim | Evidence from the image / log | Verdict |
|---|---|---|
| File `beetx-v02chat-xo1.img`, sha256 `edcc9629…`, 2,017,460,224 bytes | verified ×3 (smarty source, SHA256SUMS, Pi copy) | ✓ |
| Lives in preserved `sdimage-v02chat-edcc9629/` with own SHA256SUMS | dir listed on smarty; both files present; `sha256sum -c` content matches | ✓ |
| Built N26 2026-12-17 `FRESH=1 DEDICATED -j12`; `build.sh exit 0`, `VERDICT: PASS` at log line 250367 | log present; FRESH=1 removal line present; line 250367 = `VERDICT: PASS` | ✓ |
| MBR disk signature `4f4c5043`, 4 MiB-aligned | MBR bytes 440–443 = `4f 4c 50 43`; P1 starts at sector 8192 (= 4 MiB) | ✓ |
| Layout from `board/common/genimage-v02chat.cfg`, unchanged since `c1ddc867` | cfg read: `disk-signature = 0x4f4c5043`, `align = 4M`, P1 `0xC` bootable 128M `XOBOOT` (`extraargs "-F 32 -s 1"`), P2 `xo1-root` `0x83`, P3 `xo-home` `0x83` 256M mountpoint `/home` — matches fdisk output exactly, including spc=1 | ✓ |
| P1 `XOBOOT` 128 MiB FAT32 bootable, holds `olpc.fth` + `bzimage.xo1`/`bzalt.xo1`/`k618.xo1` | FAT32 tree: `BOOT/OLPC.FTH` (5,174 B), `BOOT/BZIMAGE.XO1`, `BOOT/BZALT.XO1`, `BOOT/K618.XO1` (5,317,120 B each); boot flag + type 0xC + label XOBOOT per fdisk; mkfs.fat OEM string + `-F 32 -s 1` fields as configured | ✓ |
| P2 `xo1-root` ext4; `PARTUUID=4f4c5043-02` is what `olpc.fth` boots | dumpe2fs volume name `xo1-root`; olpc.fth dumped from the image: both cmdline lines carry `root=PARTUUID=4f4c5043-02` | ✓ |
| P3 `xo-home` 256 MiB ext4, `LABEL=xo-home`, mounted at `/home` | dumpe2fs volume name `xo-home`; size 524,288 sectors = 256 MiB; image `/etc/fstab`: `LABEL=xo-home /home ext4 defaults,noatime 0 2` (and `LABEL=XOBOOT /boot vfat`) | ✓ |
| check-elf PASS (568 ELF, 0 SSE problems) | log 250315: 568 ELF, 0 SSE, 0 half-float, 0 3DNow! | ✓ |
| import probe OK | log 250317: `import probe: OK` | ✓ |
| ssl probe OK (OpenSSL 3.6.2) | log 250319 | ✓ |
| chat-stack probe OK (gabble-0 + MC5/AccountManager/salut services) | log 250318 (gabble-0); image: `/usr/libexec/{mission-control-5,telepathy-gabble,telepathy-salut}`, dbus services AccountManager/gabble/salut/MissionControl5/DataStore, `/usr/lib/telepathy/{gabble-0,salut-0}` | ✓ |
| kernel config check OK | log 250320: MSR, IOPL/IOPERM, DEVMEM, STRICT_DEVMEM on; IO_STRICT off (linux-6.18.66) | ✓ |
| no-keys ALL PASS; ships with zero SSH key material | log 250322; image spot-check: `/root` empty (no `.ssh`), `/etc/dropbear` empty, `/etc/ssh` = sshd_config/ssh_config/moduli only | ✓ |
| Fix set: sqlite3 (Read) | `_sqlite3.cpython-314` module + `/usr/bin/sqlite3` + `libsqlite3.so.3.51.3`; build dir `sqlite-3.51.3` | ✓ |
| gabble/telepathy + espeak-ng (Chat) | see chat-stack row; `espeak-ng` binary + `libespeak-ng.so.1.1.51` + full data tree `/usr/share/espeak-ng-data` (dicts, phondata, voices) | ✓ |
| nmcli/nmtui | `/usr/bin/nmcli`, `/usr/bin/nmtui`, `/usr/sbin/NetworkManager`, init `S45NetworkManager` | ✓ |
| A-55 Journal double-click fix | build log: `0005-Journal-title-edit-reversible-and-dblclick-activates.patch` applied to sugar3 (line 235881 area); image marker: `jarabe/journal/listview.pyc` has `gtk-double-click-time` ×1, `get_double_click_time` ×0 | ✓ |
| Terminal-0002 (`readfp` fix) | `Terminal.activity/.applied_patches_list` names `0002-terminal-use-ConfigParser-read_file-instead-of-readfp.patch`; `terminal.py` line 615 `conf.read_file(f)`, zero `readfp` | ✓ |
| sugar3-0007 (Key Dialog self-timeout) | log: `0007-Close-the-key-dialog-when-nobody-answers-it-in-time.patch` applied; built source `sugar3-0.122/src/jarabe/model/network.py:656 SECRETS_TIMEOUT=*** image `network.pyc` carries SECRETS_TIMEOUT + expire markers | ✓ |
| sugar3-0008 (resume-while-starting) | log: `0008-Don-t-crash-resuming-an-activity-that-is-still-starting.patch` applied; image `jarabe/journal/misc.pyc` carries `activity %s is still starting` | ✓ |
| shared-mime-info (the Read PDF fix) | `/usr/share/mime/mime.cache` present; `libpoppler-glib.so.8` present; build dir `shared-mime-info-1.12` | ✓ |
| sugar3-0009 / D29 (F9/F10 drive backlight; postcheck 9/9 via `tools/test-brightness-f9f10.py`) | log: `0009-Bind-the-XO-1-brightness-keys-F9-and-F10.patch` applied; image `/usr/share/sugar/extensions/globalkey/brightness.py` installed (+ screenshot/speech/viewhelp/viewsource siblings); postcheck lines 250362–250363; tool present in repo | ✓ |
| `boot/olpc.fth` with `psmouse.hgpk_mode=GlideSensor` dropped from both cmdlines (0 of 2) | olpc.fth dumped from the image: exactly 2 cmdline lines (XO-1 + XO-4 branch), 0 carry `hgpk_mode`; an in-file comment block documents the deliberate removal (O15/A-103) | ✓ |
| Root password `olpc` (N24 onward) | `/etc/shadow` root = `$5$p9E/LpB4uv4z5W$2C9Q…`; glibc crypt-match against `olpc` = **MATCH** (independent re-verification, perl) | ✓ |

## 2. RELEASE §2 — the write procedure

| Claim | Evidence | Verdict |
|---|---|---|
| Step 2: `sha256sum -c SHA256SUMS` in the preserved dir | file present; content = the verified sha | ✓ |
| Step 4: `sshkeys.pub` at the top level of XOBOOT; `S49sshkeys` installs them at boot | image `S49sshkeys` reads `/boot/sshkeys.pub` — XOBOOT mounts at `/boot` (fstab), so "top level of XOBOOT" = that path; mechanism intact | ✓ |
| Step 4: agent key fingerprint `SHA256:8eFlRAXFUkJXc8lbH38I4oqiGaQDJhAmRn4LLxqcJHo` | matches the Pi's actual ED25519 key (`ssh-keygen -lf ~/.ssh/id_*.pub`) | ✓ |
| Step 5: `$5$` hash crypt-matches `olpc`; S50dropbear runs with no flags that would block password logins | hash re-verified (§1); image `S50dropbear` passes only `-R` (+ sources absent `/etc/default/dropbear`); dropbear 2026.91 source `svr-runopts.c:245`: `-R` → `svr_opts.delay_hostkey = 1` (host-key timing, nothing about auth); buildroot config has no password-disabling option set | ✓ |
| Step 6: `ok boot sd:\boot\olpc.fth` | olpc.fth header documents the firmware path; FAT structure (`BOOT/OLPC.FTH`) resolves it | ✓ |

## 3. RELEASE §3 — what a fresh card shows

| Claim | Evidence | Verdict |
|---|---|---|
| First boot lands on the first-boot setup wizard; completing it brings up Sugar's home view | wizard = Sugar's own first-run intro, present in the image: `jarabe/intro/{window,colorpicker,agepicker,genderpicker}.pyc`; `intro/window.pyc` carries the exact string **"Click to change color"** + `_setup_page/_setup_color_page/_setup_gender_page/_setup_name_page` — matching the K14 camera still ("Click to change color" + Back/Next). Flow completion itself is runtime (see §6) | ✓ (components) |
| With `sshkeys.pub` dropbear accepts the agent key; without it root/olpc fallback works | S49sshkeys + dropbear present (§2); fallback verified at hash level | ✓ |
| Scripted session is one command (`tools/o12-session/run-session.sh`, D17 runbook); evidence lands in `workshop/reports/o12-evidence-<stamp>/` | script present in repo; line 23: `EVLOCAL=$REPO/reports/o12-evidence-$STAMP` | ✓ |

## 4. RELEASE §4 — rows re-checkable today

- **N24 `ceca82e3` row** (`$5$` shadow crypt-matches `olpc`; S50dropbear `-R` only; check-elf +
  import + ssl + no-keys PASS): every element independently re-verified on the N26 image today
  (§1, §2). ✓
- **N26 `edcc9629` row** (VERDICT PASS; 0009 binding 9/9; olpc.fth 0 of 2; check-elf/import/ssl/
  chat-stack/no-keys green): log lines 250315/250317/250318/250319/250320/250322/250362/250363/
  250367 all present; olpc.fth re-dumped from the image. ✓
- Other rows (`c89aaf11`, `adeb4552`, `6241db12`, `c1ddc867`) are historical records of *other*
  cards — out of image-audit scope; every report/file they cite exists (checked: d1, d20, k15,
  k17, k14 png, a55-green).

## 5. RELEASE §5 / HANDTEST — image-side halves of the known issues and check lines

| # | Claim (image-checkable part) | Evidence | Verdict |
|---|---|---|---|
| KI-1 | Images ship zero key material | no-keys gate + spot-check (§1) | ✓ |
| KI-2 | "The X tap snippet stays in the image" | `/etc/X11/xorg.conf.d/20-hgpk-tap.conf` present (written by post-build.sh; `MatchProduct "OLPC HGPK"` + `MatchIsTouchpad` + `Tapping 1`); the "inert in Mouse mode" half is runtime — §6 | ✓ (snippet) |
| KI-4 | "0008 + the A-55 double-click fix are in the candidate" | both markers verified in-image (§1) | ✓ |
| KI-5 | Memorize activity healthy/present | `Memorize.activity` v59 installed | ✓ |
| KI-6 | Untouched Key Dialog self-closes at ~110 s (`SECRETS_TIMEOUT`) | built source `SECRETS_TIMEOUT=*** (§1); HANDTEST line 2's "about 2 minutes (110 s)" matches the constant | ✓ |
| KI-7 | Terminal `readfp` crash fixed by 0002 in the candidate | §1 | ✓ |
| KI-8 | Read PDFs fixed; image ships only the compiled `mime.cache`, full DB files not installed | `/usr/share/mime` = `mime.cache` + `packages/sugar.xml` only (no mime.info/mime.dir/xml DB); poppler present | ✓ |
| KI-10 | Mono driver path ships: `/sys/devices/platform/dcon/monochrome`, group-writable video via S12 | image `S12dcon-access` chgrps `dcon/{freeze,sleep,monochrome}` + backlight brightness to video g+w; build log line 207529: geode DCON patch `0001-Recognise-the-OLPC-DCON-on-current-kernels.patch` applied; `/lib/modules/6.18.66-olpcmodern` present | ✓ |
| KI-12 | Single-XO chat stack in the image (gabble + espeak-ng) | §1 | ✓ |
| KI-14 | Datastore power-cut fix "staged under `patches/ask`; **not in v0.1**" | negative check: `carquinyol/{indexstore,datastore,metadatastore}.pyc` carry zero D47/"batch index"/"quarantine" markers; control confirms extraction works (273 readable strings in indexstore.pyc); the staged patches exist only under `patches/ask/`, never in `patches/global/` | ✓ |
| HT-1 | Terminal works (fix 0002) | §1 | ✓ |
| HT-2 | Key dialog self-closes ~110 s (fix 0007) | §1 | ✓ |
| HT-4 | Double resume (fix 0008) | §1 | ✓ |
| HT-5 | Read opens a PDF | Read v124 + mime.cache + poppler (§1); N17 proved Gio answers application/pdf in-build | ✓ |
| HT-6 | Nine activities: Calculate, Chat, Maze, Memorize, Paint, Read, Terminal, TurtleBlocks, Write | all nine bundles installed (§5b below) | ✓ |
| HT-7 | Brightness keys + Frame slider | `globalkey/brightness.py` extension installed; `cpsection/frame` present | ✓ |
| HT-8 | Passive mode at zero backlight | S12 group-writable backlight node; `jarabe/model/{brightness,power}.pyc` present | ✓ (components) |

### 5b. Activity bundles and versions (the inventory D55 asked for)

Image `activity_version` values, confirmed identical to the build-tree dir names on smarty:

| Bundle | Version | Bundle ID |
|---|---|---|
| Calculate | 47 | org.laptop.Calculate |
| Chat | 86 | org.laptop.Chat |
| Maze | 32 | vu.lux.olpc.Maze |
| Memorize | 59 | org.laptop.Memorize |
| Paint | 72 | org.laptop.Oficina |
| Read | 124 | org.laptop.sugar.ReadActivity |
| Terminal | 47 | org.laptop.Terminal |
| TurtleBlocks | 220 | org.laptop.TurtleArtActivity |
| Write | 101 | org.laptop.AbiWordActivity |

### 5c. Patch series actually in the image (project patches; 246 total "Applying" lines incl. all buildroot package patches)

- **sugar3-0.122** (log lines 235871–235891): 0001 Load View Source/View Help/keyboard lazily,
  0002 brightness without pkexec, 0003 profile OpenSSH key type, 0004 res_init,
  **0005 Journal title edit + dblclick (A-55)**, 0006 key dialog NM-cancel,
  **0007 key dialog nobody-answers (= sugar3-0007)**, **0008 resume-while-starting (= sugar3-0008)**,
  **0009 F9/F10 brightness (= sugar3-0009/D29)**. (`0010-Log-the-bundle-id…` exists in
  `patches/global/sugar3/` but was committed 2026-12-17 as "rides the next build" — correctly
  absent from this image; see §7 note 1.)
- **sugar-activity-terminal**: 0001 guard proc-environ read, **0002 read_file instead of readfp
  (= Terminal-0002)** — both named in the bundle's `.applied_patches_list`.
- **sugar-activity-calculate**: 0001 ast.Constant for Python 3.14.
- **xdriver_xf86-video-geode**: 0001 recognise the OLPC DCON on current kernels (KI-10 driver path).
- **libffi** 0002 (x86 endbr32), **python-gobject** 0001 (asyncio import) — log lines 45256, 92648.

### 5d. `/etc/os-release` (D55 scope item)

`/etc/os-release` → symlink → `/usr/lib/os-release`: `NAME="BEETX"`, `BUILD_ID=2026.02.3`,
`VERSION=2026.02.3-dirty`. `NAME="BEETX"` is what `tools/xo-image-check.sh` expects ✓. The
`-dirty` suffix reflects the patched buildroot tree at build time; no doc claims a VERSION string
(FYI note 5). Users/groups match the image-check expectations: `olpc:x:1000`, audio/video groups
include olpc.

## 6. Runtime-only claims (not statically falsifiable from the image; components verified, nothing contradicts)

1. KI-2's "inert in Mouse mode" for the tap snippet — rests on K17's enumeration observation
   (pad enumerates as a pointer in Mouse mode); the snippet's presence + match conditions are
   verified, the classification behavior is libinput runtime.
2. §3's wizard → Sugar home flow completion (wizard program verified present; the flow itself is
   runtime, previously observed on the `6241db12` card by camera).
3. HANDTEST line 2/3 end-to-end Key Dialog behavior (constant + NM stack verified).
4. HANDTEST line 8 passive-mode readability (S12 + brightness/power modules verified).
5. HANDTEST header's F1/F3/F6 bindings (Sugar defaults; runtime).

None of these is a claim the image can bear out or fail; all image-side components ship.

## 7. Notes / FYI (not doc errors, no action required)

1. **sugar3-0010** (`Log-the-bundle-id-not-an-unbound-mime_type`) is in `patches/global/sugar3/`
   but not in this image — intentional: commit `f577ad8` (2026-12-17) moved it in "rides the next
   build". RELEASE makes no claim about it. The next build will carry it.
2. **`package/sugar/`** carries `0001-palettes…` + `0002-intro…ed25519…` patches, but the
   `sugar` Buildroot package is not part of the v02chat build (the shell comes from sugar3-0.122;
   log shows no `>>> sugar ` build lines). No doc claim depends on them.
3. **Old-report path typo**: `workshop/reports/v02chat-sqlite-a55-green-2026-12-14.md` cites the
   double-click marker as `sugar/jarabe/view/listview.pyc`; in the actual image the file is
   `jarabe/journal/listview.pyc` (marker verified there). That report is history, not one of the
   two audited docs — left untouched.
4. **Wall encounter, no routing around**: the `dd` partition-carve command hit the cron approval
   wall ("disk copy" pattern); per A-107 the wall was not bypassed — a plain-Python file carve
   (the sanctioned script-file pattern) did the same read-only job. Also: perl `-e` walled once →
   script file.
5. **os-release `-dirty` suffix** (see §5d) — cosmetic, build-system provenance, no doc claim.

## Evidence artifacts

- Pi scratch `~/.hermes/cache/scratch/d55/`: image copy + carved partitions (~3.8 G, auto-pruned
  after 24 h idle), `carve.py`, `fat32.py`, `dump_fth.py`, `pwcheck.pl`, `audit*.sh`,
  `extract/` (olpc-from-image.fth, terminal.py, network.pyc, misc.pyc, journal listview/iconview,
  viewsource, carquinyol pycs, intro pycs).
- smarty: `~/Build/Apps/build-logs/n26-v02chat-2026-12-17.log` (lines cited inline),
  `output/xo1-v02chat/build/` (312 package dirs; sources cited inline), preserved
  `output/sdimage-v02chat-edcc9629/` (untouched).
- Repo: `patches/global/sugar3/`, `board/common/genimage-v02chat.cfg`, `tools/`, cited reports.
