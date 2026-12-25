# COMPRESSED-ROOT.md — compressed read-only root: the design options (D73, A-157 §2)

**Decision (A-229, 2026-12-23): the root stays ext4.** The card isn't what boot waits on (K25: 23% card-busy, 3.8%
iowait to Home), and compression would spend the Geode's CPU, the part we are short of. Revisit only if a card
measurement shows iowait above about 15%. This document stays as the design record.

**Reopened for another reason (owner, 2026-12-24; A-260):** a system that never changes. The speed finding above
stands: the most a perfect compressed root could save is about 3 s of a 78 s boot (iowait) and at most 1.2 s of a
first launch (the card's whole read time in K25; its 0.55 s cold-against-warm figure came from a timer that looks every ~2.5 s). What a read-only system offers is reliability: a power cut can't damage it, every XO runs exactly
the same system, and an update is one image written to the spare slot (SPEC section 12, slots A and B). Compression comes
along if it costs nothing. `/home` and the Journal stay on ext4, so this doesn't replace the Journal fix. The work is D99,
K41 and N63 in `workshop/TASKS.md`; v0.2's first image keeps ext4.

**Correction (A-260, checked against Linux 6.18's `fs/erofs/Kconfig`):** `EROFS_FS_LZ4` and `EROFS_FS_XIP`, named in sections
3 and 7, don't exist. LZ4 comes with `CONFIG_EROFS_FS_ZIP`; zstd is `CONFIG_EROFS_FS_ZIP_ZSTD`.

**Status when written: DESIGN ONLY.** No image change (the row's constraint), no compressor picked (rule 12 —
the choice is the architect's, informed by the K25 numbers and one micro-benchmark, §8). Written
by Hermes (cron-0530, 2026-12-21) from: D69 sizing (`workshop/reports/d69-compressed-rootfs-sizing-2026-12-20.md`),
K20/K22 card behavior (`workshop/reports/k22-card-behavior-2026-12-20.md`), sdbench
(`workshop/reports/sdbench-compare-2026-12-20.md`, A-155), A-157 §2, and the board files cited inline.

## 1. What is on the table

The v0.1 rootfs is **338.8 MiB on disk** (7,597 files; D69) on a 1.5 GiB partition — 74 % free.
**Capacity is not the constraint** (A-157 §2 accepted D69's reading). Compression is a
read-CPU-vs-card-wait trade: fewer bytes over a bus that tops out at **~16–17 MB/s sequential on
the XO-1 for EVERY card** (sdbench-compare observation 1; K20's bus-limit verdict), at the cost
of decompression CPU on a **433 MHz Geode LX, no SSE**.

D69's measured squashfs ratios (vs raw disk bytes; mksquashfs 4.7.5, smarty):

| compressor | size (MiB) | ratio | build cost (smarty, irrelevant to XO) |
|---|---|---|---|
| lz4 | 146.8 | **2.31×** | <1 s |
| lz4hc | 122.5 | 2.76× | ~1 s |
| zstd lvl 15 | 95.5 | **3.55×** | ~1 s |
| zstd lvl 19 | 94.5 | 3.58× | ~3 s (adds ~1 % over 15 — not worth it) |
| xz | 88.2 | ~3.84× | slowest build |

The XO-side cost is **decompression per read**, not build time. `/usr/lib/python3*` compresses
within ~0.4× of tree-wide ratios (D69), so whole-tree numbers represent the tree.

## 2. Which compressor for the Geode (lz4 vs zstd; xz as reference)

**Published i586/Geode decompression figures: none found** (searched 2026-12-21; cloud-era
benchmarks only). The D73 row explicitly allows the alternative: **measure both on the XO-1**
(§8). What can be stated now:

- **Architecture.** LZ4 decode = literal copies + short matches, no entropy decoder,
  branch-light — the cheapest decode per byte of any option here. zstd decode = FSE/entropy
  decoding, typically several× the per-byte CPU cost of LZ4 decode, still far cheaper than
  compressing. xz decode sits between; its cost is overwhelmingly on the (build-side) compress.
  All three are scalar-friendly — no SSE dependency that would break the XO-1 (the kernel's
  in-kernel decoders are scalar C; `check-elf` guards shipped binaries as always).
- **In-project precedent:** the image already ships `CONFIG_ZRAM=y` + LZ4 backend/default
  (`board/common/linux-common.fragment:18–20`; `S02zram` runs half-of-RAM lz4 swap on this exact
  hardware) — evidence lz4's CPU cost is acceptable at least at swap rates. Not a decoder-speed
  proof; noted as precedent.
- **Break-even arithmetic** (the decision framework; B = raw bytes read, C = B/ratio compressed,
  R_card ≈ 17 MB/s bus ceiling, R_d = Geode decompression rate for decompressed output). B
  cancels, so the rates below hold for ANY read subset (boot-only reads, a launch, the whole
  tree):
  - *Additive worst case* (transfer, then decompress — no overlap): compression wins when
    **R_d > ratio·R_card/(ratio−1)** → lz4 needs **>30 MB/s**, lz4hc >27, zstd-15 **>24**,
    xz >23.
  - *Pipelined best case* (decompress overlaps the next block's transfer): wins when
    **R_d > R_card ≈ 17 MB/s**, for any ratio.
  - Reality is between the two (squashfs refills pages block-by-block; some overlap, not full).
    Plausible-but-unverified Geode-class ranges put lz4 decode comfortably above zstd decode;
    whether either clears 24–30 MB/s additively is exactly what §8 measures. **No pick here.**
- **Secondary robustness point:** fewer bytes read = fewer exposures to the card's stall bands
  (K22's ~3.2 s internal stalls on the old Patriot card; the current card is a different one —
  A-155/K23 dropped the Patriot — but read stalls were card-internal and not card-class-pinned).
  A compressed root reads ~2.3–3.5× fewer sectors for the same work.

## 3. squashfs vs EROFS

| | squashfs | EROFS |
|---|---|---|
| measured here | **yes — D69** (all compressors; ratios above) | **no — `mkfs.erofs` NOT PRESENT on smarty** (D69 searched host + `output/host/`); design-only |
| layout | block-oriented; metadata + inode layer; block size selectable at build time | **fixed-size output blocks/clusters, each independently compressed**; minimal metadata |
| read path | per-block decompress into page cache | same, plus **in-place/XIP decompression** (`CONFIG_EROFS_FS_XIP`) — execute straight from compressed blocks, skipping a page-cache copy; experimental on this hardware |
| kernel | `CONFIG_SQUASHFS=y` + `SQUASHFS_LZ4`/`_ZSTD`/`_XZ` (lz4 config covers lz4hc) | `CONFIG_EROFS_FS=y` + `EROFS_FS_LZ4`/`_ZSTD` (+ XIP optional) |
| tooling | `mksquashfs` present on smarty today | `mkfs.erofs` ships as Buildroot's **erofs-utils** package — enabling it is an image/config change → architect's ruling, and only worth it if §8 shows squashfs's structure is the bottleneck |
| root mount | `rootfstype=squashfs`, built-in (=y; no initrd needed — kernel mounts the compressed root directly; D69's initramfs-pivot alternative would need `CONFIG_BLK_DEV_INITRD`) | `rootfstype=erofs`, same built-in requirement |

Both are read-only by design → the overlay question (§4) is identical for either. **If §8 says
compression helps, the zero-friction prototype is squashfs + the winning compressor** (tooling
exists today); EROFS enters only on measured evidence that its structure beats squashfs here.

## 4. The writable set and the overlay

`/home` is **already a separate ext4 partition** (p3, 256M, `LABEL=xo-home`, fstab) — it stays
writable and needs no overlay. The root-resident writers (D69's survey + the init scripts):

| path | writer | nature |
|---|---|---|
| `/etc` (~3 MiB) | NetworkManager system connections (**the Wi-Fi config**), xorg conf.d snippets (image-built) | must persist across reboots or Wi-Fi re-prompts every boot |
| `/var` (~1 MiB image-time) | `S11syslog` persistent log `/var/lib/xo-log/messages` (deliberately on-disk, v02); K22-measured journaling background writes ~580 KB/window; (v0.2-staged `S01growhome` marker `/var/lib/growhome` — not shipped in v0.1, relevant when it lands) | logs grow unbounded-ish → cap if tmpfs |
| `/root` | `S49sshkeys` rewrites `/root/.ssh/authorized_keys` **every boot** from `/boot/sshkeys.pub` | ephemeral by design — loses nothing on reboot (rebuilt each boot) |
| Sugar profile / GSettings | first-boot intro + session-start rewrites (N33's keyfile artifact: session start rewrote the `[org/sugarlabs/user]` section) | exact profile path to confirm at prototype time; must be writable |
| `/run`, `/var/run` | pidfiles, `resolv.conf` symlink target (`../run/NetworkManager/resolv.conf`, post-build.sh) | tmpfs regardless (already the working model); `/var/log → /tmp` already (post-build.sh comment) |

Overlay options (the mechanism is the open question — D69: "the practical question is only the
mechanism"):

- **(a) tmpfs upper** — everything volatile. Simplest, RAM-only (~4 MiB image-time writers +
  growth; cap the journal/log growth with a tmpfs size limit). **Breaks Wi-Fi persistence** and
  log persistence unless something re-bakes them (an S49sshkeys-style commit-to-`/boot` or
  save-to-`/home` script would be new machinery).
- **(b) ext4 upper partition** (new p4, e.g. 64–128M) — `/etc` + `/var` persist across reboots;
  concentrates card wear in one small partition; the partition-layout change of §6.
- **(c) hybrid** — `/root` + `/run` on tmpfs (both ephemeral by design), `/etc` + `/var` on an
  ext4 upper. Matches today's effective behavior most closely (Wi-Fi + logs persist; SSH keys
  rebuild each boot) at the cost of one extra partition.

**Persistence-semantics delta (owner-visible):** today an rw ext4 root persists everything; under
any option, only the upper persists. That is a product decision, not just an engineering one —
flagged for the architect/owner, not taken here.

## 5. How the existing machinery behaves on a read-only root

- **`xo-kernel` (A/B kernels):** slots, `kTAG.<board>` files and `olpc.fth` live on **/boot =
  XOBOOT vfat, a separate partition** — untouched by a compressed root. The firmware trial flag
  is **CMOS byte 0x82, not a file** (`board/common/rootfs-overlay/usr/sbin/xo-kernel` header);
  `S03xo-kernel`'s boot-time `tidy`/`guard` write only /boot. Test hooks use `/run` (tmpfs).
  **Fully compatible as-is.**
- **`S49sshkeys`:** writes `/root/.ssh` every boot → needs writable `/root` (tmpfs upper suffices;
  source of truth `/boot/sshkeys.pub` stays on vfat). Compatible with any option.
- **`S02zram`:** RAM-only (zram0, lz4). Unaffected; slightly more page-cache headroom since the
  root no longer competes (neutral-to-positive).
- **`S11syslog` (v02):** writes `/var/lib/xo-log/messages` → needs writable `/var` (options b/c)
  or a deliberate redirect (e.g. to `/home` or a capped tmpfs). Design choice, flagged.
- **`S01growhome` (D71; staged when this was written, and since shipped in v0.1, N39):** resizes the **/home ext4 partition** (p3 — untouched by root compression) and drops
  its marker in `/var/lib/growhome` (writable `/var` once). Note: the online-resize exposure
  behind the D72 ext4 draft lives on p3/any-upper, NOT on the compressed root — compression does
  not retire that bug class, it just keeps it off the rootfs.
- **First boot / intro:** Sugar profile + GSettings writes (N33) → covered by whichever upper
  option is chosen; path confirmation is a prototype step.
- **Kernel modules:** `/lib/modules/<release>/` loads read-only fine on squashfs/erofs; the
  alt-kernel tarballs' module trees (`.xo-tag`, depmod output) are format-agnostic.

## 6. Partition layout, and the XO-4 sharing the card

Current v0.1 layout (`board/common/genimage-v02chat.cfg`; identical PARTUUIDs across the v02
family): MBR disk signed `4f4c5043`, 4 MiB alignment — **p1** XOBOOT vfat 128M, **p2** rootfs
ext4 (`root=PARTUUID=4f4c5043-02` via `boot/olpc.fth`), **p3** xo-home ext4 256M (LABEL in
fstab). K22 found 93.7 % of the old bench card unpartitioned past p3 — room for additions is not
the constraint either.

- **In-place change:** p2's *content* becomes a squashfs/erofs image instead of ext4 — same
  partition slot, same PARTUUID, MBR untouched; `boot/olpc.fth`'s bootargs gain
  `rootfstype=squashfs` (or `erofs`). genimage grows one image block (raw fs image, no
  `use-mke2fs`). Mechanical.
- **Additive change (options b/c):** a p4 overlay ext4 appended after p3 — shifts nothing.
- **XO-4 sharing the card** (`board/common/genimage-sd.cfg`: "One SD card, both XOs", roots at
  PARTUUID -02/-03, shared boot + /home): the change is **per-board** — each board's bootargs
  carry their own rootfstype. Compressing the XO-1 root and leaving the XO-4's ext4 is valid and
  asymmetric; the XO-4 (ARMv7, more RAM, different bus economics) is out of scope for this row —
  **do not touch the XO-4 leg without its own numbers** (XO-1 is the design target, SPEC §1).

## 7. Kernel options (what a prototype would add)

Today: `board/common/linux-common.fragment` carries ZRAM+LZ4 only; **no SQUASHFS/EROFS options
exist in any fragment** (grep 2026-12-21). A prototype adds, for the chosen route:

- squashfs: `CONFIG_SQUASHFS=y` (built-in — the root mount happens before anything could load a
  module) + `CONFIG_SQUASHFS_LZ4=y` (or `_ZSTD`/`_XZ`; the lz4 option covers lz4hc).
  `CONFIG_BLK_DEV_INITRD` only if the initramfs-pivot route is chosen instead of a direct
  `rootfstype=` mount (D69 noted both; direct mount is simpler and needs nothing new).
- erofs: `CONFIG_EROFS_FS=y` + `CONFIG_EROFS_FS_LZ4=y`/`_ZSTD=y` (+ `CONFIG_EROFS_FS_XIP`
  optional, experimental here).
- overlay: `CONFIG_OVERLAY_FS=y` (tmpfs is already in).
- Any fragment addition must pass `scripts/check-kconfig.sh` on both kernels (N33 precedent:
  zero-loss gate) and the 32-bit/`check-elf` gates as always.

## 8. The card experiment that decides it (K25 + one micro-bench)

**K25** (TASKS row, P2, CARD, dep K19 ✓; blocked while .152 is down) measures where boot and a
launch wait on the real card: `/proc/diskstats` mmcblk0 (sectors read, requests, io_ticks) +
`/proc/stat` (iowait/user/system) + wall time around (a) reboot→Home, (b) Calculate launch,
(c) Paint launch. Pre-registered decision rule, so the numbers map straight to a choice:

1. **Card-busy/iowait share small (<~20 % of wall time, reads not the long pole)** → boot and
   launches are NOT read-bound → a compressed root cannot help them → **stop; root stays ext4**
   (capacity was never the constraint). Revisit only if a future need makes space binding.
2. **Read-bound shares large** → prototype, in this order:
   a. **Decompression micro-bench on the XO-1** (the row's sanctioned "measure both later"):
      lz4 vs zstd decompression rates on a ~100 MiB representative chunk, plus the same on a
      6.18 stock control if cheap; compare against §2's break-even table (30 MB/s additive for
      lz4, 24 for zstd-15; 17 pipelined).
   b. **squashfs prototype** with the winning compressor (mksquashfs on smarty, D69 method;
      `rootfstype=squashfs` bootargs; overlay per the chosen §4 option), booted on the bench
      card — **card writes need the owner's device confirmation** (RULES THAT BITE) — then K25
      re-run + boot/launch wall-time A/B against the ext4 root.
   c. Compressor pick = the fastest decompressor clearing its break-even with margin; if both
      clear, **lz4 is the low-CPU default** (zram-lz4 precedent; leaves headroom for Sugar on
      256 MB). The pick itself stays the architect's.
3. **EROFS** only after `mkfs.erofs` exists (enabling erofs-utils = image change → ruling) and
   only if 2b shows squashfs's read path — not raw card speed — is the remaining bottleneck.

What K25 **cannot** decide: the §4 persistence semantics (what survives a reboot) — owner/architect
territory, user-visible either way.

## 9. Open items for the architect

1. Whether to run K25 as specced before any prototype (recommended — it is 45 min and gates
   everything else).
2. If yes: the persistence-semantics choice (§4 a/b/c) to prototype against — (c) matches today's
   behavior most closely.
3. XO-4: explicitly out of scope until it has its own numbers (§6).
4. The D72 ext4-resize oops stays relevant to whatever ext4 partitions remain (p3 + any upper);
   compression does not retire it.