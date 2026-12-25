# D72 — ext4 online-resize oops: hardening the upstream draft (measurements COMPLETE)

Date: 2026-12-21 (cron-0230 run, ~02:30–04:05 PST). Card lane blocked (.152 down
since 01:46, see A-172), so this run executed D72 (A-157 §3 desk work): build
pristine kernels, re-measure the retry oops rate, check the upstream log, and
probe the post-cut filesystem state — everything the draft needs before the
owner decides to send it. **The draft remains `DRAFT for the owner — NOT SENT`
with no Signed-off-by; the send decision is the owner's alone.**

Full record: `patches/upstream-drafts/ext4-online-resize-oops.md` (updated by
this run), tools `tools/d72-*.sh` + `tools/d71-vm-harness.sh`, artifacts on
smarty (paths in §7).

---

## 1. Headline results

| kernel | source | arch | oops / trials | clean | first-fault signature |
|---|---|---|---|---|---|
| 6.18.68 (D71 baseline) | variant build | i586 | 9/10 | 1 | `python3`, `ext4_bg_num_gdb+0x1e/0xb0`, CR2 `0x40063` |
| 7.3.9 (D71 baseline) | variant build | i586 | 10/10 (+1/1 probe) | 0 | 9× `python3`, `ext4_resize_fs+0x853/0x1280`, CR2 `0x3000348`; 1× `ext4_get_group_desc+0x4d`, CR2 `0x3001b` |
| **6.18.69** | **pristine tarball** | i586 | **10/10** | 0 | all 10: `python3`, `ext4_bg_num_gdb+0x1e/0xb0`, CR2 `0x40063` — byte-identical to the 6.18.68 signature |
| **7.3.10** | **pristine tarball** | i586 | **10/10** | 0 | 9× `python3`, `ext4_resize_fs+0x853/0x1280`, CR2 `0x3000348` — identical to the 7.3.9 dominant signature; 1× `ext4lazyinit`, `__mutex_lock.constprop.0+0x106/0x5d0`, CR2 `0x3000304` |
| **7.4 final** | **pristine tarball** | i586 | **9/10** | 1 | 6× `python3` (5× `ext4_resize_fs+0x888/0x1270` CR2 `0x4000f`; 1× `+0x848` CR2 `0x2340`); 3× `ksoftirqd/0`, `rcu_process_callbacks+0x5a/0xb0`, CR2 `0xa88` |
| **6.18.69** | **pristine tarball** | **x86_64** | **8/10** (2 inconclusive) | 0 | all 8 identical: oops in `<IRQ>` `timerqueue_add+0x50/0xe0`, CR2 `0x000300030003001b`; interrupted frame: `python3` → `__ia32_compat_sys_ioctl` → `ext4_compat_ioctl` → `__ext4_ioctl` → `ext4_resize_fs+0x7aa` → `ext4_bg_has_super+0x30` |

Conclusions:

1. **The bug is unfixed through 7.4 final** (tagged 2026-12-20 12:38 PST; the
   newest mainline release when this run measured). Rates 9–10/10 throughout.
2. **Not a 32-bit artifact.** It reproduces on x86_64 (8/10; the 2
   inconclusive trials were transient guest-start stalls with empty consoles —
   zero recoveries observed on any arch).
3. **On x86_64 the manifestation escalates.** Instead of a read fault while
   walking the group-descriptor table (the i386 signature), the fault lands in
   *unrelated* kernel infrastructure (hrtimer/timerqueue) with ext4-family
   garbage in registers (RAX=RDX=`0x0003000300030003`) while the interrupted
   frame shows the CPU inside the resize path. Consistent with the resize code
   performing **wild writes** into unrelated kernel memory before the timer
   tick hits the corruption — a stronger severity argument than the read-side
   i386 fault alone. (Hypothesis, clearly labeled as such in the draft:
   correlation via the interrupted frame; no write-site proven yet.)
4. **The post-cut filesystem is structurally clean** (§5): the kernel oopses
   on its own stale/corrupted bookkeeping state, not on corrupt on-disk data.
5. **On 7.4 the retry oops can cascade**: 4 of the 9 oops retries produced
   ~2 MB consoles with ~1700 fault lines (after the first fault, RCU softirq,
   kworker and init repeatedly tripped the same corrupted state). D71-era
   consoles were 3–32 KB (single-digit faults). Verdict logic unaffected
   (first match wins), but the severity description should note it.

## 2. Kernels built (sub-step 1)

Method: `tools/d72-build-kernels.sh` — pristine cdn.kernel.org tarballs, the
D62 variant-builder method (`merge_config.sh -m -O`, Buildroot-exact
`-F0 -g0 -p1` patch application where applicable, gates on X86_32/X86_64 +
VIRTIO_BLK/VIRTIO_NET). Project patches verified to touch **nothing** in
`fs/ext4/` or `block/` → pristine sources are equivalent to variant builds for
the code under test, and a stronger claim upstream.

| kernel | tarball | sha256 (recorded) | config base | LOCALVERSION | bzImage |
|---|---|---|---|---|---|
| var-61869 | linux-6.18.69.tar.xz | `c69bc4aeda5eb41d8b150b2a019b9fdddffb6286c772ff6631a88c1f42c93a04` | shipped xo1-v02chat + qemu-test.fragment | `-olpcmodern` | 6,018,144 B |
| var-7310 | linux-7.3.10.tar.xz | `42d0e97a7573f377b98f372b69a71c4e7551c9694937917134f076d4961030a1` | 73d61 config + qemu-test.fragment | `-olpcmodern-k73d61` | 6,014,048 B |
| var-74 | linux-7.4.tar.xz (final) | fetched this run; sha recorded in `~/d72/logs/build-20261221T*.log` | 73d61 config + fragment | `-olpcmodern-k73d61` | 6,014,048 B |
| var-61869-x86_64 | linux-6.18.69.tar.xz | (same tarball) | 61869 i586 config → 64-bit conversion (`CONFIG_X86_32` choice stripped, `CONFIG_X86_64=y`, `CONFIG_IA32_EMULATION=y`) | `-olpcmodern` | 6,021,528 B |

- **7.4 FINAL substituted for the staged rc7**: A-157 was written against
  7.4-rc7; the mirror HEAD turned out to be the 7.4 final tag (2026-12-20
  12:38 −0800), newer and strictly better evidence. The rc7 tarball remains
  staged but unused. Disclosed in the draft.
- **ext4-option parity i586 ↔ x86_64**: `diff` of the two extracted option
  sets = **IDENTICAL** (verified directly, not just the builder's gate echo).
- All build gates passed (X86_32/X86_64 pin, VIRTIO_BLK/NET, MGEODE_LX off,
  M586MMX on for i586).

## 3. Oops-rate measurement (sub-step 2)

Harness: `tools/d71-vm-harness.sh` scenario `f-oops-rate`, ×10 trials per
kernel, cut +1 s into the grow, one retry boot per trial, v6 retry-path
script override (`~/d71-vm/S01growhome-v6`, sha `c2dbb726…` — the original
D71 measurement script, NOT the shipped v7 one-attempt mitigation, which would
suppress the very oops being measured). D72 knobs `D71_QEMU/D71_CPU/D71_MEM`
default byte-identically to the D71 command lines.

x86_64 leg: `qemu-system-x86_64 -cpu max -m 512`, same disk/recipe, gated
behind the new `selftest-x86` scenario (PASS — the i386 rootfs boots fully
under IA32 emulation: syslogd/udevd/Xorg/dropbear/session launcher all come
up). **Script variant required**: the field v6 script refuses non-i?86 (XO-1
arch guard, line 104); the x86_64 leg used
`~/d71-vm/S01growhome-v6-x86_64` = v6 with EXACTLY that one case-line
extended (`i?86)` → `i?86|x86_64)`), diff-verified; variant sha
`4ba1de2d42375d905dafd2c59b2464245c7af48dad7abcc385f86511fb30329c`. The guard
exists to keep the field script off XO-4s; a QEMU x86_64 test box is not an
XO-4 and the ext4 code under test is arch-independent C.

Trial-1 x86_64 oops (representative of all 8, verbatim key lines):

```
S01growhome: phase 2: vda3 is 66970451968 bytes but the filesystem is only
             18253612032 - growing (recovery; an earlier boot did not finish)
[    1.613927] BUG: unable to handle page fault for address: 000300030003001b
[    1.614557] Oops: 0000 [#1]
[    1.614799] CPU: 0 UID: 0 PID: 74 Comm: python3 Not tainted 6.18.69-olpcmodern #1 NONE
[    1.615031] RIP: 0010:timerqueue_add+0x50/0xe0
             RAX: 0003000300030003  RDX: 0003000300030003
[    1.616184] Call Trace: <IRQ> __hrtimer_run_queues ... hrtimer_interrupt
             </IRQ> <TASK> asm_sysvec_apic_timer_interrupt
             RIP: 0010:ext4_bg_has_super+0x30/0xf0
             ? ext4_resize_fs+0x7aa/0x1360
             __ext4_ioctl+0x11f2/0x1b10  ext4_compat_ioctl+0x67/0x2d0
             __ia32_compat_sys_ioctl+0x143/0x1c0 ... RCX: 0000000040086610
```

The 2 x86 inconclusive trials (f/2, f/3): retry VMs produced **0 console
bytes** for the full 150 s verdict window (transient guest-start stalls right
after the preceding VM kill; f/4 onward ran at the normal ~5 s/trial pace).
Kept as INCONCLUSIVE per the pre-registered verdict logic; not counted as
recoveries. The i586 legs had zero inconclusives (30/30 trials produced
verdicts).

Console-structure fidelity check: current runs' consoles show the same
signature timing as D71's archived evidence (first visible kernel message
`cs5535-clockevt` at ~0.14 s kernel time, first BUG at ~2.1 s) — the ~5 s
wall-clock per trial is normal for this setup, not a measurement artifact.

## 4. Upstream log check (sub-step 3)

Mirror: `~/d72/linux-mirror` (torvalds, blob:none, cloned 2026-12-20).
HEAD `87b69755cfd3` = **Linux 7.4**; `v7.4` = `bff023e2cc93`; mirror snapshot
predates nothing newer — `origin/master` == `v7.4` at snapshot time.

- `v7.3..v7.4` `fs/ext4/`: **165 commits**; `fs/ext4/resize.c` + `super.c`:
  **24 commits**. `v7.3..origin/master`: identical counts (no post-7.4 ext4
  changes in the snapshot).
- **No commit looks like a fix for the retry-after-cut oops.** Closest
  adjacency (none confirmed related): `eb63eca72747` "ext4: stop
  verify_reserved_gdb() one entry short of the block" (GDT verification
  boundary); the DISKSIZE_GROW_PENDING series (`16852f1d3c39`, `53fe71a6bcad`,
  `02a59b693ea2`, `ee6539fc9eb0`, `09e4d8701614`, `e766cff47121`, `b7e23e058354`,
  `1b15129d9af7`, `2309d96c93ce` — clear the pending flag on truncate/error);
  `c70aa271b595` KUnit tests for resize.c (they evidently do not cover the
  interrupted-retry state, since the bug persists through 7.4).
- Implication for the draft: as of the 7.4 final release there is **no known
  upstream fix**; the report should say the bug reproduces on the newest
  release at measurement time.

## 5. Post-cut filesystem state (sub-step 4)

Tool: `tools/d72-fsprobe.sh` — one recipe cut (var-618/6.18.68 guest, 64 GiB
disk, v6 script, cut +1 s into the grow), post-cut partition table captured,
p3 extracted (`dd`, skip/start per the captured table), `e2fsck -fn` on the
**copy**, `dumpe2fs -h`. Two runs (under load, and on an idle machine):

- Both cuts landed in the "ioctl in progress, superblock not yet extended"
  window: table shows p3 grown to 130,801,664 sectors; the on-disk superblock
  still reports **262,144 blocks (the original 256 MiB)**.
- `e2fsck 1.47.4` exit code **0**, `Filesystem state: clean`. Only three
  discrepancies, all counter/flag-level: free blocks count wrong (sb 0 vs
  counted 235,353), free inodes count wrong (sb 0 vs counted 65,524),
  `orphan_present` set but orphan file clean. Journal replay skipped by design
  (`-n`). All structural passes (inodes, directories, connectivity, refcounts,
  group summaries) clean.
- **Answer to the row's question: the kernel oopses on a structurally
  CONSISTENT filesystem** (stale superblock counters + dirty journal — exactly
  the "pending journal recovery" state), not on corrupt on-disk structures.
- Caveat (disclosed in the draft): D71-era measurement cuts landed later in
  the resize (their retry phase-2 lines report the fs part-grown at
  18,253,612,032 bytes ≈ 17.4 GiB); e2fsck was not run on that exact
  transient state. The cut point varies with guest speed/load (+1..+3 s
  detection granularity). Both states are "interrupted mid-resize"; the
  structural-cleanliness conclusion held at both points probed.

## 6. Fidelity / integrity notes

- Harness changes strictly additive: `D71_QEMU/D71_CPU/D71_MEM` default to
  the exact D71 values (`qemu-system-i386`, `pentium2`, `256`) → previously
  recorded measurements remain reproducible byte-for-byte. New `selftest-x86`
  scenario is gated and non-measuring.
- i586 legs ran the unmodified v6 script (sha `c2dbb726…` = the recorded D71
  original). Only the x86_64 leg used the one-line arch-guard variant (sha
  `4ba1de2d…`, diff-verified, §3).
- Verdict logic unchanged (first OOPS-pattern match wins; `OOPS_PAT` covers
  Oops/BUG/panic/RIP/gpf/Fatal-exception). The 7.4 storm consoles (~1700
  fault lines) still count once.
- No project patch touches `fs/ext4/` or `block/` → pristine tarball sources
  exercise identical code.

## 7. Artifacts and reproduction

 smarty (build host):
- Kernels: `~/d72/kernels/var-{61869,7310,74,61869-x86_64}.xo1` (+ `.config`s)
- Build/suite logs: `~/d72/logs/{build,suite,x86leg,selftest-x86}-2026122*.log`
- Per-leg verdict artifacts: `~/d71-vm/artifacts/f-{61869-i586,7310-i586,74-i586,61869-x86_64}-20261221T*/`
  (summary.txt + all cut/retry consoles)
- fsprobe: `~/d72/results/fsprobe-{20261221T111651Z,20261221T113313Z}/`
  (probe.log, table-after-cut.txt, p3-postcut.img+sha256, e2fsck-fn.txt,
  dumpe2fs-head.txt, superblock-summary.txt); parity files
  `~/d72/results/ext4-opts-*.txt`
- Scripts: `~/d71-vm/S01growhome-v6{,-x86_64}`

Repo: `tools/d72-build-kernels.sh`, `tools/d72-suite.sh`,
`tools/d72-run-x86-leg.sh`, `tools/d72-fsprobe.sh`,
`tools/d71-vm-harness.sh` (additive knobs + `selftest-x86`).
Re-run: build → `sh tools/d72-build-kernels.sh`; measure → `sh
tools/d72-suite.sh` (or the standalone x86 runner); probe → `sh
tools/d72-fsprobe.sh`.

## 8. What changed for the draft / what the owner still decides

- Draft updated: kernels-tested table (4 new rows incl. x86_64), summary
  (persistence through 7.4 final; not 32-bit-only; x86_64 wild-write
  escalation; 7.4 cascade note), new "Upstream log check" and "Post-cut
  filesystem state" sections, provenance. **Still DRAFT, NOT SENT, no
  Signed-off-by.**
- The old ask "confirm on vanilla stable kernels" is now largely met: the new
  numbers are pristine-tarball builds. Residual gap (disclosed): configs are
  the project's shipped configs + a test-only fragment (virtio/586+MMX), not
  stock distro configs; the owner may optionally re-verify with a distro
  config before sending.
- Send/no-send, recipient and wording remain the owner's call
  (patches/upstream-drafts/README.md: "the owner sends, never the agent").

## 9. Run incidents (for the record)

- `git push` rejected mid-run (A-172 landed as `673de4f`); resolved with
  `pull --rebase`; A-172 acked in the status block same run.
- fsprobe launch failed twice on shell `cd`-precedence (backgrounded list
  swallowed the `cd`; second launch ran from `~`); fixed with absolute paths —
  both probe runs completed.
- The suite's original x86 section had two bugs (selftest used the unpatched
  v6 override; no trial run after the selftest). Fixed in `bc7fde0` (one-line
  variant + standalone `tools/d72-run-x86-leg.sh`); the leg's results above
  come from the fixed runner.
- x86 f/2–f/3 transient 0-byte consoles (§3) — no action needed beyond
  disclosure.