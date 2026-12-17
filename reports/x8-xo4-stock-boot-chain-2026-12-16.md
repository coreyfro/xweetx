# X8 — How the stock XO-4 13.2.11 build boots, and the smallest test-stick change that tells H1 apart

X8 (P2 DESK, A-87), run 2026-12-16 ~20:00–20:45 PST (cron-2000 lane). Desk-only: read of
the official-release artifacts on smarty (`~/Build/Apps/artifacts/xo4-stock-13.2.11/`),
our repo's boot chain, and the O2/M0/X4/X5 records. No card contact (lane frozen per A-96),
no builds, no writes outside the Pi scratch dir. Feeds **N21** (test sticks) and the
architect's T1/T2 interpretation plan (X5 §5).

## 0. Deliverable up front

**The stock contract is the mirror image of ours:** the stock kernel carries **no device tree
of its own** (plain zImage, header covering the whole file, zero DTB bytes) and **carries its
console in the kernel image** (`CONFIG_CMDLINE` built in, `CMDLINE_EXTEND=y`), with the
handover script deliberately passing an **empty** boot-file. It therefore runs entirely on
the **firmware-provided tree**. Ours is the opposite on both axes: appended DTB carries the
board description *and* every bootarg; nothing is baked into the image.

**Smallest test-stick change that can tell H1 apart (named for N21, architect's call —
it includes one kernel-source line):** *"Stick C — fallback canary"*: our current xo4v02
stick unchanged (proven FAT handoff, our olpc.fth, our rootfs) except the kernel gets
(a) `CONFIG_CMDLINE` replaced with a useful canary string + `CMDLINE_EXTEND=y` (fragment
change only), and (b) one added compatible (`"olpc,xo-cl4"`) in the mach-mmp3 machine-match
table (source change → rule 12). Appended DTB stays. **Any text at all ⇒ the kernel reached
console registration while running on the firmware tree ⇒ the appended DTB never delivered
the bootargs ⇒ H1 confirmed, H3 dead.** Silence ⇒ death before console registration (H3-class
or firmware-tree-fatal) — narrowing, not deciding; T1+T2 split the remainder (§5).

## 1. Evidence base

| Item | Where | Method |
|---|---|---|
| Stock boot partition | smarty `artifacts/xo4-stock-13.2.11/part1-boot.ext4` (64 MiB ext2, label `Boot`) | copied to Pi scratch; `debugfs ls/dump/stat`; inode-level fast-symlink sizes cross-checked against X4 §3 |
| Stock kernel | `vmlinuz-3.5.7_xo4-stock` (3,243,352 B; = `runos4.zip:data.img` per X4 §3) | header decode + DTB-magic scan (script in §7) |
| Stock kernel config | `config-3.5.7_xo4-20160412.0323.olpc.f9af9f7.xz` (in `/boot-versions/23/`) | xz -d + grep |
| Stock handover script | `/boot-versions/23/olpc-3.5.7_xo4-20160412.0323.olpc.f9af9f7.fth` (1,851 B; `olpc.fth` is a 45-char symlink to it) | dumped verbatim (§3) |
| Release metadata | `olpc_build` = "13.2.11 for XO-4 (build 23)"; `README` (versioned-layout docs); `.toc` manifest | read |
| Official USB ISO | `32023o4.usb` (ISO 9660, label `13.2.11 23`) | PVD + root-dir parse (top level = a rootfs-style tree with `boot/`, `bootpart/`; subdirs listed empty by my minimal parser — not pursued, X4 §3 already ruled the ISO out as a dd target) |
| Our chain | `boot/olpc.fth`, `board/xo4/{board.fragment,linux.fragment,mmp3-olpc-xo-4.dts}`, `scripts/zimage-dtb-fix.py`, smarty `output/xo4-v02/build/linux-*/.config`, preserved `output/sdimage-xo4v02-fe19ad9d/boot.vfat` | read + `zimage-dtb-fix.py --check` on the extracted `zimage.xo4` |
| Bench history | O2 row (TASKS.md), `docs/M0-BOOT-TEST.md`, X4 §3/§8, X5 §1–§5 | read |

## 2. What the stock boot partition actually contains

`part1-boot.ext4` top level: `boot` → symlink `boot-versions/23` (16-char target),
`boot-alt` → symlink `boot/alt` (8-char target), `boot-versions/`, `security/state/`,
empty `runin/`, `lost+found`. `/boot-versions/23/`:

```
actos4.zip -> runos4.zip      actrd4.zip        runrd4.zip
bootfw4.zip                   runos4.zip        (runos4.zip contains data.img = the stock zImage, X4 §3)
config-3.5.7_xo4-....xz       initrd-plymouth.img (247,183 B)
jingle.wav                    olpc_build        README
olpc.fth -> olpc-3.5.7_xo4-20160412.0323.olpc.f9af9f7.fth
```

**There is no `vmlinuz` file and no `initrd.img` file anywhere in this partition** (full
listing above; `/security` holds only `state/`, `/runin` empty). The kernel exists only as
`data.img` inside `runos4.zip`. This matters (§4, §6): the stock script's happy path cannot
complete from the recovery image as shipped.

## 3. The stock handover script, walked

Verbatim structure of the 1,851-byte `.fth` (comments abbreviated):

```forth
: set-command-line  ( -- )   " "  to boot-file  ;              \ EMPTY boot-file, on purpose
: set-device-name   ( -- )   /chosen bootpath -> DN             \ device part of where we were loaded from
: set-path-name     ( -- )   alternate? -> "\boot-alt" else "\boot"
[ifdef] require-signatures? ... [else]
   : no-signatures  ( -- )                                     \ unlocked-machine path:
      ['] is-valid ['] fw-valid?  >body token!                 \   every validity check -> true
      ['] is-valid ['] sha-valid? >body token!
      ['] false     ['] has-developer-key? ...                 \   signature enforcement off
      ['] is-leased ['] ?leased      ['] load-from-device ...  ;
[then]
: unlocked-boot
   set-path-name  set-device-name  set-command-line
   " ${DN}${PN}\vmlinuz" expand$ 2dup $file-exists? if
      to boot-device
      " ${DN}${PN}\initrd.img" expand$  to ramdisk
      boot
   else
      2drop  no-signatures  "last:" load-from-list drop        \ FALLBACK: openbios boot-list load
   then ;
unlocked-boot
```

Plus its own comments: *"This script is ignored by locked laptops, because Open Firmware
directly verifies signatures of other files in /boot."* and the dev-kernel pointer
(`olpc-dev-kernel` edits the string in `set-command-line`).

Three consequences:

1. **Happy path (`\boot\vmlinuz` + `\boot\initrd.img`)** is what a *real installed* system
   presents — the kernel RPM installs those files (README: "kernel RPMs will auto-install to
   the right places"). The recovery image does not contain them (§2), so on the T1 stick the
   `$file-exists?` test **fails** and the boot goes through the **fallback**.
2. **Fallback = `no-signatures` + `"last:" load-from-list`** — an openbios boot-list mechanism.
   Its resolution rules are firmware-internal and were not measurable from the image. Corroboration
   that `last:` is a real, used mechanism: the Android olpc.fth Q7P01 ran on this very machine
   (O2, 2026-12-15) used `last:\ramdisk` — and **hung loading its ramdisk** on Q7P01. Two flags
   for T1 interpretation: the fallback's behavior on Q7P01 is unverified, and ramdisk loading on
   this firmware build has one observed hang.
3. **Empty boot-file is deliberate**: the stock kernel does not take its command line from the
   handover at all — it is baked into the image (§4).

## 4. The stock kernel: format, DT strategy, command line

Decoded `vmlinuz-3.5.7_xo4-stock` (3,243,352 B):

| Field | Value | Reading |
|---|---|---|
| 0x24 magic (LE) | `0x016f2818` | ARM zImage |
| 0x28 start (LE) | `0x00000000` | |
| 0x2c end (LE) | `0x00317d58` | **= file size exactly** → per the loader semantics documented in `scripts/zimage-dtb-fix.py` (ofw `cpu/arm/linux.fth`, `init-zimage?`: copies header-declared range 0x28→0x2c to linux-base), OFW copies the **whole file** |
| `d0 0d fe ed` scan | **0 hits in 3.2 MB** | **no appended DTB — not even a stub** |

Config (`config-3.5.7_xo4-20160412.0323.olpc.f9af9f7`):

- `CONFIG_USE_OF=y`, `CONFIG_OF_FLATTREE=y`, `CONFIG_OF_EARLY_FLATTREE=y` — a DT kernel; with no
  appended tree it necessarily runs on **whatever tree the firmware hands it**.
- `CONFIG_CMDLINE="console=ttyS2,115200 console=tty0 selinux=0 fbcon=font:SUN12x22 fb_size=8M
  coherent_pool=64M loglevel=3"` + `CONFIG_CMDLINE_EXTEND=y` — **the console lives in the image**,
  native UART first (`ttyS2`), screen second. No `root=` in the built-in string: root setup is
  the initrd's job (versioned-boot container; X4 §3) — which is also why a missing `initrd.img`
  matters on a faithful stock boot.
- Machine identity: `CONFIG_ARCH_MMP=y`, **`CONFIG_MACH_MMP2_DT=y`**, **`CONFIG_MACH_OLPC_XO_1_75=y`**,
  `CONFIG_CPU_PJ4/PJ4B/V7=y`, `CONFIG_ARM_GIC=y`, `CONFIG_SMP=y`, `NR_CPUS=2`, `CONFIG_SERIAL_PXA=y`.
  **Oddity for the record (architect's):** the official XO-4 release kernel is built as an
  *XO-1.75/MMP2* machine, not an MMP3 one. Empirically it booted real XO-4s on stock firmware, so
  OLPC's 3.5.7 machine code evidently accepts the stock firmware tree (Q7C07 recon: root compatible
  `olpc,xo-cl4` only) — the matching compatible is not verifiable offline. **Implication for T1:**
  a printing stock stick proves the *handover + load path* work on Q7P01; it does **not** prove
  *our* MMP3-only kernel would match the fallback tree (ours matches `marvell,mmp3` alone —
  X5 A7, `mmp3.c:13-16`).
- Default internal boot (M0 recon, Q7C07): firmware `boot-device` =
  `/pci/nandflash@c:\boot\vmlinuz` — **direct kernel load from internal storage; olpc.fth is not
  in the normal path at all** (consistent with §3's locked-laptop comment). The recovery-image
  USB flow is the olpc.fth/auto-run flow.

## 5. Side-by-side with our chain — and one correction to X5 A9

| Axis | Stock 13.2.11 | Ours (xo4v02, `fe19ad9d` era) |
|---|---|---|
| Handover script | versioned `.fth`; happy path absent on recovery image → `last:` fallback (unverified on Q7P01) | `boot/olpc.fth` `om-boot-xo4` — **proven to run on Q7P01 from FAT USB** (found, branch taken, printed, reached `boot`; O2/X5 §1) |
| Kernel file | `vmlinuz`, plain zImage, header 0→filesize | `zimage.xo4`, zImage **+ appended DTB**; header fixed to cover whole file — re-verified this run: `zimage-dtb-fix.py --check` → "OK, firmware loads all 6569198 bytes"; sane-DTB scan: DTB at `0x63fcd8`, totalsize 16,406, ends exactly at EOF |
| Board description | firmware tree only | our appended DTS (root compatible `olpc,xo-4`,`olpc,xo-cl4`,`marvell,mmp3`; machine match needs `marvell,mmp3`) |
| Command line | baked in image (`ttyS2,115200` + `tty0`, EXTEND) | `chosen/bootargs` only: `console=ttyUSB0,115200 console=tty0 root=PARTUUID=4f4c5043-03 rootwait mitigations=off fbcon=font:SUN12x22 loglevel=6 maxcpus=1 clk_ignore_unused`; handover sets boot-file + ramdisk to `" "` |
| Built-in fallback cmdline | the real one (EXTEND) | **correction to X5 A9:** our kernel is **not** bare if the DTB is dropped. `output/xo4-v02/build/linux-*/.config` carries buildroot's mmp2-defconfig default: `CONFIG_CMDLINE="root=/dev/nfs rootfstype=nfs nfsroot=192.168.1.100:/nfsroot/ ip=... console=ttyS2,38400 mem=128M user_debug=255 earlyprintk"` with `CONFIG_CMDLINE_FROM_BOOTLOADER=y` (EXTEND/FORCE unset) → with no bootloader/DT args, that NFS-junk string applies: console on **ttyS2 @ 38400** (internal UART — no connector/cable on the bench per the DTS comment "2026-11-12, no serial cable" and O2), `earlyprintk` on the same invisible UART, `root=/dev/nfs` (dead end), `mem=128M`. X5 A9's "no console and no root at all" is factually wrong; the practical conclusion is unchanged — **nothing in that fallback is observable on the bench**, so the silence triad still cannot split H1/H3 from outside. |
| Serial plan | native `ttyS2` + screen | `ttyUSB0` (USB-serial; needs our tree's USB nodes incl. gpio-148 port power — A11) + `tty0`; `uart3` enabled in DTS (`serial2` alias) but unused in bootargs |

Observability inventory for **any** fallback-scenario test (matters for designing Stick C):

| Channel | In the "DTB dropped, firmware tree" scenario |
|---|---|
| Screen (fbcon) | needs a bindable fb node: our simpledrm expects `simple-framebuffer`-class nodes; the firmware tree's fb node format on Q7P01 is unverified (T2 settles) |
| `ttyUSB0` | needs USB host + port power: firmware tree has USB nodes (Android/recon used USB on this machine) but gpio-148 power state under the firmware tree is unknown |
| LED heartbeat | **our tree only** (leds node) — dead in every fallback scenario (X5 §1 already noted) |
| ramoops | our tree only — dead in fallback scenarios |
| earlycon on `uart3` | works without any DT node (cmdline-driven, fixed silicon address) — but the XO-4 has no accessible internal serial connector on the bench; observing it is an owner hardware action. Strongest possible signal, optional, architect/owner's call |

## 6. What this does to H1, and the named minimal test-stick change

H1 (appended DTB does not reach the kernel → firmware tree → no machine match / no bootargs →
silent stop) remains the best-fit hypothesis; nothing in the image evidence refutes it, and the
stock findings sharpen three things:

1. **T1 (the legacy stock stick, `beetx-v01-xo4-legacy.img` `a7b37ad5…`) carries two unverified
   links**: (a) Q7P01's ability to read/auto-run an **ext2** USB boot partition (our proven
   handoff was FAT32); (b) the opaque `last:` fallback — the recovery image has no `\boot\vmlinuz`
   and no ready `initrd.img` anywhere, so a *faithful stock happy-path* boot is **not constructible
   from this image** without the stock OS's own install tooling. Do not spend a build trying to
   make one. Interpretation: **T1 prints ⇒ strong** (handover + load path fundamentally work on
   Q7P01; fault is on our kernel/DTB side). **T1 silent ⇒ weak** (medium/fallback ambiguity).
2. **A printing T1 would not exonerate the fallback tree for our kernel** — stock is an MMP2/XO-1.75
   machine (§4); ours matches `marvell,mmp3` only. Any "run our kernel on the firmware tree" test
   needs the machine-match extension first.
3. **Our kernel already has a built-in-cmdline channel** (the defconfig junk, §5) — so the
   *mechanism* Stick C needs exists; only its content is wrong for diagnostics.

### Stick C — "fallback canary" (the named smallest change; N21 builds it if the architect approves)

Base: the current xo4v02 image recipe unchanged — XOBOOT FAT32 part1 (our `olpc.fth`, proven
handover on Q7P01), our rootfs, appended DTB kept as-is (header-fixed, `--check` green).
Kernel deltas, exactly two:

- **(a) fragment-only:** set `CONFIG_CMDLINE` to a canary string and switch to
  `CONFIG_CMDLINE_EXTEND=y` (keeping `FROM_BOOTLOADER` semantics harmless under EXTEND):
  e.g. `CONFIG_CMDLINE="console=tty0 console=ttyUSB0,115200 root=PARTUUID=4f4c5043-03 rootwait
  maxcpus=1 loglevel=8"` — replacing the NFS junk. When the DTB arrives, EXTEND merges with our
  chosen/bootargs (behavior ≈ today's); when it does not, the canary still names a console and a
  root, at `loglevel=8` so *any* printk shows.
- **(b) one source line (rule 12 — architect's):** add `"olpc,xo-cl4"` to the mach-mmp3 machine
  match table (carried as a `patches/linux-xo4/` patch alongside the existing EC restart/power-off
  patches), so our kernel can attempt the firmware tree at all.

Outcome matrix (bench observation = screen + USB-serial best-effort, §5 inventory):

| Stick C result | Reading |
|---|---|
| **Any text** (screen or ttyUSB0) | kernel reached console registration **on the firmware tree** ⇒ the appended DTB never delivered the bootargs ⇒ **H1 confirmed; H3 dead**; next step = T2-driven tree correction (X7) or the no-appended-DTB direction |
| Silence | death **before** console registration ⇒ H3-class (load base / image corruption / firmware-tree-fatal memory assumptions A1/A2) or the match extension didn't take; split against T1 (as-built, with its caveats) + T2 |
| (Text *and* our bootargs' effects visible — e.g. `maxcpus=1` behavior, root mounts) | DTB arrived after all ⇒ the current stick's silence is *not* a DTB-delivery failure ⇒ re-rank toward H3/our-tree-poisoning; T2 + ramoops follow-up |

Why this dominates the alternatives: a plain **no-appended-DTB** kernel (X5 T4's shape) cannot
produce a positive signal unless (b) lands first — with our MMP3-only table it dies at machine
match before any output channel exists; and once (b) lands, Stick C is strictly more informative
(its third row separates "DTB arrives" from "DTB drops", which the no-DTB variant cannot observe).
Stick C also reuses the only handover proven to work on Q7P01, adding no new handover unknowns.

### Recommendation order for the O10 trip (owner's, whenever it happens)

1. **T1 as-built** (legacy stick exists; zero build cost) — with §6.1 caveats attached to the
   interpretation, whatever the result.
2. **Stick C** (N21, one build, pending architect approval of (b)) — the H1 discriminator.
3. **T2** rides along automatically (the recon script's `/proc/device-tree` dump + `dtc`): it
   settles the firmware tree's root compatible / memory / fb — the inputs both Stick C's row-2
   ambiguity and X7's tree correction need.

## 7. Verification appendix (this run)

- Header decode + DTB scans: ad-hoc scripts in Pi scratch `~/.hermes/cache/scratch/x8/`
  (`scan_x8.py`, inline heredocs); authoritative check = repo `scripts/zimage-dtb-fix.py --check`
  on the extracted stick kernel → `zimage.xo4: OK, firmware loads all 6569198 bytes`;
  `vmlinuz-3.5.7_xo4-stock: OK, firmware loads all 3243352 bytes (no DTB appended?)`.
- Stick kernel source of truth: `output/sdimage-xo4v02-fe19ad9d/boot.vfat` → `boot/zimage.xo4`
  (sha in that dir's `BOOTFILES.sha256`: `e5a8ee0d…`), extracted with 7z on the Pi.
  (Observation, not chased: `output/xo4-v02/images/zImage.mmp3-olpc-xo-4` is 6,569,270 B vs the
  stick's 6,569,198 B — the stick artifact is the one `--check` verifies and the one the firmware
  loads; the 72-byte delta is between build outputs, irrelevant here.)
- Stock config: `xz -dc` of the `.xz` in `/boot-versions/23/`; greps quoted inline above.
- part1 listings: `debugfs -R "ls -l"` (top, `/boot-versions/23`, `/security`, `/runin`);
  symlink targets per X4 §3 + inode size cross-check (16 = `boot-versions/23`, 8 = `boot/alt`,
  45 = the versioned `.fth` name).
- ISO: PVD + root directory parsed with a minimal reader (`iso_read.py`/`iso_dir.py`, scratch);
  top level = rootfs-style tree (`bin boot/ bootpart/ dev etc home lib media mnt opt proc root
  run/ runin/ sbin …`); subdir contents not decoded (parser is minimal; ISO already excluded as
  a stick medium by X4 §3 — no value in pursuing).
- No card contact, no smarty writes, no builds. Scratch copies left in
  `~/.hermes/cache/scratch/x8/` (part1-boot.ext4, vmlinuz, zimage.xo4, boot.vfat, configs, scripts).
