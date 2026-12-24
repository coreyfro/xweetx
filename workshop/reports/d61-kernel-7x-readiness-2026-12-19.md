# D61 — Kernel 7.x readiness for v0.1 (A-127 / A-128)

Run: cron-0101, 2026-12-19. Executor: Hermes (Pi). Instruction 44, board order per `tools/next-task.py`.

## Verdict (top)

1. **The version N31 builds: 7.3.9** — the newest 7.x stable (released 2026-12-14).
   7.4 is NOT out as a final: kernel.org lists 7.4-rc7 (mainline, 2026-12-13); the
   December estimate for the final is Dec 20–27 (devopen.io, checked Dec 6; rc7 was
   the last rc at writing). **7.4 has not been declared the 2026 longterm** — no 7.4
   entry in kernel.org `releases.json` beyond the rc, and the Dec 6 source records
   "Nothing has been announced about whether 7.4 will become a longterm release".
   The A-127 item-2 condition ("if D61 finds 7.4 declared the 2026 LTS") therefore
   does NOT hold: v0.1 ships 6.18 LTS as default + **7.3.9** as the first-class 7.x.
   If 7.4 lands before N31 runs and the owner/architect want it rescoped, that is a
   board call; D61's named version stands as of writing.
2. **Pin bump (A-128): 6.18.66 → 6.18.68.** kernel.org's newest longterm is
   6.18.68 (2026-12-14), newer than our pin. Both of our kernel patches apply clean
   on pristine 6.18.68 (§2). N31 bumps the pin per the A-128 addendum.
3. **All mechanical readiness checks pass** on 7.3.9: the three-patch series applies
   clean on a pristine tree; `check-kconfig.sh` is green (zero mismatches);
   `olpc_platform_info` (the dcon port's kernel dependency) is exported in 7.3.9;
   every geode/CS5535/OLPC fragment option survives olddefconfig.
4. **dcon module**: compiles; the definitive modpost check runs inside the faithful
   `build-alt-kernel.sh` execution (§3d, §6 — verdict appended when the build lands).

## 1. kernel.org state (fetched directly, 2026-12-19 ~09:10 UTC)

Source: `https://www.kernel.org/releases.json` (saved to scratch) + the site's
`sha256sums.asc` files. Monikers as listed:

| moniker   | version     | released   | note |
|-----------|-------------|------------|------|
| mainline  | 7.4-rc7     | 2026-12-13 | 7.4 final NOT out |
| stable    | **7.3.9**   | 2026-12-14 | newest 7.x stable |
| longterm  | **6.18.68** | 2026-12-14 | newest LTS — newer than our pin 6.18.66 |
| longterm  | 6.12.122    | 2026-12-14 | |
| longterm  | 6.6.165     | 2026-12-14 | |
| longterm  | 6.1.195     | 2026-12-14 | |
| longterm  | 5.15.227 / 5.10.276 | 2026-12-01 | iseol=true |
| linux-next| next-20261218 | 2026-12-18 | |

A-128 sunset rule ("an LTS leaves once two newer LTS kernels have passed and been
carried"): nothing newer than 6.18 exists as an LTS (7.x is not declared LTS), so
6.18 stays the primary and the 6.18 floor holds. The owner's quote in SPEC 6 is
consistent with this table.

7.4 timing (for context only): 7.4-rc1 shipped 2026-11-01; rc7 tagged 2026-12-13;
the Dec 6 estimate put the final at Dec 20 (rc8 → Dec 27). v7.3 itself was tagged
2026-10-18 (Linus, per LWN quote in the same source).

## 2. The 6.18 pin bump: 6.18.66 → 6.18.68

* Pin locations: `configs/xo1_defconfig:53` (`BR2_LINUX_KERNEL_CUSTOM_VERSION_VALUE="6.18.66"`),
  `scripts/mkdefconfig.sh:5` (`KVER=${KVER:-6.18.66}`), same value in `configs/xo4_defconfig`.
* Tarball `linux-6.18.68.tar.xz` downloaded; sha256 `9d7f704852de64d324b3583de3c639762895dfb4a00ef788a7109ac6591e340b`
  matches kernel.org's published `v6.x/sha256sums.asc` ✓.
* Patch application on the pristine tree (same dry-run logic as `build-alt-kernel.sh`):
  * `patches/linux-xo1/0001` (net/usb pegasus ADM8513 rx length): **APPLIES-CLEAN**
  * `patches/linux-xo1-6/0001` (psmouse: call hgpk_init from the HGPK protocol entry): **APPLIES-CLEAN**
* ChangeLog-6.18.67 (24,784 lines) + ChangeLog-6.18.68 (22,962 lines) scanned:
  zero mentions of geode / olpc / hgpk / psmouse (functional) / pegasus / dcon /
  cs5535 / cafe_nand. The only 32-bit-x86 item is an ioam6 sysctl u64
  read/write fix, tested upstream on i386 — a fix, favorable to us, and IOAM6 is
  not in our fragments. **The bump is safe.**
* N31 procedure (A-128 addendum): `mkdefconfig.sh` with KVER=6.18.68, regenerate
  the defconfig + `board/xo1/linux-6.18.config`, rebuild kernel and rootfs for the
  release image.

## 3. 7.3.9 readiness (A-127 checks)

Tarball `linux-7.3.9.tar.xz`; sha256 `0b4e36affa68dcfe85fee4575e1760060fbf5d47b1794d63f9509c1a5dcc34ae`
matches kernel.org's published `v7.x/sha256sums.asc` ✓. Unpacked to
`~/.hermes/cache/scratch/d61/pristine-tree`.

### a. Patch series applies clean, in order (pristine tree)

| patch | files touched | result |
|---|---|---|
| `patches/linux-xo1/0001` pegasus ADM8513 rx length | net/usb/pegasus (mailbox-format patch) | APPLIES-CLEAN |
| `patches/linux-xo1-7/0001` HGPK carry | drivers/input/mouse/{Kconfig,Makefile,hgpk.c,hgpk.h,psmouse-base.c,psmouse.h} | APPLIES-CLEAN |
| `patches/linux-xo1-7/0002` hgpk_init call | drivers/input/mouse/psmouse-base.c | APPLIES-CLEAN |

(Verified twice: manual dry-run loop, then the real `build-alt-kernel.sh` run applied
all three in order — log `~/.hermes/cache/scratch/d61/d61-alt-kernel-build.log`.)

### b. check-kconfig.sh: green on both trees

`scripts/check-kconfig.sh <tree> x86 allnoconfig board/xo1/linux-base.fragment
board/common/linux-common.fragment board/xo1/linux.fragment`:

* **7.3.9 (with the series applied): rc=0 — zero mismatches.** Every requested
  option survives olddefconfig: MGEODE_LX, OLPC, X86_REBOOTFIXUPS, DEVPORT,
  OLPC_XO1_PM/RTC/SCI, MFD_CS5535, GPIO_CS5535, CS5535_MFGPT, CS5535_CLOCK_EVENT_SRC,
  FB_GEODE(+_LX), CRYPTO_DEV_GEODE, HW_RANDOM_GEODE, MMC_SDHCI(+_PCI), PREEMPT_NONE, …
* 6.18.68 baseline: rc=0 — identical result. No option that works on 6.18 fails on 7.3.9.

### c. hgpk: removed upstream between 6.18 and 7.3.9 — the carry covers it

* hgpk.c/hgpk.h are **absent from pristine 7.3.9** (the carry patch creates them from
  /dev/null and applied clean — proof they were not there) and **present in 6.18.68**
  (which is why `linux-xo1-6` carries only the init-call fix; that patch is
  byte-identical — `cmp` — to `linux-xo1-7/0002`).
* The carried 7.3.9 driver vs the 6.18 in-tree copy: a small, surgical port diff —
  5× `psmouse_queue_work(psmouse, &priv->recalib_wq, …)` → `schedule_delayed_work(...)`
  (the 7.x psmouse API dropped the helper), plus a new `disable_delayed_work_sync()`
  in stop, because psmouse no longer flushes its workqueue before calling the
  extension's stop (prevents a use-after-free). Everything else is identical,
  **including the user-visible interface**: the `hgpk_mode` module parameter, the
  Mouse/GlideSensor mode names, and Mouse as the default. Consequence: N26's
  GlideSensor-free olpc.fth and K17's Mouse-mode pad evidence carry over structurally
  to the 7.x kernel. D62/K19 still measure the pad on both kernels, as A-127 requires.
* Provenance note: the Pi's older `~/Build/Personal/linux-7.3.4` tree already carries
  the same hgpk.c (md5 `4af7dc25…` identical to the carried 7.3.9 copy) — consistent
  with the 2026-12-11 bench having built a 7.3 kernel from it.

### d. dcon: no in-kernel driver on either baseline; the port's dependencies exist in 7.3.9

* `drivers/staging/olpc_dcon` is absent from BOTH 6.18.68 and 7.3.9 (removed
  upstream in 6.13 — before both baselines). Our out-of-tree port
  (`package/olpc-dcon/`) is the only DCON driver on both kernels. No 6.18→7.3 delta.
* The port's one kernel-internal dependency, `olpc_platform_info` (used via
  `machine_is_olpc()` / `olpc_has_dcon()` / `olpc_board_at_least()` from
  `arch/x86/include/asm/olpc.h`), is **defined and EXPORT_SYMBOL_GPL in 7.3.9**
  (`arch/x86/platform/olpc/olpc.c:26-27`), same as 6.18. The platform dir also still
  carries olpc-xo1-pm.c / olpc-xo1-sci.c (the OLPC_XO1_PM/SCI fragment options).
  `include/linux/olpc-ec.h` exists in 7.3.9 with the `olpc_ec_cmd` API intact
  (CONFIG_OLPC_EC-gated, stub fallback otherwise).
* First quick test (configure + `modules_prepare` + module build): the module
  **compiles**; modpost then reported 46 unresolved symbols — **diagnosed as an
  artifact of the shortcut**, not a readiness signal: `modules_prepare` produces no
  Module.symvers for built-in kernel code, so every built-in export the module uses
  (i2c_register_driver, gpiod_*, backlight_device_unregister, olpc_platform_info, …)
  reads "undefined". The faithful test is a full `bzImage modules` build first, which
  is what `build-alt-kernel.sh` (and therefore N31) does.
* **Definitive check — running**: `scripts/build-alt-kernel.sh xo1 <pristine 7.3.9>
  73d61 ~/Build/Personal/buildroot` on the Pi (full config with our fragments,
  bzImage + modules + the out-of-tree dcon module + modpost). Verdict in §6.
* **Prior-artefact corroboration**: the December bench build is still on disk —
  `output/alt-kernels/kernel-xo1-73.tar`, staging dir carrying
  `lib/modules/7.3.4-olpcmodern-k73/updates/olpc_dcon.ko` (13 modules total), built
  by the same `build-alt-kernel.sh` flow from the `linux-7.3.4` tree (which already
  carried the identical hgpk.c, §3c). So "olpc_dcon builds against 7.x" was already
  demonstrated on 7.3.4; the 73d61 run re-proves it on the exact shipping version.

### e. 7.x removals / Kconfig changes touching the XO-1 (the enumeration D61 asks for)

* **i486**: `arch/x86/Kconfig.cpu` loses **M486SX, M486 and M586** in 7.3.9 (all
  present in 6.18.68 at lines 49/56/63). Our release config never enables them
  (`linux-6.18.config`: "# CONFIG_M486 is not set", "# CONFIG_M586 is not set"), and
  the XO-1's target family **CONFIG_MGEODE_LX survives** (7.3.9 Kconfig.cpu:154,
  "Geode GX/LX", `depends on X86_32` ✓; MGEODEGX1 also survives at :148). No action.
* **PREEMPT**: the release config uses PREEMPT_NONE (+ PREEMPT_NONE_BUILD,
  ARCH_HAS_PREEMPT_LAZY). 7.3.9 keeps the same choice structure; its new
  HAS_SEPARATE_PREEMPT_RESCHED_BITS is `if X86_64 && PREEMPT_COUNT` — irrelevant to
  i586. PREEMPT_NONE survives olddefconfig (check-kconfig green). No action.
* **hgpk**: removed upstream between the two baselines → carried by
  `linux-xo1-7/0001` (+ `0002` init fix). Detail in §3c.
* **dcon**: no in-kernel driver on either baseline; the out-of-tree port covers both;
  dependencies verified (§3d).
* **geode**: MGEODE_LX/MGEODEGX1 present; every geode/CS5535 option in the fragments
  survives (§3b). No action.
* Adjacent scans: the psmouse layout is identical on both baselines
  (psmouse-base.c / psmouse.h / psmouse-smbus.c — no reorganization between 6.18 and
  7.3, so the carry's integration points are the same files on both); the OLPC EC
  header and the olpc platform code (§3d) survive.

## 4. What N31 builds (named, per D61)

* **6.18.68** — the default, per SPEC 6 policy (pin bumped from 6.18.66; §2).
* **7.3.9** — the first-class current-stable kernel (§1, §3), built through
  `scripts/build-alt-kernel.sh` with our patch series and the out-of-tree DCON module.
* If 7.4 reaches final + an LTS declaration before N31 runs, re-scope is an
  owner/architect board call — not a D61 reopen.

## 5. Tooling observation (for the architect; no action demanded)

`build-alt-kernel.sh`'s per-patch idempotency check misfires on a tree that already
carries a LATER patch of the same series: with 0001+0002 applied, 0001's reverse
dry-run fails (context moved by 0002) AND its forward dry-run fails (already in), so
the script exits 1 with "does not apply … refresh it". Fresh-tree runs — N31's case —
are unaffected (verified: all three applied in order on the pristine tree). Candidate
fix if anyone wants it: check the whole series (reverse-apply in reverse order)
instead of per patch. Not changed this run (tool edit outside the row's scope).

## 6. dcon faithful-build verdict

**GREEN — exit 0.** `scripts/build-alt-kernel.sh xo1 <pristine 7.3.9> 73d61
~/Build/Personal/buildroot` finished (launched 09:18:35 UTC; log
`~/.hermes/cache/scratch/d61/d61-alt-kernel-build.log`):

```
== built 7.3.9-olpcmodern-k73d61
   kernel  5509632 bytes  ->  \boot\k73d61.xo1
   modules 13 files, olpc_dcon: 1
   .../buildroot/output/alt-kernels/kernel-xo1-73d61.tar
build-alt-kernel exit 0
```

- The out-of-tree **olpc_dcon module built against 7.3.9** with our fragments and
  the patch series; modpost clean (the script fails the run on any modpost error;
  it exited 0). The earlier "46 unresolved symbols" was confirmed an artifact of
  the modules_prepare-only shortcut (§3d).
- Artefact `output/alt-kernels/kernel-xo1-73d61.tar` (+ `.sha256`); deployable via
  `tools/xo-kernel-deploy.sh`, switchable on the XO with `xo-kernel use 73d61`.
- Side observation for D60/K18: the 7.3.9 bzImage is **5,509,632 B** vs the
  6.18.66 release kernel's 5,317,120 B (**+192,512 B, +3.6 %**) — small next to
  the dark gap, but recorded because K18 will measure both kernels on hardware.

**D61 is therefore COMPLETE: every mechanical check plus the dcon verdict is green.**

## Evidence index

* Scratch: `~/.hermes/cache/scratch/d61/` — both tarballs (checksums verified against
  kernel.org `sha256sums.asc`), `pristine-tree/` (7.3.9 + series applied by the
  script), `linux-6.18.68/` (pristine), `linux-7.3.9/` (manual-test tree),
  ChangeLog-6.18.67/68, `d61-alt-kernel-build.log`, `releases.json` (one level up).
* Commands: check-kconfig runs (both trees, rc=0); patch dry-run loops (logic copied
  from build-alt-kernel.sh); md5/cmp identity checks; grep enumeration of
  Kconfig.cpu / psmouse / olpc platform code in both trees.