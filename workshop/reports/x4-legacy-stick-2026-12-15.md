# X4 — XO-4 LEGACY STICK (A-75): OLPC 13.2.x `.zd` → raw USB image + recon script

Run: 2026-12-15 ~14:00 PST (cron-1400). A-75 + I-44 acked in HERMES-STATUS.
Deliverable: **`beetx-v01-xo4-legacy.img`**, sha256
`a7b37ad579bb714ca9a37818509a08fd34669112b351b65639a88a9b54bca58c`
(2,109,865,984 bytes), preserved with SHA256SUMS at
smarty `~/Build/Apps/buildroot/output/sdimage-xo4-legacy-a7b37ad5/`.

## 1. Provenance chain (every link verified)

| Link | Evidence |
|---|---|
| Source | `https://download.laptop.org/xo-4/os/official/latest/32023o4.zd` (no login, no spending) |
| Download integrity | md5 `12371c536b3588c7b63236a775040795` — matches the published `32023o4.zd.md5` exactly |
| Manifest | `32023o4.toc` (8,620,027 B) downloaded alongside; the SAME size file exists inside the image at `/versions/contents/23` (inode 67204) — the in-image manifest and the published one are the same release artifact |
| Conversion integrity | every stored block decompressed and sha256-verified against the in-image manifest during conversion (14,113 blocks; zero mismatches) |
| Partition integrity | part1/part2 extents sha256-recorded before and after injection; post-injection part2 round-trip re-read from the final image: `ROUNDTRIP_OK` |
| Filesystem health | `e2fsck -fn` clean before AND after injection (part2: 71,281 → 71,282 files = exactly +1, the recon script) |

Source files kept on smarty: `~/Build/Apps/artifacts/xo4-stock-13.2.11/`
(`32023o4.zd`, `32023o4.toc`, `32023o4.raw` (pure conversion), `32023o4.usb`
(ISO 9660, see §3), `vmlinuz-3.5.7_xo4-stock` (from the earlier A-74-era
extraction), `tree/` extraction, `part1-boot.ext4`, `part2-root.ext4`
(pre-inject), `part2-root-injected.ext4`).

## 2. The `.zd` z-block format (decoded this run; converter committed)

`scripts/zd2raw.py` (sha256 in §7) converts it; format summary for the record:

- Line 1: `zblocks: <hex blocksize> <hex blockcount>` → for 32023o4:
  `20000 3ee1` = 131,072 B blocks × 16,097 blocks = 2,109,865,984 B raw.
- Then repeated records: `zblock: <HEX index> <HEX stored-size> sha256 <hash>\n`
  followed by exactly `stored-size` bytes of **zlib**-compressed data, then a
  `\n` separator. The manifest sha256 covers the **decompressed** block
  (proof: block 0's sha == sha256(128 KiB of zeros), and block 0 stores in
  149 B).
- Blocks absent from the manifest are zero blocks (never stored). Duplicates
  may be stored redundantly (block 0 appears twice).
- The manifest ends with a `zblocks-end:` line (my parser uses it as the
  stop condition; hitting it after 14,113 verified blocks proves full parse).
- Traps hit and fixed: index and size fields are HEX not decimal (parsing
  `3a` as decimal silently stops the walk); stored sizes can exceed the block
  size for incompressible blocks (zlib overhead, e.g. block `2002c` =
  131,116 > 131,072).

Result: 14,113 stored blocks verified + 1,984 implied zero blocks; output is
sparse (1.85 GB on disk of 2.11 GB logical).

## 3. Image layout (what the official release actually looks like)

- MBR: sig `55aa`, **no** disk signature field value (0x00000000), two
  primary partitions, both type 0x83 (Linux):
  - **part1** — 64 MiB @ LBA 8192, ext filesystem (not FAT). Contents:
    `boot` → symlink `boot-versions/23`; `boot-alt` → symlink `boot/alt`;
    `boot-versions/23/` = the deployed boot tree: `runos4.zip` (contains
    `data.img` = the stock 3.5.7_xo4 ARM zImage — same package as the
    tree.tar.lzma extraction of the A-74 era), `actos4.zip` (symlink →
    runos4.zip), `actrd4.zip`, `runrd4.zip`, `bootfw4.zip`, the versioned
    `.fth` fragment (1,851 B — `olpc.fth` is a 45-char symlink to it),
    config xz, initrd-plymouth, jingle.wav, README, olpc_build. Plus
    `security/state/`, empty `runin/`, `lost+found`.
  - **part2** — 1.9 GiB @ LBA 139264, ext4, volume label `OLPCRoot`, clean.
    This is a **versioned OS container**, not a flat rootfs: top level =
    `versions/{run/23, pristine/23, contents/23, updates, sticky}`, `home`
    (`olpc` uid 1000 + `root`), `dev proc sys security lost+found`. The OS
    tree lives at `/versions/run/23/` (bin/lib/sbin are symlinks to
    usr/*; `root` is a **relative symlink to `home/root`**). passwd:
    `root:x:0:0` home `/root`; `olpc:x:1000:1000` home `/home/olpc`.
- The companion `32023o4.usb` (1,207,891,968 B) is an **ISO 9660** image
  (label `13.2.11 23`) — not a raw disk; unusable as a dd-to-stick target,
  which confirms A-75's "convert the .zd" instruction was the right path.

## 4. Recon script injection (A-75: read-only `/root/xo4-recon.sh`)

- Script: `scripts/xo4-recon.sh` (committed; sha256 §7). Reads only; writes
  only under `/root/xo4-recon-<timestamp>/` on the booted stick; every probe
  best-effort; captures uname, cmdline, iomem, /proc/fb, dmesg, mounts,
  partitions, device-tree listing + `tar` of `/proc/device-tree` + `dtc -I fs`
  when present, openprom model/firmware version, lsusb (sysfs fallback),
  fb0 geometry sysfs. No keys, no passwords, nothing off the stick.
- **Placement**: there is no top-level `/root` in OLPCRoot; the runtime `/root`
  is the version tree's relative symlink `root → home/root`, and the real
  directory is top-level `/home/root` (mode 0550, root:root — the sticky-home
  design: root's home persists across OS versions). Injected at
  `/home/root/xo4-recon.sh` (inode 67205, mode 0755, 3,424 B), so at runtime
  it appears as `/root/xo4-recon.sh` **if** the runtime `/home` is the
  top-level one. Risk noted: if the runtime union maps `/home` to
  `versions/run/23/home` (which is empty), the script would not appear under
  `/root` — the recon's own `mounts.txt` capture settles this empirically on
  first boot (O10), and re-placing is a 2-minute debugfs operation.
- Method (no root needed anywhere): extract part2 extent → Pi →
  `debugfs -w` write + `set_inode_field mode 0100755` → verify
  (`cat | sha256sum` == local `92b26ee7…`) → `e2fsck -fn` clean → push back →
  splice into the final image at offset 71,303,168 → re-read extent compare
  (`ROUNDTRIP_OK`).
- part2 sha256: pre-inject `83c38a213beb1dffe8b26c734f21f9b62eba7bd3ee65f8fa147654b240ad6e6b`
  → post-inject `faac51c756ab164b9d512615437be2fb5100f340a47ee18606345590d466ec0e`.
  part1 untouched: `16c2f97a969df8fc76cb9285adf6519ce84613de5a0f7b1ad3da1b8beb9e603d`.

## 5. Verification summary (and the check-bootmedia finding)

Done: md5 (source) · per-block sha256 (conversion) · MBR + partition parse ·
ext superblock magic both parts · e2fsck -fn ×2 (pre/post inject) · injected
file sha256 both ends · extent round-trip · preserved copy `sha256sum -c` ·
key scan (§6) · O10 sudo feasibility (§8).

**check-bootmedia.py on the legacy image: FAIL by design + crash.** Output:
`MBR disk signature 0x00000000` → `FAIL partition 1 type 0x83, expected 0x0c
(FAT32 LBA)` → `ZeroDivisionError` at line 69 (it derives bytes/sector from a
FAT boot sector that doesn't exist here). The checker is hardwired to our
XOBOOT-FAT layouts; the official release uses two ext partitions. The
equivalent-coverage list above is the substitute. **Flagged for the
architect** (X6-adjacent): either teach the checker to recognize a non-FAT
part1 (report + continue) or mark legacy images out of its scope — its crash
mode on foreign images is itself a finding.

Earlier this run (X6 evidence, for the record): check-bootmedia on BOTH
preserved `40355d84` and the (now superseded) stockalt image yields exactly
the two expected FAILs (`\boot\bzimage.xo1 missing`, `\boot\bzalt.xo1
missing` — XO-1 names absent from XO-4-only images) with all hash/header
checks ok.

## 6. Keys & passwords scan (A-75: "No keys, no passwords")

Probed via debugfs (bounded, honest coverage): `/home/olpc/.ssh` — does not
exist; `/home/root` — contains ONLY the injected recon script;
`/versions/run/23/etc/ssh` — `ssh_config`, `sshd_config`, `moduli` only,
**no host keys shipped**; part1 `/security` — just a `state` dir; part1
`/runin` — empty. Shadow file: stock empty password fields for root and olpc
(`root::18290:…`, `olpc::18290:…`) — pre-existing in the official image,
**not touched by us**. Nothing was added except the recon script; nothing key-
like was found in the probed locations. (Full-tree sweep beyond these paths
was not run — debugfs has no cheap recursive find; the N10 gate's bounded
walk is written for our build workdirs. Coverage note recorded for the
architect.)

## 7. Tools committed

- `scripts/zd2raw.py` — the `.zd` → raw converter (fail-closed: verifies
  length + sha256 of every block, index range, output size).
- `scripts/xo4-recon.sh` — the on-stick recon script (sha256
  `92b26ee7ba03883f6fc1d96df3d4e478f6f371da9fe5aad8d46189acf8d0b736`).

## 8. O10 — owner steps (ready now)

Feasibility verified from the image itself: `/usr/bin/sudo` is setuid-root
(mode 4111), sudoers has `%wheel ALL=(ALL) NOPASSWD: ALL`, and `/etc/group`
has `wheel:x:10:olpc` → **sudo from the Sugar Terminal needs no password**.

1. Write the image to a USB stick (any machine with dd; e.g.
   `dd if=beetx-v01-xo4-legacy.img of=/dev/sdX bs=4M conv=fsync` — replace
   `/dev/sdX` with the stick's device; double-check it!).
2. Verify the stick afterwards if convenient: first 512 bytes' sha or just
   trust dd's exit status; the image sha256 above is the reference.
3. Insert the stick in the XO-4, power on **normally** (no key hold needed —
   this stick boots itself; its own boot chain, our olpc.fth is not involved).
4. **Watch the screen**: does the stock kernel show boot text (O10's question
   for the architect)? Serial capture recommended per O2 practice if the
   cable is still on the bench.
5. When the stock desktop comes up: open **Terminal**, run
   `sudo sh /root/xo4-recon.sh` (no password prompt expected).
6. If it says `/root/xo4-recon.sh: No such file or directory`, run
   `ls / /home /root 2>&1` and `cat /proc/mounts` in the Terminal and tell
   the architect — that settles the §4 placement question and the recon's
   own mounts capture will too.
7. Wait for "Recon saved to /root/xo4-recon-…", power off, **bring the whole
   stick to the Pi** (X7 diffs the firmware's device tree from that dump).

**NEVER list (A-75) honored and stands**: internal storage untouched (the
eMMC holds the owner's Android — this work never wrote to it; everything
happened on image files), no firmware settings changed, no raw writes to any
internal device. The stick is the owner's to write.

## 9. K10 baseline snapshot (card adeb4552-lane, bootid 8ec54dd0…)

Datastore baseline at 14:52 PST — **13 entries** (NOT empty, contra the
cron-1230 note; these were created 12:57–13:21 PST by a run that ended
before writing its status/report — the 1230 status said progress "will be
appended below" and nothing was. Recorded, not chased; this snapshot
supersedes):

```
020e6ec2 vu.lux.olpc (Maze)      | 81ae9dd5 TurtleArt 21:12   | b3aa3134 Chat 21:17
05134c23 Calculate 21:21         | 8596844b ReadActivity (?)  | ba87b6fa Oficina(Write) 21:06
06fe03d6 Calculate 20:57         | 9bb23c0e Memorize (?)      | c3b9a032 Calculate 21:21
08c6e625 Terminal 21:02          | de137eb0 AbiWord(Write) 21:04 | f0b99d59 Calculate 21:21
```
(card clock = UTC; sizes 3.8–16.6 KB each; metadata dirs have the standard
activity/activity_id/timestamp/launch-times/spent-times/fulltext set.)

K10 resume-side plan for the next run: re-take the lock + rule-8 identity
first; diff against this snapshot; Calculate round trip (sugar-launch via
jarabe environ, focus click, `xo-xtest.py type`, CTRL-q) then **Journal
double-click resume via `xo-xtest.py dclick`** = the P1 fix end-to-end proof;
Terminal retry with 32-bpp fb capture (K13 recipe); Read row. Tools already
on the card: `/tmp/xo-xtest.py`, `/tmp/xwaitwin.py` (sha256-verified push,
14:44 PST; /tmp = tmpfs, re-push after any reboot). Card lock state at hand-
off: FREE (my 14:42 take expired untouched — no card operations were run
this run beyond read-only probes and the tool push).

## 10. Superseded artifacts (A-74 era, left in place)

- smarty `output/sdimage-xo4-stockalt-2f413a17/` (+ build workdir
  `sdimage-xo4-stockalt-build/`): the A-74 zalt-swap image
  (`2f413a17fdf363b866eeb86e7474697458ac1a846c29e8a06c598ce66cb26e44`).
  A-75 replaces it; NOT for owner use. Its slot-3 rootfs proved identical
  to preserved 40355d84 (`b5b1f29d…f0cf0a`) before the re-scope.
- The preserved 40355d84 file has ~147 MiB of trailing bytes past its last
  partition (mostly zeros; `cmp -l` found no nonzero byte in the first
  16 MiB of the tail). Integrity vs its recorded SHA256SUMS: OK. Harmless
  for dd; noted for the record.