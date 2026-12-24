# XO-1: geode on 6166m, first-run screen, and kernel benchmarks — 2026-12-06 (Instruction 2)

**Agent:** Hermes (systems, Pi 5). **Device:** XO-1 at 192.168.3.152. **Instruction:** 2 (repo mailbox, rule 11).
**Tools:** `scripts/build-alt-kernel.sh`, `tools/xo-kernel-deploy.sh`, `tools/kernel-ab.sh` (BENCH=1), `tools/xo-bench.sh`.
Run log: `~/Build/Personal/build-logs/kernel-ab-bench-6166m-2026-12-06.log`; A/B report
`workshop/reports/kernel-ab-xo1-20261206T1717Z.md` + raw `workshop/reports/kernel-ab-raw/xo1-20261206T1717Z/` (committed).

## Step 1 — trial kernel 6166m (6.18.66 + Pegasus + MSR)

`scripts/build-alt-kernel.sh xo1 ~/Build/Personal/k6166/linux-6.18.66 6166m` — EXIT=0:
Pegasus patch reported **"already in the tree"**; no MISMATCH lines; build `.config` has
**CONFIG_X86_MSR=y**; release **6.18.66-olpcmodern-k6166m**; `kernel-xo1-6166m.tar` + sha256 in
`buildroot/output/alt-kernels/`. Deployed with `tools/xo-kernel-deploy.sh` (script-verified
sha256 f668e354...37 on `/boot/boot/k6166m.xo1` + modules). The fixed `/usr/sbin/xo-sugar-chroot`
(chmod-644) copied the usual way: sha256 34e19890...77 identical both ends, 755.

## Step 2 — first-run screen / home view: BLOCKED, then answered by the architect

Seeded the profile per instruction (nick=XO-tester, color=#FF2B34,#005FE4), verified visible through
gconfd — but Sugar showed the first-run colour page in **3 consecutive sessions** (16:39, 16:50,
17:03 UTC); avatar colour differed per session (not derived from the seeded colour). Screenshots:
`workshop/reports/sugar-aboutme-{1639,1650,1703}-2026-12-06.png`.

Findings that fed the architect's answer (Instruction 3): the on-screen string "Click to change
color:" lives in `extensions/cpsection/aboutme/view.pyo`; `jarabe/intro/window.pyc` (which my
searches found unimported *within jarabe*) reads `/desktop/sugar/user/{nick,color}` and generates
an **owner key pair** ("Valid key pair found, skipping generation.", `ssh-keygen -q -t dsa`,
owner.keys/.pubs); `~/.sugar/default/` had **no owner key**; gconfd's per-user source is
`~/.config/gconf`, not `~/.gconf` (the instruction's `--config-source` wrote where the daemon
never reads — I seeded both; the page still showed). The architect settled it from the Sugar
source: the panel is `jarabe.intro` via `intro.check_profile()` in `/usr/bin/sugar-session`
(outside `jarabe/`); `is_valid()` needs nick + colour + **owner key pair**, and Sugar 0.96 accepts
**only DSA** — the image has no `ssh-keygen` (dropbear only), so no key is ever made and the
first-run screen returns at every login. Fixed in commit 2308330 (sugar-toolkit 0002 + sugar 0002:
accept ed25519/RSA/ECDSA + dropbearkey format; make the key with `dropbearkey -t ed25519`).
Instruction 3 completes this (rebuild + clean first run + home view).

## Step 3 — geode on the trial kernel: MSR fixed, driver segfaults

Under lock systems ("geode trial", 60 min): `xo-kernel try 6166m` + reboot -> running
6.18.66-olpcmodern-k6166m (bootid 457dab3d...), `xo-kernel ok`.

- **`/dev/cpu/0/msr` exists** (crw------- 2022:0) — the CONFIG_X86_MSR fix works; the old fatal
  (`Unable to open /dev/cpu/0/msr`) is gone.
- geode_drv.so loads and probes: `PCI:*(0@0:1:1) 1022:2081:100b:0030` (Geode LX), `Matched geode
  as autoconfigured driver 0`, "GEODE: Driver for AMD Geode Chipsets: Geode LX, Geode GX",
  `AmdPciProbe: Probing for supported devices!`, "Creating default Display subsection",
  "Depth 24, framebuffer bpp 32", **"No DCON is present"** (t=70.755)...
- ...then **`(EE) Segmentation fault at address 0x0`** -> `Caught signal 11. Server aborting`.
  Xorg dead; no screenshot possible (no display). No kernel segfault line in dmesg.
- geode_drv.so strings: `/sys/devices/platform/dcon/freeze`, `/sys/devices/platform/dcon/sleep`,
  `No DCON is present`, `DCON detected.`, ` DCON: %s`.
- At probe time **both nodes existed**: `/sys/devices/platform/dcon/freeze` (=0, root 644) and
  `sleep` (rw), plus mode/monochrome/resumeline/backlight. So geode's DCON detection failed
  *despite* the nodes, then NULL-derefs. Hypothesis: a check mismatch (value read, path/name, or
  probe ordering) and the "no DCON" path dereferences a NULL DCON pointer. Driver source will show
  it; I did not touch the driver (rule 6).
- Related: Sugar's shell.log "Cannot unfreeze the DCON" is likely the same node with a permissions
  problem — `freeze` is root:root 644 and Sugar runs as olpc (write -> EACCES).

Restored per instruction: `10-fbdev.conf` moved back, rebooted to active (one-shot trial consumed;
bootid e5e3b10c...), X up on fbdev (pid 176, 16bpp, slot 0@0:1:1), `xo-kernel status`
running=active=618d, lock released.

## Step 4 — benchmarks with the memory breakdown (no Sugar)

`BENCH=1 tools/kernel-ab.sh 192.168.3.152 xo1 618d 6166m 73`, 17:17-17:33 UTC. All three BOOTED;
smoke identical and passing on all (identity, services, olpc_dcon, usb8xxx, touchpad, backlight,
wifi, route 192.168.3.1, gateway ping, year, time sync; dmesg_errors=3 baseline). Back on k618d.

| bench | k618d (6.18.60) | k6166m (6.18.66) | k73 (7.3.4) | stock (recon) |
|---|---|---|---|---|
| awk_loop_s | 52.88 | 52.88 | 53.44 | 8.84 |
| py_loop_s | 8.92 | 8.75 | 8.67 | 10.80 |
| py_start_x5_s | 1.19 | 1.07 | 1.08 | 1.87 |
| md5_64mb_s | 5.57 | 5.61 | 5.68 | 2.77 |
| sha1_64mb_s | 12.32 | 12.34 | 12.41 | 6.95 |
| sha256_64mb_s | 17.73 | 17.72 | 17.80 | 12.80 |
| dd_zero_mbps | 1066 | 1066 | 1066 | 576 |
| **mem_used_kb** | **35760** | **36208** | **17280** | — |
| mem_available_kb | 188224 | 188080 | 206692 | — |
| mem_anon_kb | 7028 | 7152 | 7160 | — |
| mem_slab_kb | 6088 | 6632 | 7952 | — |
| mem_kstack_kb | 504 | 520 | 544 | — |
| mem_pagetables_kb | 400 | 440 | 436 | — |
| mem_shmem_kb | 272 | 272 | 272 | — |
| mem_percpu_kb | 32 | 32 | 32 | — |
| mem_vmalloc_kb | 420 | 420 | 388 | — |

Observations:

1. The three kernels are benchmark-identical within noise on every CPU row; the awk gap is
   `/usr/bin/awk -> busybox` (~6x stock's awk) — userspace, not kernel.
2. **The memory-breakdown rows do not localise the ~18.5 MB k73 gap**: anon is identical (~7.1 MB),
   k73's *slab is higher* (7952 vs 6088/6632), kstack/pagetables/shmem/percpu/vmalloc are within
   noise. `mem_available` confirms a real difference (206692 vs ~188100 — k73 has ~18.5 MB more
   free+reclaimable at the same post-boot point), and the bzImage sizes are near-identical
   (k618d 5,304,832 B vs k73 5,497,344 B compressed), so it is not image size either. Left for the
   architect to interpret — the breakdown rows sum to *less* usage on k73 while `used` is lower,
   which points outside the enumerated categories (early reservations / cached accounting?).
3. `bench_sugar_procs=0` on all three (no Sugar during step 4, as instructed).

## Next

Instruction 3 (arrived mid-cycle): rebuild Sugar with the owner-key fix, reload the drive, clean
first run through `jarabe.intro.window.create_profile()` -> home view + idle bench; DCON read-only
check; report `workshop/reports/sugar-home-view-2026-12-06.md`.
