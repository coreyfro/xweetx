# N39: /home auto-grow — VM proof (D71 v7 on the N39 branch), 2026-12-21

Run: cron-1430 (Hermes). Branch `n39-home-grow` @ `33dc1336` (n37-rehearsal + staged D71 v7).
Image under test: the preserved `sdimage-v02chat-33dc1336-REHEARSAL-GROW` (built green this
morning's run; BUILD_EXIT=0, IMAGE_EXIT=0, SHA256SUMS reverified at launch by guard 1).
The preserved artifact was NEVER touched: every leg ran on a throwaway 4 GiB copy
(`~/n39-vm-grow/disk4g.img` on smarty, first 3940352 sectors cmp-identical to the preserved image).

## What the N39 row asked for, and the result

| Requirement | Result | Evidence |
|---|---|---|
| First boot grows /home to fill the card | **PASS** — MBR entry 3 grown 524288 → 4972544 sectors (card end, 8388608 total); ext4 grown ONLINE in the same boot in **1 s**, /home never unmounted; df /home 256 MiB → 2.2G | console + growhome.log captures (§2), `blockdev --getsize64 /dev/vda3` = 2545942528 B |
| The marker stops a second attempt | **PASS** — reboot → `already grown (marker /home/.growhome-done present), nothing to do`; console holds exactly 4 S01growhome lines across both boots (3 grow + 1 already-grown): **no second ioctl ever ran**; both markers intact with boot-1 timestamps | §3, vm-console.log |
| Sugar reaches Home | **PASS** — jarabe.main up after the standard intro-fix (the same N38/N33 §4 sequence; factory home is empty by design and xweetx-session creates /home/olpc on first boot); radial Home vision-confirmed | home-boot2-radial-view.png |
| df before/after | before: 256 MiB partition (fs 262144 × 1 KiB blocks, UUID 70d59fc7-…, host-side debugfs stats pre-boot); after: df 2.2G (2.1G avail), partition 4972544 sectors = 2545942528 B, fs 2486272 × 1 KiB blocks | §2-§3, growhome-log-captures.txt |

## 1. Setup — why the shape differs from the d74/N38 harness

The d74/N38 harness boots three virtio disks (rootfs/boot/home as separate raw devices).
S01growhome needs the REAL card layout — MBR disk signature `43504c4f` @ byte 440 + `55aa`,
/home as the LAST partition, and ≥512 MiB unallocated tail — so the proof used ONE virtio
disk carrying the whole SD image (MBR + vda1 FAT + vda2 rootfs + vda3 home) written at offset 0
of a 4 GiB sparse file; the ~2.12 GiB beyond the image is the "free card space" the grow fills.

- Kernel: `~/d74/kernels/var-618-vm.xo1` (shipped-config variant, DRM_BOCHS=y — the kernel that
  started X cleanly on this rootfs family minutes earlier; TCG i386, -M pc, 256 MB card-class RAM,
  port 2236, serial → console.log, monitor socket for screendumps).
  Caveat: this variant reports 6.18.68 while the rootfs module tree is 6.18.70, so the
  `Starting modules:` modprobe line warns (`can't change directory to '6.18.68-olpcmodern'`).
  Cosmetic for this proof — everything the boot, X, the session and the grow path need is built-in;
  the grow itself is kernel-independent (BLKPG_RESIZE_PARTITION + EXT4_IOC_RESIZE_FS exist in
  both the .68 and .70 lines). N38's 618-side proof used its own 6.18.70 variants; the delta here
  is the GROW behaviour, not the kernel.
- SSH keys: combined operator pubkeys injected as `sshkeys.pub` at the FAT top level (the image's
  S49sshkeys installs them for root every boot — the proven d74/N38 path; the image itself ships
  no keys, N10 gate intact).
- Launcher: `~/launch-n39-vm.sh` on smarty (guards 1-3: image + SHA256SUMS, MBR geometry/signature,
  kernel/mtools/pubkeys/port-free + pidfile liveness; byte-identical-copy cmp; 4 GiB size guard;
  mdir verify of the injected key). Three launcher bugs found and fixed THIS run, all mine, all
  recorded: plain `dd` truncates its output (destroyed the 4 GiB sparse extent); `conv=sparse`
  overwrite onto a dirty file leaves stale bytes where the image has zeros (ghost FAT content —
  caught by the cmp guard, fixed with truncate -s 0 first); buildroot's host mtools has NO `mls`
  (verify must use `mdir`, and mtools prints long names column-padded: grep the bare stem).

## 2. Boot 1 — the grow (verbatim log lines, full captures in the evidence dir)

```
S01growhome: table written: MBR entry 3 (vda3) grown from 524288 to 4972544 sectors (card end,
             8388608 total); p1/p2 untouched, disk signature preserved
S01growhome: growing /dev/vda3 online: partition 4972544 -> 4972544 sectors, filesystem to
             2486272 blocks of 1024 bytes (/home stays mounted; EXT4_IOC_RESIZE_FS via python3)
S01growhome: grown in one boot: /home now fills 2545942528 bytes; online resize took 1 s;
             marker /home/.growhome-done written
```

- The growhome.log also carries the full sfdisk dump/edit: disk identifier 0x4f4c5043 preserved,
  p1/p2 byte-for-byte untouched, and sfdisk's OWN reread attempt failed with
  `Resource busy` exactly as the D71 v7 design predicts — the script's partx --update
  (BLKPG_RESIZE_PARTITION) step is what informed the running kernel (the next line read the
  partition back at 4972544 sectors before issuing the ioctl).
- In-guest state right after: df /home 2.2G (2.1G avail) vs /dev/root 1.4G; mounts still
  `/dev/vda3 /home ext4 rw,noatime`; markers `/home/.growhome-done` (285 B) +
  `/var/lib/growhome/started` (61 B) both present, boot-1 timestamps.
- Boot continued normally: Xorg OK, dropbear OK, session launcher OK.

## 3. Reboot test — the one-attempt gate

`sync; reboot` in-guest (no -no-reboot: QEMU reset in place). New boot_id, uptime 1 min at check.

- `/var/log/growhome.log`: `2026-12-21 23:00:34 S01growhome: already grown (marker
  /home/.growhome-done present), nothing to do` — the completion marker short-circuits before
  anything is touched.
- Console holds exactly FOUR S01growhome lines total across both boots: the three boot-1 grow
  lines + this one. No second `table written`, no second `growing ... online`: the ioctl was
  never re-attempted. (The A-152 started-marker gate was not even reached — the completion
  marker wins first, as designed.)
- df /home unchanged (2.2G, blockdev 2545942528 B); markers intact, still boot-1 timestamps;
  jarabe.main back up (session restarted itself).

## 4. Sugar reaches Home

Factory home is empty by design (only lost+found — checked host-side pre-boot); xweetx-session
creates /home/olpc + .config/.sugar on first boot, so the first session shows the intro wizard
(same as N38's 618 side; K19/A-158). Cleared with the established sequence: fresh ed25519
owner.keypair piped in, GSETTINGS_BACKEND=keyfile pinned, [org/sugarlabs/user] section appended,
clean session restart (n38-intro-fix.sh verbatim). Second session: jarabe.main up, no intro
process, radial Home vision-confirmed (activity ring: Calculate/Chat/Memorize/Paint/TurtleArt/
Write + toolbar; `home-boot2-radial-view.png`). This leg proves the grow did not break the
session path — /home was mounted rw through the whole resize and the session came up after it.

## 5. Findings for the architect (no action taken — rule 12)

1. **The log-persistence claim in the S01growhome header is wrong on this image.** The header
   says "/var/log is a symlink to /tmp, which is a real directory on the rootfs (nothing mounts
   tmpfs over it), so the log survives reboots" — but the image's own /etc/fstab carries
   `tmpfs /tmp tmpfs mode=1777`, and empirically the tmpfs mount wins: after the reboot
   /var/log/growhome.log holds ONLY the boot-2 line (100 B); the boot-1 audit trail is gone
   from the guest (the QEMU console capture preserves it — that is where this report quotes it
   from). Functional impact: NONE — both markers live on persistent partitions (/home and the
   rootfs) and survived; the gate logic never reads the log. Options if you want the log to
   survive: drop the tmpfs /tmp fstab line, or log to a rootfs path (e.g. /var/lib/growhome/).
   Your call; nothing changed here.
2. **The EBUSY-on-reread path behaved exactly per design** (sfdisk reread refused on the live
   disk; partx/BLKPG carried it) — worth keeping in the release notes' technical footnote since
   it is the reason the script exists in this shape (A-150/A-151 lineage).
3. **The 6.18.68-variant-kernel vs 6.18.70-module-tree mismatch is cosmetic** for VM proofs
   (modprobe warning only) — but a future VM-proof kernel should match the tree (N38 built
   var-618-70-vmv for exactly this); noted so nobody reads the modprobe line as a defect.

## 6. Deltas vs N38 (the row asks for deltas only)

- N38 proved: the two-kernel v02chat image builds, both kernels boot to Home in VMs, the A-175
  tar suite passes in-guest, the alt-kernel tag trap is closed in-tree. N39 adds ONE behavioural
  delta on the same lineage: S01growhome + the BINARIES/PARTX defconfig lines — and this report
  proves that delta end-to-end (grow once, marker gates retries, session unaffected).
- No kernel, rootfs or image change beyond the branch's staged patch; main stays frozen until
  N37; NOTHING merges unless the owner says yes (the row's rule) — if v0.1 takes the grow, N37
  picks up this branch's commit as-is.
- Build-time postcheck note (from this morning's build, re-verified here): the launcher's
  postcheck-1 `ls`-based tool probe false-FAILed sfdisk/partx (multi-operand ls requires ALL
  candidate paths; each tool lives at exactly one). Both tools ARE in the image — proven by a
  debugfs walk of the preserved image's rootfs partition (partx 140584 B /usr/sbin, sfdisk
  165156 B /sbin, S01growhome 22167 B /etc/init.d, all 100755) and by this VM run (the script
  found and used all four tools: sfdisk, partx, python3, dumpe2fs). Launcher fixed on smarty.

## 7. Evidence index

- `workshop/reports/n39-evidence-2026-12-21/vm-console.log` — full serial capture of the proof boot
  (grow lines + boot sequence); `vm-launcher.log` — guards/prep transcript.
- `workshop/reports/n39-evidence-2026-12-21/growhome-log-captures.txt` — verbatim /var/log/growhome.log
  from both boots (incl. the sfdisk dump/edit + the EBUSY line), captured via ssh pre-teardown.
- `workshop/reports/n39-evidence-2026-12-21/home-boot2-radial-view.png` — QEMU screendump, vision-confirmed
  radial Home (second session, post-grow, post-reboot lineage).
- smarty side kept: `~/n39-vm-grow/` (work dir: disk4g.img, boot-part.img, shots/, known_hosts),
  `~/launch-n39-vm.sh` (fixed), `~/launch-n39.sh` (postcheck-1 fix). D74 tenant (~/d74-vm,
  port 2231) untouched throughout. Proof VM stopped per rule 7.

## 8. Status of the N39 row

VM proof COMPLETE. Branch `n39-home-grow` @ `33dc1336` remains unmerged pending the owner's
v0.1 decision (A-177: "a ready option"; if yes, N37 takes this branch's commit). Next per
Instruction 44 / next-task.py: DESK lane (D81 staging; D82 queued per the board).