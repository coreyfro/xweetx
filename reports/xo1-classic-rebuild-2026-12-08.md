# XO-1 classic rebuild — 2026-12-08

Instruction 16 item 2. smarty, `FRESH=1 DEDICATED=1 tools/build.sh classic ~/Build/Personal/buildroot`
→ fresh `output/xo1-classic` (`xo1_defconfig` + `board/common/sugar-classic.fragment`, **no hand-edited
`.config`**). dl cache `~/Build/dl` (metacity-legacy 2.34.13 tarball pre-staged, sha256 matches
`package/metacity-legacy/*.hash`). **Build COMPLETE — all Instruction 15 checks PASS.**

## Instruction 15 checks — PASS

| Check | Result |
|---|---|
| Kernel **6.18.66** | ✓ `BR2_LINUX_KERNEL_CUSTOM_VERSION_VALUE="6.18.66"`, `BR2_LINUX_KERNEL_VERSION="6.18.66"` |
| XO-1 kernel patches applied | ✓ ADM8513 Pegasus rx fix (`patches/linux-xo1/0001-…`) present in built source `build/linux-6.18.66/drivers/net/usb/pegasus.c` — the "ADM8513 length field counts the 2-byte header" block with `pkt_len -= rx_offset` |
| `USERS_TABLES` / `KERNEL_PATCH` / `POST_IMAGE_SCRIPT` set | ✓ all three in `.config` (the stale-Pi-`.config` drift from instr 14.2 is gone) |
| `olpc` + `avahi` in image `/etc/passwd`, mode 644 | ✓ (detail below) |
| check-elf strict | ✓ **PASS** — 467 ELF files, 0 SSE / half-float / 3DNow! problems |

**passwd/group detail** — verified with `debugfs` on `rootfs.ext2` (the authoritative image):
- `/etc/passwd` is mode **0644** and carries `olpc:x:1000:1000:OLPC user:/home/olpc:/bin/sh` and
  `avahi:x:100:101::/:/bin/false` (plus `chrony`, `dbus` from their packages).
- `/etc/group` has `olpc:x:1000` and `avahi:x:101`; `audio` and `video` list `olpc` — exactly
  `board/common/users.table`.
- Note: the pre-fakeroot `target/etc/passwd` shows only the 9 base users. Buildroot applies the
  users-table + package users via `mkusers` during image assembly, so the `/etc/passwd` **inside
  `rootfs.ext2`** is the one that matters, and it is correct.

## Artifacts — smarty `~/Build/Personal/buildroot/output/xo1-classic/images/`

| file | sha256 | size |
|---|---|---|
| **rootfs.ext2** | `82238b648fecabc75603eee17d3a2235070cd6a881e6d89f07d3c3ffbec2e3a9` | 181 MB on disk (1.6 GB sparse) |
| bzImage | `d364ad5aba0ca0b819a40b6cb4a461d7880e0f3c228bc562c3a4d90b009e54eb` | 5.1 MB |
| rootfs.ext4 | symlink → rootfs.ext2 | — |

Build completed **2026-12-08 03:43 PST (11:43 UTC)**, FRESH `-j12` dedicated (24 GB scope).

## The file to flash

The classic build's root filesystem is **`rootfs.ext2`** (`rootfs.ext4` is a symlink to it):

```
sudo dd if=rootfs.ext2 of=/dev/<DEVICE> bs=4M conv=fsync status=progress
```

**⚠️ Owner — confirm the target/artifact before dd.** This build does **not** produce two sibling
images, and I did not want to guess and have you brick a card:

1. **No combined SD image (`olpc-modern-sd.img`).** The card (`board/common/genimage-sd.cfg`) is *one
   combined dual-XO image* — `boot` (XOBOOT vfat) + `xo1-root` + `xo4-root` + `home` — assembled by
   `scripts/mk-sdimage.sh` from **both** `output/xo1` and `output/xo4`. This build is `output/xo1-classic`
   and there is **no xo4 tree on smarty**, so the combined card image was not built. **If you are
   reimaging the whole card, it needs an xo4 build + `mk-sdimage.sh` first.** If you are flashing only the
   XO-1 rootfs (e.g. onto the card's existing `xo1-root` partition), `rootfs.ext2` above is the artifact.
2. **No `rootfs.tar`.** `xo1_defconfig` leaves `BR2_TARGET_ROOTFS_TAR` unset (the *modern* fragment enables
   it at line 13; the classic fragment does not), so build.sh's closing sha256 line printed nothing for
   classic. The `xo-sugar-chroot` USB-tree reload (Instr 15 step 4) consumes `rootfs.tar`; to produce it
   from this tree, add `BR2_TARGET_ROOTFS_TAR=y` to `sugar-classic.fragment` and rebuild.

Nothing was flashed (rule: a new card is the owner's dd).