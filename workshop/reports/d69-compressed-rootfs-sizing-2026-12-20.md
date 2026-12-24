# D69 — Compressed-rootfs sizing: v0.1 rootfs under squashfs/erofs

**Task:** board row D69 (2026-12-19, DESK, P2): size the v0.1 rootfs under squashfs and erofs; whole-tree + `/usr/lib/python3*` ratios; what would need a writable overlay (`/etc`, `/var`, `/home`, `/root`); kernel options needed (SQUASHFS/EROFS + the matching decompressor). Decision is the architect's, once K22 and the owner's sdbench runs reveal whether reads wait on the card or the CPU — **both now exist** (K22 2026-12-20; sdbench A-155 2026-12-20), so this report feeds that decision.
**Run:** cron-0900, 2026-12-20 ~09:57–10:10 PST. **Method per the row:** rdump to smarty scratch → mksquashfs matrix → ratios. No card touched; nothing written outside smarty scratch.

## Input

- Source image: `sdimage-v02chat-199f048b/beetx-v02chat-xo1.img` (the v0.1 candidate in .152 — identity chain: workshop/reports/bench-xos.md ledger + probe log).
- Rootfs partition extracted (offset 138412032, 1,610,612,736 B) → smarty `~/d69-scratch/rootfs-v02chat-199f048b-v2.img`.
- Tree dumped with `debugfs -R "rdump / …"` (e2fsprogs 1.47.2) → `~/d69-scratch/d69-rootfs/`: **7,597 files, 331,030,502 B apparent / 355,209,216 B on-disk (338.8 MiB)**. Ownership warnings during rdump are expected (non-root dump; irrelevant for sizes). Fidelity check: live card in .152 shows `/` at 344.1 M used (df) — the static tree plus runtime writes (journal/logs) accounts for the ~5 M delta.
- Tools: mksquashfs 4.7.5 (compressors gzip/lzo/lz4/xz/zstd all present), smarty 32-core, NVMe. **mkfs.erofs: NOT PRESENT** on smarty nor in `output/host/` (searched) → the erofs leg is **unmeasured**, as the row anticipated.

## Whole-tree results (mksquashfs defaults; `-noappend`)

| compressor | size (B) | size (MiB) | ratio vs raw disk | ratio vs apparent | build wall (smarty) |
|---|---|---|---|---|---|
| lz4 | 153,919,488 | 146.8 | **2.31×** | 2.15× | <1 s |
| lz4hc (`-Xhc`) | 128,471,040 | 122.5 | **2.76×** | 2.58× | ~1 s |
| zstd (default lvl 15) | 100,163,584 | 95.5 | **3.55×** | 3.30× | ~1 s |
| zstd lvl 19 (`-Xcompression-level 19`) | 99,094,528 | 94.5 | **3.58×** | 3.34× | ~3 s |
| xz | 92,434,432 | 88.2 | **3.84×** | 3.58× | ~2 s |
| erofs | — | — | unmeasured (no mkfs.erofs) | — | — |

Reads of the table: xz wins size (88.2 MiB) but the spread from lz4→xz is only 58.6 MiB — on a 1.5 GiB partition that is already 74 % free, capacity is not the binding constraint either way. zstd-default captures ~92 % of xz's compression at lz4-class build speed; level 19 adds ~1 % (not worth it here). Build times are smarty-side and irrelevant to the XO; the XO-side cost is DECOMPRESSION per read (lz4 fastest, xz slowest) — that trade is the architect's call (rule 12; this row says so explicitly).

## `/usr/lib/python3*` subtree (only match: `python3.14`, 25.5 MiB apparent / 28.0 MiB disk)

| compressor | size (B) | size (MiB) | ratio |
|---|---|---|---|
| lz4 | 13,037,568 | 12.4 | 2.25× |
| lz4hc | 11,022,336 | 10.5 | 2.66× |
| zstd | 9,158,656 | 8.7 | 3.20× |
| xz | 8,503,296 | 8.1 | 3.45× |

Python compresses slightly worse than the whole tree (code vs mixed data) — ratios within ~0.4× of the tree-wide numbers, so the whole-tree table is representative.

## Writable-overlay analysis (from the image's own `/etc/fstab` + init scripts)

Already RAM-backed or separate partitions — **no overlay needed**: `/tmp`, `/run`, `/dev/shm` (tmpfs), `/proc`, `/sys`, `/dev` (pseudo), `/boot` (vfat, XOBOOT p1), `/home` (ext4, p3 — D71 grows it separately). Dropbear host keys already land on tmpfs via `/etc/dropbear → /var/run/dropbear` (S50dropbear, verified in the image during the cron-0900 identity probe).

Need writable overlays on a compressed rootfs:

| dir | image-time size | runtime writers (evidence) |
|---|---|---|
| `/etc` | 3 MiB | admin/config edits; S49sshkeys reads `/boot/sshkeys.pub` → writes `/root/.ssh` (see below) |
| `/var` | 1 MiB | logs, journal — K22 measured ~580 KB/window of background journaling writes on the old card; D71's growhome marker lives at `/var/lib/growhome` |
| `/root` | 0 (empty) | **S49sshkeys writes `/root/.ssh/authorized_keys` at every boot** (installs from `/boot/sshkeys.pub`); any root shell history |

Everything else (`/usr`, `/bin`, `/sbin`, `/lib`, `/lib32`, …) is read-only by design. Overlay candidates total ~4 MiB image-time — tiny; the practical question is only the mechanism (see kernel options).

## Kernel options needed (current config: `board/xo1/linux-6.18.config`, the 6.18 default slot)

Current state (grep of the repo config): `# CONFIG_SQUASHFS is not set`, `# CONFIG_EROFS_FS is not set`, `# CONFIG_OVERLAY_FS is not set`, `CONFIG_TMPFS=y`, `# CONFIG_BLK_DEV_INITRD is not set`. Boot path today: OFW loads the kernel directly; fstab mounts `/dev/root` ext2 **rw** — there is no initramfs hop.

- **squashfs route:** `CONFIG_SQUASHFS=y` (built-in, not a module — no initrd exists to load one) + the decompressor matching the chosen compressor: `CONFIG_SQUASHFS_LZ4` (covers both lz4 and lz4hc), `CONFIG_SQUASHFS_XZ`, or `CONFIG_SQUASHFS_ZSTD`. Root-mounting squashfs directly changes the boot sequence (kernel must mount the compressed root itself, or an initramfs pivots — `CONFIG_BLK_DEV_INITRD=y` if the initramfs route is chosen). That is a boot-path design change → architect's call, not taken here.
- **erofs route:** `CONFIG_EROFS_FS=y` (+ `CONFIG_EROFS_FS_LZ4` / `CONFIG_EROFS_FS_ZSTD` per compressor; XIP optional). Note erofs is read-only by design — same overlay requirement as squashfs.
- **writable layer (either route):** `CONFIG_OVERLAY_FS=y` (currently off) — or the simpler tmpfs+periodic-sync pattern some small systems use; overlay is the standard answer for `/etc /var /root`.
- **Open item (noted, not blocking):** the 7.3.9 slot kernel (k73d61) has no config file in `board/xo1/` — only `linux-6.18.config` is tracked; wherever the 7.3.9 build comes from, the same symbols would need enabling there too.

## Where this leaves the decision input (facts only)

- K22 (old card): read stalls were card-side (≥100 ms bands, 4.4 % of reads) — compression does not touch the read-stall defect; it changes what the CPU spends on decompression per read.
- Owner's sdbench (A-155): on the stock XO every card's sequential reads pin at 16–17 MB/s (bus-limited); card differences show up in random/small-write behavior. On our own kernel the picture is the bench's job to re-measure — the v0.1 card in .152 is the first compressed-rootfs-era baseline candidate only if the architect picks a compressed root; today's v0.1 rootfs is plain ext2/ext4.
- Capacity math: even lz4 (weakest) leaves the rootfs at 147 MiB on a 1.5 GiB partition — 87 % free. Compression is not needed for space at this partition size; it is a read-CPU-vs-card-wait trade, which is exactly the question K22 + sdbench were run to inform.

## Reproduce / artifacts

- smarty scratch (kept for re-verification; ~2.6 G total): `~/d69-scratch/{rootfs-v02chat-199f048b-v2.img, d69-rootfs/, d69-{lz4,lz4hc,zstd,zstd19,xz}.sqsh, d69-py-*.sqsh}` + logs in `/tmp/d69-*.log`. Cleanup when done: `rm -rf ~/d69-scratch` (owner's approval per N29 precedent if it ever matters — 196 G free today).
- Re-run: rdump + `mksquashfs d69-rootfs OUT -comp <c> [-X…] -noappend`; ratios = raw disk bytes / squashfs bytes.
- Nothing was written to any card; .152 untouched this task (read-only df/du during the fidelity check, lock-free).