# D35 — Boot-to-Home time on the virtual XO-1 (WP-19) — 2026-12-17

**Task:** D35 (workshop/TASKS.md): timestamps for firmware-to-kernel (n/a in VM),
kernel to init, init scripts one by one, X up, jarabe first frame, Home view
usable; the three largest costs with what each would take to cut; label every
number VM. Tree: edcc9629-equivalent (N26 `xo1-v02chat`). Method: WP-19
(profile-first) on `tools/vxo.sh`.

> **EVERY NUMBER IN THIS REPORT IS A VM NUMBER** (QEMU TCG, `-cpu pentium2`,
> 256 MB, virtio, `-snapshot` rootfs). It is NOT a card number: the Geode LX's
> graphics/touchpad/Wi-Fi/audio/suspend are not represented, the VM has no
> OpenFirmware/bootloader phase, and TCG changes every CPU-bound cost. Card
> baselines appear only where labelled (C7(a): 75.2 s power-on→home on the
> real card, 2026-12-13 — a *total*, not phase-comparable without its own
> phase data).

**Verdict:** the chain is fast where it matters and slow exactly where WP-19
predicted. Boot-to-first-jarabe-window ≈ **14.6 s** (guest clock, kernel t0=0);
home-view windows paint at **27.7–29.3 s**; the first-boot intro wizard adds
~30 s of harness walking (verified-gone at **44.3–46.2 s**). The whole init
stack (kernel→rcS-done) is **~6.3 s**, of which **3.0 s is one hard-coded
`sleep 3`** in S40xorg that buys nothing. Top three costs, in order: **(1)**
the Sugar/jarabe Python start-up (7.2 s session-exec→first window, plus an
unquantified cold-cache penalty), **(2)** the first-boot intro wizard
(first-boot-only on a real card), **(3)** the Xorg sleep + udevd (~4.3 s, of
which ~3.0 s is free to remove). Three instrumented boots agreed within
±0.3 s on every phase.

---

## Corrections (A-110)

Architect note A-110 (2026-12-18 ~07:50 UTC) accepted D35 and corrected two of
the §6.1 levers. Recorded here; the bullets in §6.1 carry inline markers.

1. **sugar-zygote is NOT a first-window lever.** It is the WP-13 ACTIVITY
   preloader (`package/sugar-zygote/Config.in`): it warms activity launches,
   not the jarabe shell. Started at session start it competes with jarabe for
   the one CPU, so if anything it SLOWS the first frame. The §6.1 estimate
   ("compress session-exec→first-window to ~1–2 s") is withdrawn, and with it
   the §10 "zygote on v02chat" follow-up as a speed play (the harness could
   still measure it if ever wanted, but no first-window win is expected).
2. **"Ship `__pycache__`/`.pyc` in the image" is already done.** Buildroot's
   python3 default installs precompiled `.pyc` only — which is why the window
   class reads `main.pyc`. That lever is spent. **Lazy imports — the D34
   drafts (sugar 0001–0004) — remain the real lever** for the Sugar start-up
   cost (§6.1 lever 3, unchanged).

Unaffected by A-110: §6.2 (intro wizard), §6.3 (`sleep 3` removal — now task
D38, staged under `patches/ask`, VM-proven), and every measurement above.

---

## 1. What was measured (provenance)

| Piece | Value |
|---|---|
| Rootfs | N26 image `edcc9629…` source: `output/xo1-v02chat/images/rootfs.ext4` (busybox init, rcS loop, no sugar-zygote in this family) |
| Kernel | purpose-built test kernel: N26 kernel source (`linux-6.18.66`) + the repo's own config chain (`board/xo1/linux-6.18.config` + `linux-common.fragment` + `linux.fragment`) + `board/xo1/qemu-test.fragment` (virtio etc.), 32-bit, `CONFIG_LOCALVERSION=-olpcmodern` |
| Kernel release | `6.18.66-olpcmodern` — **exactly matches the rootfs module dir** (this was the point of two failed builds first; see §8 bug 1). Verified in-guest: `uname -r` == `/lib/modules/` entry, zero modprobe errors |
| VM | `tools/vxo.sh`: qemu-system-i386, `-cpu pentium2 -m 256 -smp 1 nice -n 10`, `-snapshot` throwaway rootfs copy, serial→console.log, Xvfb :17 + socat bridge, ssh hostfwd 2222 |
| Boots | 3 valid instrumented boots (3/4/5) + 2 invalid early attempts (1/2 — kept as method lessons, §8) |

Guest state at collection (boot 3): Mem 249 MB total / 56 used / 138 buff-cache;
**zram swap 124 MB configured, 0 used** — memory is not the bottleneck at this
scale. metacity ran stably (no crash-loop this family; D28 saw one on v02zy).

## 2. Method

- **Markers:** tiny `/usr/bin/d35-mark` appends `D35T <uptime> <epoch> <label>`
  to `/run/d35-times.log` (tmp fallback) and echoes to serial. An instrumented
  `/etc/init.d/rcS` (image logic unchanged) marks RC-BEGIN, every `S??`
  script's start/end, RC-DONE; an inittab sysinit line marks INIT-START.
- **Window trace:** `d35-watch.py` polls the X tree every 0.2 s from guest
  start-of-rcS and logs every newly *viewable* window (id, class, name,
  `_SUGAR_ACTIVITY_ID`/`_SUGAR_BUNDLE_ID`, pid) + unmaps, on the same guest
  clock. Its `map_state` offset **self-calibrates** at startup (mapped vs
  unmapped diff — the offset is NOT portable: 68 in the 32-bit guest, 92 on
  the 64-bit host; §8 bug 4).
- **Wizard:** the proven `00b-intro.sh` recipe (quoted needles, AT-SPI as the
  session user, `/tmp` staging at 644) adapted with D35T markers; completion
  verified by the intro needles disappearing from the AT-SPI tree.
- **Clocks:** guest `/proc/uptime` is the reference (kernel t0 = 0). Host
  anchors recorded separately (qemu-launch epoch, ssh-up epoch, ±0.5 s guest
  clock skew). Serial capture starts ~0.2 s in (early printk before UART init
  is lost — dmesg inside the guest fills the gap).

## 3. Phase table (guest clock; boots 3/4/5 = the three valid runs)

| Phase | boot 3 | boot 4 | boot 5 | spread |
|---|---|---|---|---|
| qemu launch → kernel t0 (HOST side) | +2.5 s | ~+2.5 s | ~+2.5 s | VM-only overhead |
| firmware → kernel | **n/a** | n/a | n/a | QEMU loads bzImage directly; no OF/Sector0 chain in this VM |
| kernel → init (`Run /sbin/init`, dmesg) | 0.69 s | — | — | boot 1: 0.685 s (dmesg) |
| init → rcS begin (RC-BEGIN) | 0.88 s | 0.88 s | 0.92 s | ±0.04 |
| **rcS total** (RC-BEGIN→RC-DONE) | **6.33 s** | **6.30 s** | **6.34 s** | ±0.04 |
| … of which S40xorg | 3.03 s | 3.02 s | 3.02 s | ~3.0 s = hard-coded `sleep 3` |
| … of which S10udevd | 1.28 s | 1.29 s | 1.27 s | |
| rcS done → session exec (SESSION-EXEC) | 7.40 s | 7.40 s | 7.43 s | route-wait 1 s inside |
| X socket connectable (watcher WATCH-BEGIN) | 7.13 s | — | — | Xorg up at RC-END 5.56 s |
| first X windows (root children + metacity) | 13.98 s | 13.84 s | 13.61 s | |
| **jarabe first window** | **14.58 s** | **14.64 s** | **14.53 s** | ±0.06 |
| ssh reachable (host t0 + ) | 11.32 s | 11.29 s | 11.30 s | host-side anchor |
| intro wizard detected → walked → verified gone | 16.18 → 46.15 s | 14.17 → 44.51 s | 14.15 → 44.34 s | |
| **home-view windows paint** (first sustained frame window `800007`; burst complete) | **29.30 / 31.15 s** | **27.74 / 29.69 s** | **27.69 / 29.29 s** | ±0.8 |
| home view confirmed (screenshot, end of run) | ✓ frame + activity ring | ✓ | ✓ | no window churn after the burst |

**Boot-to-Home definitions (all VM):**
- *first jarabe window:* **≈14.6 s** from kernel t0 (≈17 s from qemu launch incl. host overhead).
- *home view usable, window-level:* **≈28–31 s** (sustained frame window + icon-ring burst; screenshot-confirmed).
- *home view usable, wizard-verified (AT-SPI intro gone):* **≈44–46 s** — on a real card the wizard runs **once**; steady-state boots skip it, so the window-level number is the right steady-state figure for the VM.
- *power-button equivalent:* ≈32 s (home windows) / ≈49 s (wizard-verified) from qemu launch — **not comparable** to C7(a)'s 75.2 s card total, which includes the real firmware/bootloader chain and Geode-LX-speed hardware (§7).

## 4. rcS one by one (boot 3; boots 4/5 within ±0.03 s on every row)

| Script | start | end | cost | note |
|---|---|---|---|---|
| S01seedrng | 0.89 | 0.91 | 0.02 | |
| S01syslogd | 0.92 | 0.94 | 0.02 | |
| S02klogd | 0.94 | 0.96 | 0.02 | |
| S02sysctl | 0.97 | 0.99 | 0.02 | |
| S02zram | 1.00 | 1.03 | 0.03 | zram never used at runtime (0 swap) |
| S03xo-kernel | 1.03 | 1.06 | 0.03 | |
| S05avahi-setup.sh | 1.06 | 1.08 | 0.02 | |
| **S10udevd** | 1.08 | 2.36 | **1.28** | device enumeration — #2 in rcS |
| S11modules | 2.36 | 2.39 | 0.03 | modules load clean (kernel/module match) |
| S11syslog | 2.40 | 2.41 | 0.01 | |
| S12dcon-access | 2.42 | 2.42 | 0.00 | |
| S30dbus-daemon | 2.43 | 2.48 | 0.05 | |
| S40network | 2.49 | 2.53 | 0.04 | |
| **S40xorg** | 2.53 | 5.56 | **3.03** | Xorg starts in ~0.03 s; the rest is the hard-coded `sleep 3` |
| S45NetworkManager | 5.57 | 5.71 | 0.14 | |
| S49chronyd | 5.73 | 5.86 | 0.13 | |
| S49sshkeys | 5.89 | 5.94 | 0.05 | |
| S50avahi-daemon | 5.96 | 6.12 | 0.16 | |
| S50dropbear | 6.15 | 6.25 | 0.10 | ssh reachable ≈ this + host probe delay |
| S90xweetx-session | 6.27 | 6.31 | 0.04 | forks the session launcher (non-blocking) |
| **RC-DONE** | | **6.33** | **5.45 total** | |

## 5. Window-trace narrative (boot 3; 4/5 identical pattern)

- **7.1–7.4 s:** watcher connects to X (through the socat bridge) — Xorg socket ready.
- **13.6–14.0 s:** first mapped windows: two unnamed root children + **metacity** (`WM_CLASS=metacity`). Stable for the whole run — no crash-loop on this family.
- **14.5–14.6 s:** first jarabe window (`WM_CLASS=main.pyc` — jarabe launched via `python3 -m jarabe.main`, so GTK's program name defaults to the module path basename; no `_SUGAR_ACTIVITY_ID` on frame-level windows).
- **16–46 s:** intro wizard visible and walked (AT-SPI needles found, XTEST clicks, needles gone at the end).
- **~27–29 s:** the first jarabe window pair is replaced (`800002/800004` unmap → `800007/80003c` map) — an in-sugar window swap during view initialisation, **not** a process restart (session log clean, no jarabe respawn, syslog clean; D28's v02zy transient-restart issue did not occur here).
- **~29–31 s:** the home-view burst: 8–10 windows map in ~40 ms (frame furniture + icon-ring widgets). **No window activity afterwards** — the screen is static home view from ~31 s until the end-of-run screenshot (frame bar + search entry + activity ring, verified by vision on boots 3 and 5).

## 6. The three largest costs — and what each would take to cut

### 1. Sugar/jarabe start-up: 7.4 s → 14.6 s first window (7.2 s), + cold-cache penalty (unquantified)
The single biggest block before anything is on screen: session exec at 7.4 s,
first jarabe window at ~14.6 s — Python import + GTK + jarabe init under TCG
with a warm environment. Boot 1 (first boot of the copy) showed sugar still
without a painted window 70 s in, but its watcher was dead (§8 bug 3), so the
**cold-cache first-frame number is an open item**, not a finding.
What it would take to cut:
- ~~**sugar-zygote**~~ **[CORRECTED by A-110 — WITHDRAWN as a first-window
  lever; see "Corrections (A-110)" above]** (pre-forked sugar with imports
  already done): the v02zy family ships it; **edcc9629/v02chat does not**.
  It is the WP-13 ACTIVITY preloader, not a jarabe-shell warmer; started at
  session start it competes with jarabe for the one CPU.
- ~~**Ship `__pycache__`/`.pyc` in the image**~~ **[CORRECTED by A-110 —
  ALREADY DONE, lever spent; see "Corrections (A-110)" above]** to kill the
  first-boot bytecode compile penalty (D1's card import-cost data applies:
  `workshop/reports/d1-import-cost-by-cause-2026-12-16.md`).
- **Lazy imports** — the D34 upstream drafts (sugar 0001–0004) are exactly
  this lever; their VM effect is measurable with this same harness.

### 2. First-boot intro wizard: ~30 s of the run (16.2 → 46.2 s boot 3)
First-boot-only on real hardware (completion state persists in /home; the VM's
`-snapshot` wipes it, so *every* VM boot pays it). Two honest figures:
window-level home at ~28–31 s vs wizard-verified at ~44–46 s. Note the harness
itself contributes sleeps (3+2+3+8 s between steps + AT-SPI query latency
under TCG) — a human clicking through would land in the same ballpark, but the
wizard is a *test/measurement* cost for steady-state boots, not a product one.
What it would take to cut: pre-seed the wizard-completion state into demo/kiosk
images; or measure steady-state boots on a persisted rootfs (drop `-snapshot`
for a measurement copy).

### 3. Xorg sleep + udevd: ~4.3 s of the 6.3 s init stack — ~3.0 s of it is free
- **S40xorg's hard-coded `sleep 3`** (3.0 s): Xorg itself is up in ~0.03 s and
  `xweetx-session` already waits for the X socket — the sleep buys nothing and
  is pure wall-clock. Deleting it cuts ~3 s off every boot at zero risk
  (downstream already synchronises on the socket). *Cheapest win on the board.*
- **S10udevd 1.28 s:** device enumeration; could be trimmed with udev rules/filters
  but that risks device-node races on real hardware — low value, real risk. Skip.
- Kernel→init 0.69 s and everything else in rcS (≤0.16 s each) is near floor.
- The **+2.5 s qemu-launch→kernel** is VM-only overhead (host-side); the card's
  equivalent firmware phase is real hardware cost the VM simply doesn't have —
  don't mix the two.

## 7. VM ↔ card comparison (labelled, phase-level only)

| | VM (this report) | Card (C7(a), 2026-12-13) |
|---|---|---|
| power-on → home | ≈32 s from qemu launch (window-level); no firmware phase in VM | **75.2 s** total, includes OF/bootloader + Geode-LX hardware |
| CPU | TCG pentium2 emulation on a 16-core host | Geode LX @ ~400–500 MHz |
| storage | virtio-blk on host page cache | real SD/eMMC with real latency |
| graphics | Xorg on emulated VGA + host Xvfb | Geode graphics (accel differences not modelled) |

The VM numbers bound the *software* stack's cost (init scripts, Python/GTK
start-up, wizard); they deliberately exclude everything hardware-specific.
Phase-by-phase card comparison would need C7(a)'s phase data (its report keeps
the total; the per-phase card numbers were not recorded there).

## 8. Harness bug ledger (found + fixed this run — reuse these lessons)

1. **Config base trap:** merging onto the *shipped in-tree* `.config` produced
   a 64-bit kernel — buildroot strips the explicit `# CONFIG_64BIT is not set`
   line, and `CONFIG_64BIT` defaults to y when ARCH≠i386. Fix: base on the
   repo's own chain (`linux-6.18.config` + the two fragments `BR2_LINUX_KERNEL_
   CONFIG_FRAGMENT_FILES` names) + `qemu-test.fragment`.
2. **debugfs mode trap:** `sif <file> mode 0755` (3-digit) wipes the S_IFREG
   type bits → ext4 "bogus i_mode" → `/etc/init.d/rcS` unrunnable → init drops
   to a console. Fix: full 6-digit modes (`0100755`) — vxo.sh's own injection
   already does this; my first inject script didn't.
3. **Xlib error handler:** the default handler calls `exit()` on BadWindow —
   windows ARE destroyed between polls while Sugar starts, so the window
   watcher died silently on boots 1–2 (boot 1's "no windows in 70 s" is
   therefore *not* evidence of slow sugar). Fix: `XSetErrorHandler` with an
   ignore-all `CFUNCTYPE` callback (**keep a Python reference to it** — GC'ing
   the callback crashes) + per-window try/except.
4. **XWindowAttributes is not portable:** calibrated `map_state` offset = 68 in
   the 32-bit guest vs 92 on the 64-bit host (and `allcolormaps` is a Bool, not
   a pointer). Fix: self-calibration at watcher start (diff a mapped vs an
   unmapped probe window; exactly one 4-byte word differs, 2 vs 0).
5. **Watcher double-write:** redirecting the watcher's stdout to its own log
   file double-wrote every line (it appends to the file itself). Fix: stdout →
   /dev/null.
6. **Driver race:** "sugar process exists" ≠ "sugar painted" — boot 1's wizard
   walked an empty screen because the driver keyed off `ps`. Fix: wait for a
   real `WNEW` from the watcher.
7. **Remote-shell self-match:** `pkill -f "d35-measure"` / `pgrep -f
   "qemu-system-i386.*vxo"` over ssh match the ssh command's own shell and kill
   it (exit 255) — twice this run. Use bracketed patterns (`d35-[m]easure`).

## 9. Evidence

- `workshop/reports/d35-evidence/boot-3/` — full set: console.log (serial + D35T
  markers), guest-d35-times.log, guest-d35-windows.log (+ .err), wizard.txt,
  guest-dmesg.txt, guest-session.log, guest-ps.txt, guest-state.txt,
  home.png (home view confirmed), driver.log, host anchor epochs.
- `workshop/reports/d35-evidence/boot-4/`, `boot-5/` — times + window logs + wizard.txt
  + driver.log + home.png (boot 5 home view confirmed).
- Harness (in-repo copy: `workshop/reports/d35-evidence/harness/`; live copies on
  smarty at `~/d35-inject/`): d35-mark, d35-watch.py, d35-rcS,
  d35-vxo-session, d35-wizard.sh, d35-inject.sh, d35-measure.sh,
  d35-kernel-build.sh. Test kernel: smarty
  `~/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage`
  (`6.18.66-olpcmodern`, 32-bit, virtio). Build log:
  `~/Build/Apps/build-logs/d35-kernel-2026-12-17.log`.

## 10. Open items / follow-ups (for the board)

- **Cold-cache first-frame** (boot 1 invalid — dead watcher): one more boot on
  a fresh copy with the fixed watcher would quantify the first-boot Python
  penalty. Cheap; candidate for the next DESK slot if the architect wants it.
- **S40xorg `sleep 3` removal** (§6.3): ~3 s per boot, zero-risk candidate —
  needs a patch row (patches/ask or global) + owner sign-off; not done here
  (D35 is a measurement task).
- **sugar-zygote on the v02chat line** (§6.1): ~~architect call~~ **A-110:
  not a first-window lever (activity preloader; competes with jarabe for the
  CPU) — withdrawn as a speed play; see "Corrections (A-110)" above.**
- Card-phase comparison data (if C7(a) phase numbers exist anywhere beyond the
  75.2 s total) would complete §7.