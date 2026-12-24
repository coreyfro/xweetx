# DRAFT — ext4: oops when EXT4_IOC_RESIZE_FS retries a resize interrupted by power loss

**Status: DRAFT for the owner — NOT SENT.** Per architect ruling A-152 §3 and
the standing repo rule (patches/upstream-drafts/README.md: "the owner sends,
never the agent"), nothing here has been sent anywhere and there is deliberately
NO Signed-off-by. As of 2026-12-21 (D72) the numbers below include
**pristine-tarball builds** of 6.18.69, 7.3.10 and **7.4 final** (the newest
mainline release at measurement time) plus an x86_64 leg — the bug reproduces
on all of them. Residual pre-send option for the owner: re-verify with stock
distro configs (ours are project configs + a test-only fragment; see "Kernels
tested"). Recipient suggestion: linux-ext4 (with CC to the ext4 maintainers);
the issue-note shape below is paste-ready once the owner is satisfied.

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
| 6.18.69 (**pristine tarball**) | **10 / 10** | 0 | all 10: `EIP: ext4_bg_num_gdb+0x1e/0xb0`, `CR2: 0x40063` — identical to the 6.18.68 signature |
| 7.3.10 (**pristine tarball**) | **10 / 10** | 0 | 9×: `EIP: ext4_resize_fs+0x853/0x1280`, `CR2: 0x3000348` — identical to the 7.3.9 dominant signature; 1×: `ext4lazyinit`, `__mutex_lock.constprop.0+0x106/0x5d0`, `CR2: 0x3000304` |
| **7.4 final** (**pristine tarball**) | **9 / 10** | 1 | 6× `python3` (5×: `ext4_resize_fs+0x888/0x1270`, `CR2: 0x4000f`; 1×: `+0x848`, `CR2: 0x2340`); 3×: `ksoftirqd/0`, `rcu_process_callbacks+0x5a/0xb0`, `CR2: 0xa88` |
| 6.18.69 (**pristine**, **x86_64**) | **8 / 10** (2 inconclusive) | 0 | all 8 identical: oops in `<IRQ>` `timerqueue_add+0x50/0xe0`, `CR2: 0x000300030003001b`; interrupted frame inside the resize path (below) |

The first five rows are i586 (32-bit) guests. The x86_64 row deserves a word:
the fault lands in *unrelated* infrastructure (the hrtimer/timerqueue code)
with ext4-family garbage in registers (`RAX: RDX: 0x0003000300030003`) while
the interrupted frame shows the CPU inside the resize ioctl path — consistent
with the resize code corrupting adjacent kernel memory before an unrelated
timer tick hits it. On 64-bit the manifestation therefore looks like wild
writes, not just a read-side group-descriptor walk fault. (That is a
hypothesis from the register/interrupted-frame evidence, not a proven
write-site.) On 7.4 four of the nine oops retries then cascaded into repeated
fault storms (~1700 fault lines per console: RCU softirq, kworker and init
trip the same corrupted state after the first fault); the 32-bit consoles of
the D71 era were single faults. Verdict counting is first-match-wins, so the
rates above are unaffected.

Every i386 crash: `Comm: python3` (the ioctl caller), `ECX: 0x40086610`
(= `EXT4_IOC_RESIZE_FS`), call path `__ext4_ioctl` (7.3.x traces) /
`ext4_resize_fs → ext4_bg_num_gdb` (6.18). The faulting addresses look like
small integers (block/group numbers?) dereferenced as pointers — all three
crash sites walk the group-descriptor table. The 7.3.10 lazyinit fault and the
7.4 `rcu_process_callbacks` faults are the same corrupted-pointer family
surfacing in whichever task touches the stale bookkeeping first.

A **fresh** grow (no preceding cut) never oopsed in any of our tests (dozens
of boots: 4 GiB and 62.4 GiB grows, repeated). The earlier single observation
(1 panic / 1 clean resume on identical card state) undersampled it: the clean
case is the rare one (~1/10 on 6.18.68, 0/11 on 7.3.9; D72: 0/10 on 6.18.69,
0/10 on 7.3.10, 1/10 on 7.4 final, 0 recoveries among the 8 conclusive
x86_64 trials).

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

6.18.69 x86_64 (the 64-bit manifestation; identical in all 8 oops trials):

```
S01growhome: phase 2: vda3 is 66970451968 bytes but the filesystem is only
             18253612032 - growing (recovery; an earlier boot did not finish)
[    1.613927] BUG: unable to handle page fault for address: 000300030003001b
[    1.614424] #PF: supervisor read access in kernel mode
[    1.614475] #PF: error_code(0x0000) - not-present page
[    1.614799] CPU: 0 UID: 0 PID: 74 Comm: python3 Not tainted 6.18.69-olpcmodern #1 NONE
[    1.615031] RIP: 0010:timerqueue_add+0x50/0xe0
               RAX: 0003000300030003   RDX: 0003000300030003
[    1.616184] Call Trace:
[    1.616413]  <IRQ>
[    1.616503]   __hrtimer_run_queues.constprop.0+0x160/0x1a0
[    1.616636]   hrtimer_interrupt+0xec/0x220
[    1.616802]  </IRQ> <TASK>
[    1.616902]  RIP: 0010:ext4_bg_has_super+0x30/0xf0
[    1.617411]  ? ext4_resize_fs+0x7aa/0x1360
[    1.617482]  __ext4_ioctl+0x11f2/0x1b10
[    1.617519]  ext4_compat_ioctl+0x67/0x2d0
[    1.617556]  __ia32_compat_sys_ioctl+0x143/0x1c0
               (RCX: 0000000040086610 <- EXT4_IOC_RESIZE_FS)
```

The guest was a 32-bit userspace under IA32 emulation on a 64-bit kernel; the
`<IRQ>` frame is where the fault landed, the `<TASK>` frame (interrupted) is
where the CPU actually was — inside the resize ioctl path.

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

Expected (buggy) result: the kernel oopses during step 6 — 9/10 on 6.18.68,
10/10 on 7.3.9; D72 re-measurement on pristine builds: 10/10 on 6.18.69,
10/10 on 7.3.10, 9/10 on 7.4 final, 8/10 on 6.18.69/x86_64 (2 inconclusive).
Expected (correct) result: the resize completes.

Aftermath observed: the crashing kernel is dead (6.18 prints "Fatal exception
in interrupt"; 7.3.9 an Oops). After a reboot the filesystem recovers via
journal replay, /home stays part-grown and fully usable, and the data is
intact — a 2000-directory seed survived every one of the 21 trials. The card
/ disk is not bricked; but a user who pulls power once during a first-boot
grow and reboots hits a kernel crash ~90–100 % of the time. Single-ioctl
userspace trigger => local-DoS class at minimum.

## Kernels tested

D71 baselines (2026-12-20, variant builds):

- `6.18.68-olpcmodern` — XWEETX/BEETX D62 variant build (built 2026-12-19,
  smarty build tree; configs available in the repo/build host on request).
  9/10 retry oops.
- `7.3.9-olpcmodern-k73d61` — same tree, `CONFIG_LOCALVERSION="-olpcmodern-
  k73d61"`, PREEMPTLAZY (built 2026-12-19). 10/10 (+1/1 probe) retry oops.

D72 re-measurement (2026-12-21, **pristine cdn.kernel.org tarballs**, project
patches verified to touch nothing in `fs/ext4/` or `block/` — so these exercise
the same code as the variant builds, minus any project delta):

- `6.18.69-olpcmodern` — linux-6.18.69.tar.xz, sha256
  `c69bc4aeda5eb41d8b150b2a019b9fdddffb6286c772ff6631a88c1f42c93a04`; shipped
  project config + test-only fragment; i586. 10/10 retry oops.
- `7.3.10-olpcmodern-k73d61` — linux-7.3.10.tar.xz, sha256
  `42d0e97a7573f377b98f372b69a71c4e7551c9694937917134f076d4961030a1`; 73d61
  config + fragment; i586. 10/10 retry oops.
- `7.4-olpcmodern-k73d61` — **linux-7.4.tar.xz (final release, tagged
  2026-12-20)**; same config base; i586. 9/10 retry oops, 1 clean. (An
  earlier draft revision was scoped against 7.4-rc7; the final release
  supersedes it.)
- `6.18.69-olpcmodern` **x86_64** — same tarball, 64-bit conversion with
  `CONFIG_IA32_EMULATION=y` so the identical 32-bit test rootfs boots
  unchanged; ext4 option set diff-identical to the i586 build. 8/10 oops,
  2 inconclusive (empty-console guest-start stalls), 0 clean.

Residual gap, disclosed for the send decision: configs above are the project's
shipped configs plus a test-only fragment (virtio/586+MMX), not stock distro
configs. The sources, geometry, ioctl and cut method are generic. A distro-
config re-run is optional pre-send hardening, not a known sensitivity.

## Upstream log check (v7.3 → v7.4 final, mirror snapshot 2026-12-20)

165 commits touch `fs/ext4/` between v7.3 and v7.4 (24 in `resize.c`/
`super.c`); the torvalds mirror HEAD at snapshot time **is** v7.4 (no
newer ext4 commits exist upstream yet). **None of them is a fix for this
bug** — it reproduces 9–10/10 on 7.4 final. Closest-looking adjacency, none
confirmed related: `eb63eca72747` ("ext4: stop verify_reserved_gdb() one
entry short of the block"); the DISKSIZE_GROW_PENDING series (clear the
pending flag on truncate/error); `c70aa271b595` (KUnit tests for
`fs/ext4/resize.c` — which evidently do not cover the interrupted-retry
state). If the owner sends, the report can state: *reproduces on the newest
mainline release as of 2026-12-20; no fix found in the v7.3→v7.4 ext4 log.*

## Post-cut filesystem state (e2fsck probe)

Two probe runs (one under load, one idle): after the recipe cut, the
partition table shows p3 grown to the full disk, while the on-disk
superblock still reports the original 256 MiB (the cut lands while the
resize ioctl is in progress). `e2fsck -fn` on a copy of the extracted
partition: **exit 0, `Filesystem state: clean`** — all structural passes
(inodes, directories, connectivity, refcounts, group summaries) clean. Only
counter/flag-level discrepancies: stale free-block and free-inode counts in
the superblock (0 recorded vs 235,353 / 65,524 counted) and `orphan_present`
set with a clean orphan file; journal replay skipped by design (`-n`).

So the kernel oopses on a **structurally consistent** filesystem with stale
superblock bookkeeping and a dirty journal — not on corrupt on-disk data.
Caveat: the D71-era measurement cuts landed slightly later in the resize
(their retry logs report the fs part-grown at ~17.4 GiB); e2fsck was run on
the earlier cut window both times. Both are "interrupted mid-resize" states;
cleanliness held at both probed points.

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
- Hardened: D72 (A-157 §3), 2026-12-21 — pristine-tarball builds
  (`tools/d72-build-kernels.sh`), re-measurement ×4 legs incl. x86_64
  (`tools/d72-suite.sh`, `tools/d72-run-x86-leg.sh`), upstream log check
  (torvalds mirror), e2fsck probes (`tools/d72-fsprobe.sh`). Full internal
  record incl. shas, artifact paths and the x86_64 script-variant disclosure:
  XWEETX repo `workshop/reports/d72-ext4-hardening-2026-12-21.md`. Per-trial consoles
  and summaries on the build host under `~/d71-vm/artifacts/f-*-20261221T*/`
  and `~/d72/results/fsprobe-*/` (retained; see the report for exact paths).
- Full per-trial console logs, the v7 mitigation proof (scenario e), and the
  measurement summary: XWEETX repo `workshop/reports/d71-evidence-2026-12-20/`
  (`f618/`, `f73/` incl. `probe-oops.console`, `e-run8/`, `f-summary.txt`,
  `suite-run9-*.log`).
- Architect ruling that ordered mitigation-first-then-measure: A-152
  (workshop/HERMES-NEXT.md); implementation: staged patch
  `patches/ask/d71-s01growhome-first-boot-home-grow.patch` (v7).