# D62 — the two v0.1 kernels in the VM (A-133: Part B done, Part A kernels built)

Run: Hermes cron, 2026-12-19 19:31–20:2x UTC. Board row: D62 (P0 DESK, doing).
Architect ruling A-133: do BOTH parts, labelled separately. This report = **Part B results
(shipped bytes) complete** + **Part A variant kernels built and gated**; Part A harness boots
are the next run's work.

Repo commits this run: `9d4eb93` (builder: private copy), `b11a822` (builder: 64-bit pin),
`0003a24` (builder: 7.3.9 source path) — all pushed.

## 1. Question

Do the two kernels that ship in the v0.1 candidate (`sdimage-v02chat-199f048b`) differ in boot
time and idle memory inside the XO-1 VM?

- **Part B (shipped bytes):** 3 boots per kernel from the image's own kernel slots, usb-storage
  root route + serial console, measurements to the login prompt.
- **Part A (variant basis):** each shipped config + `board/xo1/qemu-test.fragment`
  (MGEODE_LX off, M586MMX on, PCI_GOOLPC off, PCI_GOANY on, VIRTIO_MENU on), full D35/D40/D44
  harness (boots to Home, idle Σ PSS, one D49 kill each), numbers labelled variant-basis.

**VM ceiling (disclosed by design, Q-D62-1/A-133):** the shipped kernels carry no emulatable NIC
or framebuffer driver, so Sugar cannot render in the VM — the login prompt is the ceiling for
Part B. The hardware answer stays K19 (owner's card).

## 2. Part B — method

- Harness: `tools/d62-partB.sh` + `tools/vxo.sh` (usb-storage route, `VXO_IF=usb`, loglevel 6)
  driven by `tools/d62-serboot.py`; host-timestamped serial captures; post-login measurements
  (`uname -r`, `/proc/uptime`, `free`, MemAvailable, dmesg anchors) over the serial shell.
- Guards before launch (log `~/d62/logs/partB-20261219T162243Z.log`): the test kernels are the
  image's own slots — k618 sha256 `5d79831f…51eff`, k73d61 `2a95487a…29d`; rootfs copy source
  `9f0dee0d…68c7`. One `-snapshot` rootfs copy; 6 boots (k618 ×3 then k73d61 ×3),
  16:22:45–16:26:45Z; **all six `serboot rc=0`**.
- Evidence committed: `reports/d62-evidence/cap-*.{cap,cmds}` (12 files). Smarty originals:
  `~/d62/b/`, logs `~/d62/logs/`. Copies in agent scratch `~/.hermes/cache/scratch/d62/`.

## 3. Part B — results

Per-boot (seconds after host T0; `init` = kernel-clock timestamp of `Run /sbin/init` from the
in-guest dmesg dump; memory at the login prompt):

| boot | launcher OK | login prompt | init (kernel s) | used (kB) | MemAvail (kB) | MemTotal (kB) | swap used |
|---|---|---|---|---|---|---|---|
| k618-1 | 11.013 | 11.175 | 1.939 | 9 724 | 232 748 | 249 728 | 0 |
| k618-2 | 11.097 | 11.252 | 2.029 | 10 672 | 231 808 | 249 728 | 0 |
| k618-3 | 11.218 | 11.374 | 1.989 | 10 516 | 231 948 | 249 728 | 0 |
| k73d61-1 | 11.444 | 11.634 | 1.979 | 10 516 | 231 556 | 249 320 | 0 |
| k73d61-2 | 11.577 | 11.761 | 1.986 | 10 512 | 231 508 | 249 320 | 0 |
| k73d61-3 | 11.304 | 11.455 | 2.011 | 10 504 | 231 524 | 249 320 | 0 |

Medians and deltas (k73d61 minus k618):

| metric | k618 (6.18.68) | k73d61 (7.3.9) | Δ |
|---|---|---|---|
| T0 → session-launcher OK | 11.097 | 11.444 | **+0.347 s** |
| T0 → login prompt | 11.252 | 11.634 | **+0.382 s (+3.4 %)** |
| kernel t0 → init (dmesg) | 1.989 | 1.986 | −0.003 s |
| init → launcher (derived) | ≈5.82 | ≈6.17 | **+0.35 s** |
| launcher → login (derived) | ≈0.16 | ≈0.18 | +0.02 s |
| used at login | 10 516 | 10 512 | −4 kB (noise) |
| MemAvailable at login | 231 948 | 231 524 | −424 kB |
| MemTotal | 249 728 | 249 320 | −408 kB |

Reading:

- **Timing:** the per-boot login ranges do not overlap (k618 [11.175, 11.374] vs k73d61
  [11.455, 11.761]). 7.3.9 reaches the login prompt ≈0.38 s (3.4 %) slower under identical VM
  conditions, and the whole delta sits in **init → session-launcher** (+0.35 s); kernel-to-init
  is identical (1.99 s both). Same rootfs on both sides, so the delta is kernel-side behaviour
  during init (coldplug/probing timing) — mechanism not attributed at n=3.
- **Memory:** used-at-login is equal within noise (−4 kB). The −424 kB MemAvailable delta is
  almost entirely explained by the −408 kB MemTotal delta (7.3.9 reserves slightly more) →
  effective difference ≈ −16 kB = noise. ~10.5 MB used confirms no Sugar/zygote in either boot
  (consistent with the VM ceiling; the 150 MB idle budget applies at Home, out of VM scope).
- **Handoff phase:** T0 → kernel t0 ≈ 3.28–3.29 s on both kernels, from three independent
  kernel-vs-host anchors agreeing within 12 ms (k618-2 clocksource [2.062]@+5.343 → 3.281;
  k618-1 crng [3.238]@+6.527 → 3.289; k73d61-1 crng [3.653]@+6.946 → 3.293). That phase covers
  partB bookkeeping + vxo.sh setup (injection, Xvfb, socat) + SeaBIOS/USB enumeration — constant,
  common to both kernels. Guest uptime readings at measurement (~8.0–8.5 s) corroborate.
- **D49 kill:** Part A only (A-133 item 1 assigns one kill per kernel to the variant runs).

**Verdict (VM scope):** 7.3.9 is ≈0.4 s slower to the login prompt than 6.18.68 in the VM, the
delta in the init phase; idle memory at login is equal. This is a VM observation on emulated
hardware with no NIC/fb — K19 on the card remains the arbiter for the release decision.

## 4. Methodology disclosures (read before quoting numbers)

1. **The `VXO_NOINJECT=*** knob did not take effect.** `d62-partB.sh` passes it, yet the
   boot-1 log shows the injection phase ran ("vxo: injected: /boot/sshkeys.pub +
   xweetx-session shim + vxo-session (copy only)"); boots 2–6 reused the marker (captures show
   "sshkeys: 1 key(s) installed from /boot/sshkeys.pub"). The measured copy therefore carried the
   injected sshkeys.pub + session shim, contrary to the documented method. Runtime impact assessed
   and bounded: used memory ~10.5 MB at login → neither shim started anything heavy (Sugar cannot
   run without NIC/fb); kernel/init/rcS untouched; injection is host-side file prep, not runtime.
   The numbers above stand as "shipped kernel + shipped rootfs, up to the login prompt".
   Root cause **unresolved**: four repro attempts (`~/d62/noinj-{repro,trace,trace2,dbg}-*`,
   08:31–08:36 PST, previous run) reproduced the same marker and left no conclusion. Before any
   future Part B re-run: trace with `sh -x` and find where the env var is lost. (Rule 7 respected:
   not re-litigated this run.)
2. **T0 includes a ~3.3 s constant phase** (bookkeeping + vxo.sh setup + firmware) before kernel
   t0; kernel-phase numbers come from in-guest dmesg anchors instead. The delta is unaffected
   (identical phase on both kernels, ±12 ms).
3. **Early serial not captured:** the capture socket attaches ~+5.3 s in (mid/late kernel, early
   rcS); the first ~2 s of kernel output is absent from the `.cap` files. The in-guest dmesg dump
   in the `.cmds` files is the authoritative kernel timeline.
4. **TSC-skew warning** on both kernels (QEMU artefact); the three anchors above agree within
   12 ms over the first ~7 s, so no practical drift — host-relative deltas are the primary timing.
5. `-snapshot` on every boot (identical first-boot state each time); the ttyS0 getty inittab line
   is the disclosed addition (the image has no serial login in QEMU otherwise).
6. n=3 per kernel; raw values tabled above, medians quoted in conclusions.

## 5. Part A — variant kernels: built and gated (harness boots next)

Three builder defects found and fixed this run, all in `tools/d62-variant-kernel.sh`:

1. **16:26Z run — dirty source tree.** The O= build targeted Buildroot's in-tree
   `linux-6.18.68` dir; the kernel refused ("The source tree is not clean"). Fix: a private copy
   of the shipped tree, `mrproper` on the copy only (patch fidelity kept — the copy carries the
   shipped build's applied patches; the shipped tree is never touched). Commit `9d4eb93`.
2. **19:50Z run — silent 64-bit flip.** The shipped 6.18.68 config carries no `CONFIG_64BIT`
   line; `olddefconfig` resolved the missing symbol to its default (y) and flipped the variant to
   64-bit. The 32-bit gate caught it. Fix: pin `# CONFIG_64BIT is not set` explicitly before
   olddefconfig (no-op on the 7.3.9 config, which already says so). Commit `b11a822`.
3. **19:55Z run — 7.3.9 source path.** The tarball extracts to `$D62/linux-7.3.9/` but the script
   expected `$D62/src-7.3.9/linux-7.3.9/`; died on the first `cd`. Fix: `SRC7=$D62`. Commit
   `0003a24`.

Final run (20:02:22–20:03:04Z, log `~/d62/logs/variants-20261219T200222Z.log`) — both variants
built, all gates green (32-bit, VIRTIO_BLK/NET, LOCALVERSION, HGPK carry proven:
`hgpk.c` patched by `0001-Input-psmouse-carry-the-OLPC-HGPK-touchpad-driver.patch`):

| variant | file | size | sha256 | LOCALVERSION |
|---|---|---|---|---|
| 618 | `~/d62/kernels/var-618.xo1` | 5 644 800 B | `3c7a5e807fa0ba622106dd83d9c9b7ac45dd3b3cd34980973c599b5273986c2b` | `-olpcmodern` |
| 73d61 | `~/d62/kernels/var-73d61.xo1` | 5 870 080 B | `8db848fc6846e0891b15ab6d06daaea3ff2154dc2cb810a4dba8c02a3eb9802a` | `-olpcmodern-k73d61` |

(The 618 sha is byte-identical to the 19:55Z build — the build is deterministic here.)

**Next run — Part A harness boots:** fresh d35-instrumented marker copy (verified: the `~/d62/vxo`
copy has vxo.sh injection but **no** d35 INIT-START marker), 3 boots-to-Home per variant with the
standard harness (the variants carry virtio, so the normal route works), idle Σ PSS (D44), one D49
kill per kernel, then report §A + flip the row.

## 6. Housekeeping found this run

- **Two orphan QEMU VMs on smarty** (`~/d62/gatetest{,2}`, PIDs 3433241/3433376, started
  17:46:16/41Z, PPID 1, no serial/QMP consumer, idle 1 h 49 m). **Stopped per rule 7**; console
  logs preserved (`~/d62/gatetest{,2}/run/console.log` + agent scratch copies). Start times
  correlate with the architect session's A-136 push (17:46:17Z) and that session's 19:45Z STATUS
  commit; origin not confirmed from any repo record. Dirs intact — restart with `vxo.sh` if the
  experiment is wanted again.
- **Architect's 19:45Z "Hermes quiet for 2 hours" note (docs/STATUS.md "Needs you"):** answered by
  this run — cron work resumed 19:31Z; the push rejection I hit was a normal divergence (their
  STATUS commit `f96a43e` vs three local builder-fix commits), resolved by rebase; everything
  pushed (`0003a24`). No push-wall failure; no owner action needed for this item.
- **Card probe from agent** (A-136 standing rule): `.152` still `6.18.66-olpcmodern`, up 1d 22h —
  the owner has not written the N31 card yet; O16/O14 stay pending. Card lane frozen (A-96).
- **A-136 acknowledged:** XO probes run from agent only; a refusal seen from smarty is never an
  anomaly; smarty's key stays off the card; the S49sshkeys comment fix rides the next build
  (`199f048b` stays the candidate, no rebuild); wipe branch unchanged; "/boot not mounted"
  hardening parked for v0.2. "Back to D62, then D63" — D62 Part B done this run, Part A kernels
  built; D63 (release notes) follows.

## 7. Pointers

- Evidence: `reports/d62-evidence/` (12 capture files) · smarty `~/d62/b/`, `~/d62/logs/`
- Harness: `tools/d62-partB.sh`, `tools/vxo.sh`, `tools/d62-serboot.py`, `tools/d62-variant-kernel.sh`
- Part B log: `~/d62/logs/partB-20261219T162243Z.log` · Part A log: `~/d62/logs/variants-20261219T200222Z.log`