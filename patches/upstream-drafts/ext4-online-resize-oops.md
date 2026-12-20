# DRAFT — ext4: oops when EXT4_IOC_RESIZE_FS retries a resize interrupted by power loss

**Status: DRAFT for the owner — NOT SENT.** Per architect ruling A-152 §3 and the
standing repo rule (patches/upstream-drafts/README.md: "the owner sends, never the
agent"), nothing here has been sent anywhere and there is deliberately NO
Signed-off-by. Before sending, the owner should confirm the bug on vanilla
stable kernels (both kernels we measured are project variant builds — see
"Kernels tested"). Recipient suggestion: linux-ext4 (with CC to the ext4
maintainers); the issue-note shape below is paste-ready once re-verified.

## Summary

Retrying an **online** ext4 resize (`EXT4_IOC_RESIZE_FS`, the ioctl resize2fs'
online path issues) on a filesystem whose **previous online resize was
interrupted by a power loss** oopses the kernel — reproducibly, from a single
userspace ioctl on a mounted filesystem. Measured rates (QEMU, cut +1 s into
the grow, one retry boot per trial):

| kernel | oops / trials | clean | signature |
|---|---|---|---|
| 6.18.68 (variant build) | **9 / 10** | 1 | all 9: `EIP: ext4_bg_num_gdb+0x1e/0xb0`, `CR2: 0x40063`, "Fatal exception in interrupt" |
| 7.3.9 (variant build) | **10 / 10** (+1/1 probe) | 0 | 9×: `EIP: ext4_resize_fs+0x853/0x1280`, `CR2: 0x3000348`; 1×: `EIP: ext4_get_group_desc+0x4d/0xc0`, `CR2: 0x3001b` |

Every crash: `Comm: python3` (the ioctl caller), `ECX: 0x40086610`
(= `EXT4_IOC_RESIZE_FS`), call path `__ext4_ioctl` (7.3.9 traces) /
`ext4_resize_fs → ext4_bg_num_gdb` (6.18). The faulting addresses look like
small integers (block/group numbers?) dereferenced as pointers — all three
crash sites walk the group-descriptor table.

A **fresh** grow (no preceding cut) never oopsed in any of our tests (dozens
of boots: 4 GiB and 62.4 GiB grows, repeated). The earlier single observation
(1 panic / 1 clean resume on identical card state) undersampled it: the clean
case is the rare one (~1/10 on 6.18, 0/11 on 7.3.9).

## Crash traces (verbatim excerpts, full consoles in the evidence dir)

6.18.68 (representative of 9/9; from run 9 trial 1, identical EIP to the
first observation in D71 run 7):

```
S01growhome: growing /dev/vda3 online (recovery): filesystem to 65400832 blocks ...
...
Fatal exception in interrupt
EIP:  ext4_bg_num_gdb+0x1e/0xb0   CR2: 0x00040063
Call Trace: ext4_resize_fs+... <- __ext4_ioctl   (ECX = 0x40086610)
```

7.3.9 (from the 7.3.9 probe; 9/10 trials byte-identical EIP/CR2, 1/10 in
`ext4_get_group_desc`):

```
S01growhome: phase 2: vda3 is 66970451968 bytes but the filesystem is only
             33957086208 - growing (recovery; an earlier boot did not finish)
S01growhome: growing /dev/vda3 online (recovery): filesystem to 65400832 blocks ...
[    2.064469] BUG: unable to handle page fault for address: 03000348
[    2.064857] #PF: supervisor read access in kernel mode
[    2.064921] #PF: error_code(0x0000) - not-present page
[    2.065102] Oops: 0000 [#1]
[    2.065239] CPU: 0 UID: 0 PID: 74 Comm: python3 Not tainted 7.3.9-olpcmodern-k73d61 #1 PREEMPTLAZY
[    2.065510] EIP: ext4_resize_fs+0x853/0x1280
[    2.066074] CR2: 03000348   (EDX: 03000300 in the same frame)
[    2.066839] __ext4_ioctl+0x1265/0x1820
[    2.067684] ECX: 40086610   <- our EXT4_IOC_RESIZE_FS
[    2.068208] ---[ end trace ]---
```

## Exact reproduction recipe

Environment: QEMU TCG, `qemu-system-i386 -M pc -cpu pentium2 -m 256 -smp 1
-no-reboot -kernel <bzImage> -append "console=ttyS0,115200 root=PARTUUID=...
rw rootwait loglevel=4" -drive file=<disk>,format=raw,if=virtio`. Any
32-bit x86 Linux guest with ext4 works; our guest is a Buildroot image.

Disk geometry (our card layout — the only project-specific part we know of):
MBR; p1 FAT (boot), p2 ext4 (root), **p3 ext4 = LAST partition** (home).
The image is truncated so a large unpartitioned tail (~60 GiB in our runs)
follows p3. p3's filesystem: **1 KiB blocks, 256 reserved GDT blocks**,
initially 256 MiB (mkfs.ext4 defaults for that size).

Steps:

1. Boot the guest; /home (p3) is mounted.
2. Grow the MBR entry for p3 so it extends to the end of the disk
   (we used `sfdisk --no-reread` on sector 0), then tell the running kernel
   the new partition size with `partx --update` (BLKPG_RESIZE_PARTITION;
   BLKRRPART answers -EBUSY while the partition is in use).
3. Issue the online resize from userspace on a **read-only fd of the mount
   point** (size in filesystem blocks):

   ```sh
   python3 -c 'import fcntl,os,struct,sys; fd=os.open("/home",os.O_RDONLY); \
     fcntl.ioctl(fd,0x40086610,struct.pack("Q",int(sys.argv[1])))' <NEW_BLOCKS>
   ```

   (`EXT4_IOC_RESIZE_FS = _IOW('f',16,__u64) = 0x40086610` — exactly what
   resize2fs' online path issues; no block device is opened for writing.)
4. **Power-cut** the VM +1 s after the ioctl starts (we `kill -9`'d QEMU).
   Under TCG the grow reaches roughly 30–50 % before the cut.
5. Boot again. The journal replays; /home mounts and works, but the
   filesystem does NOT fill the partition (it stopped part-grown).
6. Re-issue step 3 (our script's automatic retry did exactly this; a manual
   retry through the same ioctl is all we tested — `resize2fs` online retry
   should follow the same kernel path but we did not test it).

Expected (buggy) result: the kernel oopses during step 6 — 9/10 on
6.18.68, 10/10 on 7.3.9. Expected (correct) result: the resize completes.

Aftermath observed: the crashing kernel is dead (6.18 prints "Fatal exception
in interrupt"; 7.3.9 an Oops). After a reboot the filesystem recovers via
journal replay, /home stays part-grown and fully usable, and the data is
intact — a 2000-directory seed survived every one of the 21 trials. The card
/ disk is not bricked; but a user who pulls power once during a first-boot
grow and reboots hits a kernel crash ~90–100 % of the time. Single-ioctl
userspace trigger => local-DoS class at minimum.

## Kernels tested

- `6.18.68-olpcmodern` — XWEETX/BEETX D62 variant build (built 2026-12-19,
  smarty build tree; configs available in the repo/build host on request).
  9/10 retry oops.
- `7.3.9-olpcmodern-k73d61` — same tree, `CONFIG_LOCALVERSION="-olpcmodern-
  k73d61"`, PREEMPTLAZY (built 2026-12-19). 10/10 (+1/1 probe) retry oops.
- **NOT tested on vanilla kernels.** The owner should reproduce on stock
  6.18.y / 7.3.y (or newer stable) before sending; everything else in this
  recipe is geometry- and ioctl-level, not project-specific.

## Our mitigation (context only — not part of an upstream report)

XWEETX images now give every card at most ONE resize attempt: a rootfs marker
(`/var/lib/growhome/started`) is written and `sync`ed immediately before the
ioctl, and any boot that finds the marker with an incomplete grow never calls
the ioctl again (it logs "grow interrupted; /home stays at its current size;
grow it by hand" and continues). This removes the retry entirely on our
images; the kernel bug remains for anyone else performing online resizes.

## Evidence / provenance

- Discovered: D71 (first-boot /home auto-grow) run 7, 2026-12-20; measured:
  run 9 same day (A-152 §2), harness `tools/d71-vm-harness.sh` scenario
  `f-oops-rate` (knobs: `D71_KERNEL`, `D71_TRIALS`).
- Full per-trial console logs, the v7 mitigation proof (scenario e), and the
  measurement summary: XWEETX repo `reports/d71-evidence-2026-12-20/`
  (`f618/`, `f73/` incl. `probe-oops.console`, `e-run8/`, `f-summary.txt`,
  `suite-run9-*.log`).
- Architect ruling that ordered mitigation-first-then-measure: A-152
  (docs/HERMES-NEXT.md); implementation: staged patch
  `patches/ask/d71-s01growhome-first-boot-home-grow.patch` (v7).