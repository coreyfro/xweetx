# X6 — Why Q7P01 can't read the SD card

X6 (P1 DESK, A-74), 2026-12-15 ~18:00 PST, cron-1730. Read-only: `scripts/check-bootmedia.py`
(N13-fixed version, `fcdf23f`) run on both preserved XO-4 images on smarty; comparison against the
XO-1 FAT findings (M0 step 2). No card written, nothing touched.

## The observation

O2 row, ~21:58 UTC: on the bench XO-4 with firmware Q7P01, `dir ext:\boot` → **"Can't open
directory"** for our SD card (written from `40355d84…`). Meanwhile, the **same image on a USB stick**
was read fine by Q7P01: `/usb/disk:\boot\olpc.fth` opened, ran, and `\boot\zimage.xo4` (6,569,198 B)
loaded.

## Image-side checks — both images clean

`check-bootmedia.py --expect BOOTFILES.sha256` on smarty, both preserved dirs:

| Image | Result |
|---|---|
| `40355d84` (`sdimage-xo4/beetx-v01-xo4.img`) | MBR sig 0x4f4c5043; part1 type 0x0c bootable; **FAT32**, label `XOBOOT`, 258078 clusters — far from the firmware's 65525 misparse boundary under either counting; `\boot` holds olpc.fth + zimage/zalt/k618.xo4, **all 8.3 names**; every sha256 matches; all three XO-4 zImages' headers cover the appended DTB. Only FAILs: `bzimage.xo1`/`bzalt.xo1` missing — **expected** on XO-4-only images (the checker's WANT list assumes the combined two-machine card; same result as recorded in `workshop/reports/x4-legacy-stick-2026-12-15.md` §5, re-confirmed today with the N13-fixed script). |
| `fe19ad9d` (`sdimage-xo4v02-fe19ad9d/beetx-v02-xo4.img`) | Identical boot-partition picture (same FAT32 geometry, same 8.3 names, same hash/header PASSes, same two expected FAILs). |

### Comparison with the XO-1's FAT findings (M0 step 2)

Neither November finding applies to these images:

1. **FAT16/FAT32 boundary** (mkfs.fat's default FAT16 with 65399 clusters counted by OFW as 65528 >
   65525 → misparsed as FAT32): both images are **genuinely FAT32**, 258078 clusters — nowhere near
   the boundary in any counting. genimage forces FAT32 far from it.
2. **VFAT long-name skip** (OFW ignores long-name entries, only 8.3 openable): every file in `\boot`
   is 8.3 (`olpc.fth`, `zimage.xo4`, `zalt.xo4`, `k618.xo4`), checked by the tool itself.

And the layout is not new to the firmware: **Q7C07 read exactly this layout from the SD slot in
November** (M0 passed on the XO-4: `dir ext:` listed `BOOT`, `boot ext:\boot\olpc.fth` ran our script).

## Conclusion: the fault is on the Q7P01 `ext:` path, not the image

- Q7P01's FAT32 reader **works** — it read a FAT32 volume with long-ish file set from the USB stick,
  including a 6.5 MB binary, minutes apart from the `ext:` failure.
- The failure is therefore specific to the **SD-slot path on Q7P01**: its SDHCI init/card-detect/power
  handling, the `ext:` alias itself, or its FAT driver's behavior on *this particular card* — or the
  card itself.
- Supporting context: Q7P01 has already shown one behavioral difference from Q7C07 tonight (it ran an
  Android olpc.fth from `/sd/sdhci@d4281000` — the **eMMC** alias, not the slot — and hung loading its
  ramdisk). A developer-unlocked build plausibly changed more than boot order.

### Open data points (owner, read-only, at the `ok` prompt — fold into the O10 session)

1. **Bare `dir ext:`** — does it list `BOOT`, or also fail? Lists `BOOT` → the volume is readable and
   the `\boot` directory open is what breaks (FAT-driver-level); fails too → the card is never
   recognized (SDHCI/card level).
2. **Card identity**: capacity/type of tonight's microSD (an SDXC >32 GB card is a classic OFW
   compat trap; Q7C07's November success was on an 8 GB card). A second, smaller card is the cheap
   control — the USB stick already proved the stick path.
3. If convenient: `devalias` + `printenv boot-device` (already on the O2 "next" list) — records what
   Q7P01's aliases point at (`ext:` → which controller node).

None of these block anything: X7's O10 dump will carry the firmware-side device tree, and the legacy
stick (O10/T1) remains the decisive test for the *kernel* silence (X5 §5). The SD unreadability does
not affect the stick-based boot path at all.

## Tool note

`check-bootmedia.py` still exits 1 on XO-4-only images because of the two expected XO-1-name FAILs —
cosmetic for this lane (the two FAILs are documented above), but a `--machine xo4|xio1|combined`
filter would make the gate honest for per-machine images. **Tooling, mine to decide per rule 3 — not
done this run** (30-min budget spent on the analysis; the change touches the gate used by build
hooks, wants a test pass first). Logged here so it is not lost; next build-lane touch of the tool
should pick it up.