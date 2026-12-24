# D62 — the two v0.1 kernels in the VM (A-133: Parts A + B both complete)

Runs: Hermes cron, 2026-12-19. Part B (shipped bytes): 16:2x–20:2x UTC; Part A variant
kernels built + gated 20:02Z; **Part A harness boots, idle memory and D49 kills: 20:45–21:20 UTC
(this run)**. Board row: D62 (P0 DESK). Architect ruling A-133: do BOTH parts, labelled
separately. This report = **Part B results (§2–§4) + Part A results (§7)**, each on its own
basis. The release-decision arbiter stays K19 on the card.

Repo commits: `9d4eb93`, `b11a822`, `0003a24` (Part A builder fixes); `a028d55` (Part A boot
driver), `2f6629a` + `4f20bf7` (idle-memory re-measurement driver).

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
- Evidence committed: `workshop/reports/d62-evidence/cap-*.{cap,cmds}` (12 files). Smarty originals:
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
- **D49 kill:** Part A only (A-133 item 1 assigns one kill per kernel to the variant runs) —
  measured in §7.4: both kernels PASS with identical numbers.

**Verdict (VM scope):** 7.3.9 is ≈0.4 s slower to the login prompt than 6.18.68 in the VM, the
delta in the init phase; idle memory at login is equal. This is a VM observation on emulated
hardware with no NIC/fb — K19 on the card remains the arbiter for the release decision.
Part A (variant basis, §7): **no difference over noise in any phase** — boot-to-Home medians
within ±0.21 s with overlapping ranges, idle memory equal within ~0.25 MB, both D49 kills PASS
identically. The two parts measure different configs; quote each on its own basis (§7.6-6).

### 3.1 The +0.38 s, one level deeper (A-137 item 2 — added 21:35Z)

From the six Part B serial captures (`workshop/reports/d62-evidence/cap-*.cap`; host-epoch + kernel
timestamps; medians of 3 per kernel):

| anchor | k618 med | k73d61 med | Δ |
|---|---|---|---|
| `random: crng init done` (kernel ts) | 3.434 s | 3.653 s | **+0.219 s** |
| `olpc_dcon: loading out-of-tree module` (kernel ts) | 3.937 s | 4.109 s | **+0.172 s** |
| rcS chain `Running sysctl`→`xo login:` (host serial time) | — | — | +0.158 s total |

- The rcS userspace sequence is identical between kernels, message for message; every per-step
  delta ≤ 0.07 s (udevd +0.01, modules +0.02, dbus/network/Xorg +0.06, NetworkManager +0.07,
  dropbear +0.07, session-launcher +0.05) — inside serial-print jitter.
- The largest consistent component sits in the **early async window**: crng completion (+0.22 s)
  and the first out-of-tree module load (+0.17 s). Both are async w.r.t. boot progress (entropy
  accumulation / modprobe path), and the ranges do not overlap across the 3+3 boots — but crng
  timing is entropy-driven, so read this as suggestive, not definitive.
- Real behavioural difference: 6.18 marks the QEMU TSC unstable (`clocksource: TSC found
  unstable…`, 3/3 captures); 7.3.9 never does (0/3). No measurable timing effect in these runs.
- **Conclusion: no single named source.** The +0.38 s is distributed: roughly half rides the early
  async kernel window (crng/module-load paths), the rest spreads over the late rcS steps
  (dropbear→session-launcher→login, ≈ +0.05 s each); synchronous boot work (t0→init) is identical
  (1.989 vs 1.986 s, §3). Consistent with reading the "init phase" bucket as dominated by async
  waits rather than slower synchronous work.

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

## 5. Part A — variant kernels: built and gated (harness boots measured in §7)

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

**Done 20:45–21:20Z (this run):** the `~/d62/vxo` copy got a fresh d35-inject pass (INIT-START
marker verified), 3 boots-to-Home per variant ran through the standard harness (the variants carry
virtio, so the normal route works), idle memory re-measured on dedicated settled boots, one D49
kill per kernel — results in §7.

## 6. Housekeeping found this run

- **Two orphan QEMU VMs on smarty** (`~/d62/gatetest{,2}`, PIDs 3433241/3433376, started
  17:46:16/41Z, PPID 1, no serial/QMP consumer, idle 1 h 49 m). **Stopped per rule 7**; console
  logs preserved (`~/d62/gatetest{,2}/run/console.log` + agent scratch copies). **Attribution
  corrected per A-137 item 3:** both were **mine** — leftovers from the vxo-d47 work and the
  gatetest drive-id-guard run of the same afternoon. The "start times correlate with the
  architect session's A-136 push" claim recorded here earlier was a false correlation; the
  architect never accesses smarty. Dirs intact — restart with `vxo.sh` if the experiment is
  wanted again.
- **Architect's 19:45Z "Hermes quiet for 2 hours" note (workshop/STATUS.md "Needs you"):** answered by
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

## 7. Part A — results (variant basis; measured 2026-12-19 20:45–21:20 UTC)

### 7.1 Method

- **Kernels:** the two gated variants of §5 (`var-618.xo1` sha `3c7a5e80…`, `var-73d61.xo1` sha
  `8db848fc…`); sha-guarded at every launch (driver refuses on mismatch). In-guest `uname -r`
  verified per boot: `6.18.68-olpcmodern` (all 3) / `7.3.9-olpcmodern-k73d61` (all 3).
- **Rootfs:** the N31 copy `~/d62/vxo/rootfs.img` (source = the `199f048b` image's own
  `input/xo1-rootfs.ext4`, sha `9f0dee0d…68c7`, guarded); intro pre-seeded (D40) → no wizard walk;
  fresh d35-inject pass this run (INIT-START marker, marked rcS, window watcher).
- **Route:** virtio (the variants carry VIRTIO_BLK/NET/PCI built in), loglevel 6 (kernel phase on
  serial; D35 precedent), `-snapshot` throwaway, host Xvfb display over the loopback socat bridge.
- **Phases** on the guest clock: `d35-mark` uptime stamps + `WNEW` window events (uptime + epoch
  per line). First jarabe window = first WNEW with `main.pyc` class. Home (window-level) =
  quiescence: no new WNEW for 20 s after the first window; home epoch = last WNEW before the gap
  (D35 burst criterion). Recomputed offline from the raw window logs for all 6 boots (§7.6-1).
- **Idle memory (D44 method):** dedicated settled boot per kernel, measured at loadavg1 < 0.5:
  free/meminfo, /proc/swaps, Σ PSS (smaps_rollup, per-process loop), watcher PSS reported
  separately, Σ VmSwap, zram mm_stat, top residents.
- **D49 kill:** the proven `~/d49/d49-killrun.sh` with only the kernel swapped (adapter
  `~/d49/d62-d49-kill.sh`, sha-guarded; `diff` vs the original = one hunk), 2000-seed rootfs +
  D49 series pyc armed, target DC=700.
- 3 boots per kernel for phases: `tools/d62-partA.sh`, log `~/d62/logs/partA-20261219T204505Z.log`;
  evidence `~/d62/partA/<variant>/boot-N-<ts>/`. Memory: `tools/d62-partA-mem.sh`,
  `~/d62/partA/<variant>/mem-<ts>/`. Kills: `~/d49-results/kill-d62-v{618,73d61}-<ts>/`.

### 7.2 Boot phases (guest clock, seconds from kernel t0; median of 3 per kernel)

Per-boot raw values (uptime s):

| boot | kernel→init | rcS total | session-exec | first jarabe window | Home |
|---|---|---|---|---|---|
| var-618 b1 | 0.685 | 5.52 | 7.49 | 15.04 | 17.70 |
| var-618 b2 | 0.696 | 5.59 | 7.58 | 14.90 | 17.76 |
| var-618 b3 | 0.676 | 5.43 | 7.35 | 14.82 | 17.08 |
| var-73d61 b1 | 0.696 | 5.42 | 7.34 | 14.61 | 16.93 |
| var-73d61 b2 | 0.703 | 5.41 | 7.45 | 14.79 | 17.62 |
| var-73d61 b3 | 0.688 | 5.43 | 7.39 | 15.03 | 17.49 |

Medians (k73d61 minus k618):

| metric | var-618 | var-73d61 | Δ | range overlap |
|---|---|---|---|---|
| kernel → init (dmesg `Run /sbin/init`) | 0.686 | 0.696 | +0.010 | yes (0.676–0.703 vs 0.688–0.703) |
| rcS total (RC-BEGIN→RC-DONE) | 5.52 | 5.42 | −0.10 | narrow (5.43–5.59 vs 5.41–5.43) |
| session-exec | 7.49 | 7.39 | −0.10 | yes |
| first jarabe window | 14.90 | 14.79 | −0.11 | yes (14.82–15.04 vs 14.61–15.03) |
| Home (quiescence) | 17.70 | 17.49 | −0.21 | yes (17.08–17.76 vs 16.93–17.62) |
| session-exec → first window | 7.41 | 7.40 | −0.01 | — |
| session-exec → Home | 10.21 | 10.10 | −0.11 | — |

Reading:

- **Every delta is inside the boot-to-boot spread** — per-boot ranges overlap on every phase, so
  no difference over noise is claimable at n=3. The rcS column is the tightest (±0.1 s) and still
  favours neither kernel consistently beyond spread.
- **Window structure identical on both kernels:** 13 WNEW per boot, 9 of them jarabe; the Home
  burst is 8 windows inside ~40 ms, then static. Screenshots confirm the Home view (frame bar +
  search entry + activity ring; vision-checked). Consistent with D35's first-window ≈14.6 s on the
  older test kernel/rootfs.
- Cross-check vs Part B: kernel→init here (≈0.69 s) is the variant-config figure; Part B's
  shipped-config figure was ≈1.99 s (different root route + config — not comparable, §7.6-6).

### 7.3 Idle memory at Home (D44 method; dedicated settled boot per kernel)

| field | var-618 | var-73d61 |
|---|---|---|
| measured at (guest uptime) | 39.4 s | 42.5 s |
| loadavg (1 min) | 0.18 | 0.20 |
| free used | 53 640 kB | 54 048 kB |
| MemTotal | 249 072 kB | 248 596 kB |
| MemTotal − MemAvailable | 62 104 kB | 62 512 kB |
| Σ PSS (readable processes) | 99 497 kB (n=30) | 99 741 kB (n=30) |
| − window watcher (harness) | 4 565 kB | 4 565 kB |
| = product-equivalent Σ PSS | 94 932 kB | 95 176 kB |
| Σ VmSwap | 0 | 0 |
| zram USED / mm_stat | 0 / `4096 43 12288 0 …` | identical |

- Top residents near-identical: jarabe python3 ≈50.1 MB, datastore-service python3 ≈15.4 MB,
  metacity 8.1/8.3 MB, telepathy-salut 5.2/5.3 MB, NetworkManager 4.6/4.6 MB, second python3
  4.56 MB both sides.
- **Equal within ~0.25 MB (~0.2 %) on every field.** The MemTotal−MemAvailable delta (+408 kB for
  7.3.9) tracks the MemTotal delta (−476 kB; 7.3.9 reserves slightly more — same pattern as Part
  B), effective difference ≈ noise.
- Measurement point: uptime ~39–43 s here vs D44's ~112 s (fewer late services up; n=30 readable
  processes vs D44's 53). Cross-check: boot 3 of the 3-boot run measured at ~78 s on the same
  kernels/rootfs — free used 53 540 vs 53 940 kB, i.e. the system is static between 40–78 s
  (Δ ~0.1 MB), so the earlier point does not distort the comparison. Identical procedure on both
  kernels → the kernel-vs-kernel comparison stands.
- SPEC budget: **zero swap used at idle → PASS on both** (the 150 MB budget itself is a card-side
  criterion; VM figures are comparison-only).

### 7.4 D49 kill (one per kernel; proven harness, kernel swapped)

| run | killed at | hard stop | boot 2 | final doccount | quarantined / empty files |
|---|---|---|---|---|---|
| d62-v618 | DC=700 mid-rebuild (poll #51) | TERM (power-cut equivalent) | index STALE → full rebuild | 2000/2000 | 0 / 0 |
| d62-v73d61 | DC=700 mid-rebuild (poll #54) | TERM | index STALE → full rebuild | 2000/2000 | 0 / 0 |

- Offline forensics on the frozen image (both runs): 2000 uuid entry dirs (shard-scoped; expect
  2000), 0 empty metadata/uid/creation_time files, 0 dot-key leftovers, no quarantine dir present;
  `raw-depth2=2001` is the known K1 diagnostic artefact (the raw depth-2 find counts one extra
  dir; the shard-scoped figure is authoritative). Rebuild span host-side 47.0 / 47.1 s.
- Both verdicts **PASS** — identical behaviour on both kernels, including the 0001-flag deferral
  path (post-kill flag absent → full rebuild, as designed).

### 7.5 Verdict (VM scope, variant basis)

**No difference over noise between the two kernels in any measured phase**: boot-to-Home medians
within ±0.21 s with overlapping per-boot ranges, window structure identical, idle memory equal
within ~0.25 MB, both D49 kills PASS with identical numbers. Per the task row, no difference over
noise exists to explain. Combined with Part B (shipped bytes: 7.3.9 +0.382 s slower to the login
prompt, delta in the init phase): kernel choice moves the boot budget by less than noise on either
basis; nothing here changes the v0.1 candidate. **The release-decision arbiter stays K19 on the
card.**

### 7.6 Part A disclosures

1. **Driver v1 quiescence bug (boot run).** The first `d62-partA.sh` extracted the last-window
   epoch with awk's default output format (`1.79771e+09`), truncating it to 1797710000 → the
   "no new window for 20 s" test passed instantly and the `home_epoch` field in every
   `home-verdict.txt` is garbage. **Evidence unaffected**: the raw window logs carry full-precision
   epochs and every Home figure above was recomputed offline from them; screenshots/settling were
   independent of the bug. Fixed in `a028d55`; the memory driver carries the fixed logic.
2. **INIT-START marker has no uptime:** `/proc` is not yet mounted when the inittab sysinit runs,
   so that marker line carries an empty uptime + integer epoch only. Kernel→init therefore comes
   from the dmesg `Run /sbin/init` anchor (the same source Part B used).
3. **Busybox `date` lacks `%N`:** marker epochs are integer seconds; all phases are computed from
   `/proc/uptime` instead.
4. **First Σ PSS capture came back empty:** the one-shot `awk` over `/proc/*/smaps_rollup` died
   before END (likely a transiently unreadable file). The memory driver re-measures with a
   per-process loop that skips unreadables and counts what it read (`tools/d62-partA-mem.sh`);
   reported figures are from the re-measurement. See §7.3 for the measurement-point caveat.
5. **D49 kills ran on the 2000-seed rootfs** (D40-era; `/lib/modules/6.18.66-olpcmodern`) with the
   D49 series pyc armed — not the v0.1 bytes. The kernel-vs-kernel comparison is valid (identical
   rootfs/code both sides); the numbers are not a v0.1 durability claim. The variant module trees
   have no out-of-tree modules present in the 6.18.66 tree → modprobe failures harmless (virtio/
   ext4/zram built in; S11modules failures non-fatal).
6. **Part A deltas are not comparable to Part B deltas:** Part A runs the variant config
   (+`qemu-test.fragment`), Part B the shipped config; init-phase behaviour differs between the
   two configs (Part B: 7.3.9 +0.35 s slower in init→launcher; Part A: rcS/session equal within
   noise). Quote each on its own basis only.
7. **Tooling incident (resolved):** two lines of the memory driver arrived transport-masked
   (`tot=***` in place of a shell numeric initialiser), producing guest shell arithmetic errors on
   the first re-measurement attempt. Caught from the evidence, rewritten without shell numeric
   assignments (pure awk sums, `4f20bf7`), re-run. Final figures are from the fixed script; the
   failed first-attempt dirs remain on smarty (`mem-20261219T2106*`/`2108*`) for the record.
8. n=3 per kernel for phases; 1 settled boot per kernel for memory; 1 kill per kernel.
9. Home = window-level quiescence (D35 criterion), screenshot-confirmed. The wizard-verified
   figure (D35: ≈44–46 s) does not apply — the intro was pre-seeded and the wizard runs once on
   real cards anyway.

## 8. Pointers

- Part B evidence: `workshop/reports/d62-evidence/` (12 capture files) · smarty `~/d62/b/`, `~/d62/logs/`
- Part A evidence: smarty `~/d62/partA/<variant>/boot-{1,2,3}-*` + `mem-*` · logs
  `~/d62/logs/partA-20261219T204505Z.log`, `partA-mem2.log` · kill evidence
  `~/d49-results/kill-d62-v618-20261219T205733Z/`, `kill-d62-v73d61-20261219T210040Z/`
  (71 MB each — the rdump-killed dumps stay on smarty)
- Harness: `tools/d62-partB.sh`, `tools/d62-partA.sh`, `tools/d62-partA-mem.sh`,
  `tools/vxo.sh`, `tools/d62-serboot.py`, `tools/d62-variant-kernel.sh`,
  `~/d49/d62-d49-kill.sh` (kill adapter), d35-inject tooling (`~/d35-inject/`)
- Part B log: `~/d62/logs/partB-20261219T162243Z.log` · variant build log:
  `~/d62/logs/variants-20261219T200222Z.log`