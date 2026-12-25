# B12a — XO-4-only v0.1 SD card image (A-50, 2026-12-14)

## Result

`output/sdimage-xo4/beetx-v01-xo4.img` is built on smarty, checksummed, and ready for the
owner to write to a card. The kernel was rebuilt first with the audio fragment (A-52's
checklist below), then the card image assembled from the fresh artifacts by the new
`scripts/mk-xo4-sdimage.sh` (commit `aef2ec9`). `output/sdimage-v02*` and the combined
`output/sdimage/` were not touched (A-33 pattern).

## Kernel rebuild (B12a prerequisite, A-52 checklist)

`make O=output/xo4 linux-dirclean && make O=output/xo4` with
`board/common/linux-xo4-audio.fragment` in the fragment chain. Exit 0; 85 s wall
(12:09:39→12:11:04 UTC), log `~/Build/Apps/build-logs/b12a-kernel-audio.log`.

| A-52 check | Result |
|---|---|
| Three audio symbols in the build's `.config` | ✅ `CONFIG_COMMON_CLK_MMP2_AUDIO=y`, `CONFIG_SND_AUDIO_GRAPH_CARD=y`, `CONFIG_SRAM=y` |
| DTB grows by ~1.5 KB | ✅ 14 850 → **16 406 B** (+1 556 B) |
| Audio nodes present in the DTB | ✅ `audio-graph-card` sound-card, `realtek,rt5631` (i2c addr 0x1a), `marvell,mmp2-ssp` with `#sound-dai-cells` + endpoint links |
| check-elf (ARMv7 ceiling) | ✅ PASS — 376 ELF files scanned, 0 newer-than-ARMv7 |

New kernel: `zImage.mmp3-olpc-xo-4`, 6 569 198 B, sha256 `a9e1e6f6…4b4b0`, header fixed by
`zimage-dtb-fix.py` for the 16406 B appended DTB. 5 modules rebuilt (mwifiex, mwifiex_sdio,
armada, etnaviv, gpu-sched) and installed into target/. The rootfs image step re-ran with the
kernel rebuild; `rootfs.ext2` content is unchanged (no package changes), its sha differs only
in filesystem metadata (`b5b1f29d…` vs B7's `b1eb354d…`).

## SD image

| | |
|---|---|
| Path | `output/sdimage-xo4/beetx-v01-xo4.img` (smarty) |
| Size | 2 017 460 224 B = 1.88 GiB — any card ≥ 2 GB takes it |
| Image sha256 | see `output/sdimage-xo4/SHA256SUMS` (`40355d84…3722`) |
| Boot files | `output/sdimage-xo4/BOOTFILES.sha256` — olpc.fth + zimage/zalt/k618.xo4, all three kernel copies = the new `a9e1e6f6…` zImage |

### Partition layout (MBR, disk signature `4f4c5043` "OLPC")

The appended DTB's bootargs say `root=PARTUUID=4f4c5043-03` (baked at build time from
`board/xo4/mmp3-olpc-xo-4.dts`), so the XO-4 rootfs must land on MBR **slot 3**. `/home` is
found by `LABEL=xo-home` (fstab), not by slot, so slot 2 carries home instead of an xo1-root
placeholder — no gap, no unused partition, no DTS change needed:

| Slot | Partition | Type | Size | Notes |
|---|---|---|---|---|
| 1 | boot | 0x0C FAT32 "XOBOOT", bootable | 128 MiB | olpc.fth + zimage.xo4/zalt.xo4/k618.xo4 (xo-kernel tooling expects all three; v0.1 ships one kernel) |
| 2 | home | 0x83 ext4 "xo-home" | 256 MiB | mounted at /home per fstab LABEL |
| 3 | xo4-root | 0x83 ext4 | 1536 MiB | PARTUUID `4f4c5043-03` = what the DTB boots |
| 4 | — | empty | — | |

MBR parsed by hand to verify: entries at the expected LBAs, slot 3 = xo4-root, slot 4 empty,
signature `43 50 4c 4f` LE = 0x4F4C5043.

### Wi-Fi firmware

No boot-media copy needed: the SD8787 firmware ships in the rootfs at
`/lib/firmware/mrvl/sd8787_uapsta.bin` (`BR2_PACKAGE_LINUX_FIRMWARE_MWIFIEX_SD8787=y`).
The `images/mrvl/` staging copy in the build tree is a spare, not a requirement.

## Tooling added (commit `aef2ec9`)

- `scripts/mk-xo4-sdimage.sh` — assembles the image from `output/xo4` artifacts (modelled on
  `mk-v02-sdimage.sh`; own output dir + SHA256SUMS; never touches sdimage-v02*).
- `board/common/genimage-xo4.cfg` — genimage layout above.

## What is NOT done / next

- **Writing the card is the owner's** (raw `dd`, RULES THAT BITE): write `beetx-v01-xo4.img`
  to a ≥2 GB card, verify against SHA256SUMS, insert, power on with the serial cable attached.
- First-boot serial capture + smoke test (the CARD-lane item queued for this).
- B12b (xo4v02 Sugar flavour) starts next per A-50 — not waiting on first boot.